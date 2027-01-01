' uses: components/Store.brs components/Util.brs components/I18n.brs components/NuTube.brs components/Music.brs
sub Main()
    ok = true
    artist = { text: "Daft Punk", navigationEndpoint: { browseEndpoint: { browseId: "UC1" } } }
    guest = { text: "Julian", navigationEndpoint: { browseEndpoint: { browseId: "UC2" } } }
    album = { text: "Discovery", navigationEndpoint: { browseEndpoint: { browseId: "MPREb_1" } } }
    dot = { text: " • " }

    ' A song's line: artists, album and length by what they link to
    it = Mu_FromLine(Song("s1", "Instant Crush", [artist, { text: " & " }, guest, dot, album, dot, { text: "5:38" }]))
    ok = Check("song", it.kind + "|" + it.a + "|" + it.ai + "|" + it.al + "|" + it.ali + "|" + it.l, "song|Daft Punk, Julian|UC1|Discovery|MPREb_1|5:38") and ok
    ok = Check("by nobody", Mu_FromLine(Song("s1", "x", [{ text: "Song • 4:02" }])).a, "") and ok
    ok = Check("by a plain name", Mu_FromLine(Song("s1", "x", [{ text: "Song • Conte" }])).a, "Conte") and ok
    ok = Check("not the views", Mu_By("EXPO STORY • 36M views • 6:09"), "EXPO STORY") and ok
    clip = Song("s2", "x", [artist])
    clip.overlay = { musicItemThumbnailOverlayRenderer: { content: { musicPlayButtonRenderer: { playNavigationEndpoint: { watchEndpoint: { videoId: "s2", watchEndpointMusicSupportedConfigs: { watchEndpointMusicConfig: { musicVideoType: "MUSIC_VIDEO_TYPE_OMV" } } } } } } } }
    ok = Check("a video", Mu_FromLine(clip).v, true) and ok
    ok = Check("broken line", Mu_FromLine({}) = invalid, true) and ok

    ' Cards and shelves
    shelf = { musicCarouselShelfRenderer: { header: { musicCarouselShelfBasicHeaderRenderer: { title: { runs: [{ text: "Albums" }] } } }, contents: [Card("MPREb_1", "Discovery"), Card("MPREb_1", "Discovery"), Card("VLPL1", "List"), Card("MPSPP1", "Podcast")] } }
    page = { contents: { sections: [shelf, { musicCarouselShelfRenderer: { header: {}, contents: [Card("UC1", "x")] } }] } }
    s = Mu_Shelves(page)
    ok = Check("shelves", s.Count().ToStr() + s[0].t + s[0].items.Count().ToStr() + s[0].items[1].kind, "1Albums2playlist") and ok
    ok = Check("more shelves", Mu_Shelves({ continuationContents: { sections: [shelf] } }).Count(), 1) and ok
    ok = Check("nothing", Mu_Shelves(invalid).Count() + Mu_Items(invalid).Count(), 0) and ok

    ' The first answer, and songs under it that don't name anybody
    top = { musicCardShelfRenderer: { title: { runs: [artist] }, subtitle: { runs: [{ text: "Artist • 72M" }] }, contents: [Wrap1(Song("s1", "One More Time", [{ text: "Song • 4:02" }]))] } }
    r = Mu_Items([top])
    ok = Check("top result", r[0].kind + r[0].t + "|" + r[1].t + "|" + r[1].a + r[1].ai, "artistDaft Punk|One More Time|Daft PunkUC1") and ok

    ' An album: its songs take the artist and picture from it
    head = { title: { runs: [{ text: "Discovery" }] }, subtitle: { runs: [{ text: "Album • 2001" }] }, secondSubtitle: { runs: [{ text: "14 songs" }] }, straplineTextOne: { runs: [artist] }, thumbnail: { thumbnails: [{ url: "//p/a=w60-h60" }, { url: "//p/b=w544-h544" }] } }
    line = Song("s1", "One More Time", [])
    line.fixedColumns = [{ musicResponsiveListItemFixedColumnRenderer: { text: { runs: [{ text: "5:21" }] } } }]
    x = Mu_List({ a: { musicResponsiveHeaderRenderer: head }, b: { musicShelfRenderer: { contents: [Wrap1(line)], continuations: [{ nextContinuationData: { continuation: "more1" } }] } } })
    ok = Check("album", x.head.t + "|" + x.head.n + "|" + x.head.ai, "Discovery|Album  ·  2001  ·  14 songs|UC1") and ok
    ok = Check("album song", x.items[0].a + x.items[0].ai + x.items[0].l + x.items[0].p, "Daft PunkUC15:21https://p/b=w544-h544") and ok
    ok = Check("next part", x.more + Mu_More({ c: { continuationItemRenderer: { e: { continuationCommand: { token: "more2" } } } } }) + Mu_More(invalid), "more1more2") and ok
    ok = Check("empty list", Mu_List(invalid).items.Count(), 0) and ok

    ok = Check("size", Mu_Sized("https://x/a=w60-h60-l90", 300) + Mu_Sized("https://x/a=s1200", 300) + Mu_Sized("https://i/x.jpg", 300), "https://x/a=w300-h300-l90https://x/a=s300https://i/x.jpg") and ok

    ok = Check("video picture", Mu_Sized("https://i.ytimg.com/vi/abc/hqdefault.jpg?sqp=x", 544) + Mu_Sized("https://i.ytimg.com/vi/abc/sddefault.jpg", 120), "https://i.ytimg.com/vi/abc/hq720.jpghttps://i.ytimg.com/vi/abc/mqdefault.jpg") and ok

    ' Only the sound, and the good one
    q = Chr(34)
    text = "#EXTM3U|#EXT-X-MEDIA:URI='poor',TYPE=AUDIO,GROUP-ID='233',DEFAULT=YES|#EXT-X-MEDIA:URI='good',TYPE=AUDIO,GROUP-ID='234',DEFAULT=YES|#EXT-X-MEDIA:URI='subs',TYPE=SUBTITLES,GROUP-ID='s'".Replace("'", q).Replace("|", Chr(10))
    ok = Check("sound", Mu_Sound(text) + Mu_Sound(text.Replace("234", "235")).Len().ToStr() + Mu_Sound("#EXTM3U"), "good4") and ok
    ok = Check("low rendition and fallback", Mu_Sound(text, "low") + Mu_Sound(text.Replace("233", "unknown"), "low"), "poorgood") and ok

    ' What's kept when the Roku clears its files: the newest that fit
    ok = Check("kept", St_KeepText([{ id: "a" }, { id: "b" }, { id: "c" }], 24) + St_KeepText([], 24), FormatJson([{ id: "a" }, { id: "b" }])) and ok

    ' The queue
    ok = Check("next", Mu_NextIndex(0, 3, "off", false).ToStr() + Mu_NextIndex(2, 3, "off", true).ToStr() + Mu_NextIndex(2, 3, "all", false).ToStr() + Mu_NextIndex(1, 3, "one", false).ToStr() + Mu_NextIndex(1, 3, "one", true).ToStr() + Mu_NextIndex(0, 0, "all", true).ToStr(), "1-1012-1") and ok
    ok = Check("repeat", Mu_NextRepeat("off") + Mu_NextRepeat("all") + Mu_NextRepeat("one"), "alloneoff") and ok
    list = []
    for i = 0 to 9
        list.Push({ id: i.ToStr() })
    end for
    mixed = Mu_Shuffled(list, 4)
    seen = {}
    for each it in mixed
        seen[it.id] = true
    end for
    ok = Check("shuffle", mixed[0].id + mixed.Count().ToStr() + seen.Count().ToStr() + Mu_Shuffled(list, -1).Count().ToStr() + list[0].id, "41010100") and ok
    ok = Check("new songs", Mu_NewSongs(list, [{ id: "3" }, { id: "x" }, { id: "x" }]).Count(), 1) and ok
    if ok then print "ALL PASSED" else print "FAILED"
end sub

function Song(id as string, title as string, runs as object) as object
    return { playlistItemData: { videoId: id }, flexColumns: [{ musicResponsiveListItemFlexColumnRenderer: { text: { runs: [{ text: title }] } } }, { musicResponsiveListItemFlexColumnRenderer: { text: { runs: runs } } }] }
end function

function Wrap1(v as object) as object
    return { musicResponsiveListItemRenderer: v }
end function

function Card(id as string, title as string) as object
    return { musicTwoRowItemRenderer: { title: { runs: [{ text: title }] }, subtitle: { runs: [{ text: "x" }] }, navigationEndpoint: { browseEndpoint: { browseId: id } } } }
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAIL "; name; ": got "; got; " want "; want
    return false
end function
