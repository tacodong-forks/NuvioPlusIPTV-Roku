' uses: components/Util.brs components/I18n.brs components/NuTube.brs components/NuTubeAccount.brs
sub Main()
    short = Nu_FromShort({ overlayMetadata: { primaryText: { content: "A vertical video" } }, onTap: { reelWatchEndpoint: { videoId: "demo" } } })
    if not Nu_MostlyWatched(90, 100) or Nu_MostlyWatched(89, 100) or Nu_MostlyWatched(0, 0) then print "FAIL: watched threshold": stop
    if Nu_Region(" ca ") <> "CA" or Nu_Region("USA") <> "" then print "FAIL: country code": stop
    shorts = Nu_ShortsQueue([{ id: "regular" }, short, short], { id: "target", short: true })
    if shorts.Count() <> 2 or shorts[1].id <> "target" then print "FAIL: Shorts queue": stop
    if short = invalid or short.short <> true or short.id <> "demo" then print "FAIL: Shorts metadata": stop

    ok = true
    brand = Nu_Branding("valid_ID123", { titles: [{ original: true, title: "Original" }, { title: ">Community title" }], thumbnails: [{ original: true, timestamp: 0 }, { timestamp: 12 }] })
    ok = Check("DeArrow parses community entries only", brand.title + " " + brand.thumb, "Community title https://dearrow-thumb.ajay.app/api/v1/getThumbnail?videoID=valid_ID123&time=12") and ok
    ok = Check("DeArrow rejects non-IDs and invalid thumbnail timestamps", Nu_Branding("extra&field", { titles: [{ title: "No" }] }).title + Nu_Branding("valid_ID123", { thumbnails: [{ timestamp: "12&x=x" }] }).thumb, "") and ok
    ok = Check("previews are for non-live landscape videos", Nu_CanPreview({ kind: "video", id: "clip" }) and not Nu_CanPreview(short) and not Nu_CanPreview({ kind: "video", id: "clip", live: true }) and not Nu_CanPreview({ kind: "channel", id: "clip" }), true) and ok
    clip = { kind: "video", t: "Quiet evening", c: "Radio One" }
    ok = Check("keyword filters video title or channel", Nu_KeywordBlocked(clip, [" RADIO "]) and Nu_KeywordBlocked(clip, ["quiet"]) and not Nu_KeywordBlocked(clip, ["news", " "]) and not Nu_KeywordBlocked({ kind: "channel", t: "Radio" }, ["radio"]), true) and ok
    order = Nu_TabOrder(["music", "bogus", "music", "news"], ["news", "home"])
    ok = Check("tab order, hidden tabs and Home fallback", order[0].id + order[1].id + Nu_VisibleTab("news", { hiddenTabs: ["news"] }), "musichomehome") and ok
    ok = Check("columns versus rail", Nu_PosterColumns(4, false).ToStr() + Nu_PosterColumns(3, true).ToStr() + Nu_PosterColumns(9, false).ToStr(), "425") and ok
    ' The better sound for every picture
    q = Chr(34)
    text = "#EXTM3U|#EXT-X-MEDIA:URI='a',TYPE=AUDIO,GROUP-ID='233',NAME='Default'|#EXT-X-MEDIA:URI='b',TYPE=AUDIO,GROUP-ID='234',NAME='Default'|#EXT-X-STREAM-INF:BANDWIDTH=1,CODECS='avc1.4D4015,mp4a.40.5',RESOLUTION=426x240,AUDIO='233'|low".Replace("'", q).Replace("|", Chr(10))
    good = Nu_GoodSound(text)
    ok = Check("good sound", (Instr(1, good, "233") = 0).ToStr() + (Instr(1, good, "mp4a.40.2") > 0).ToStr() + (Instr(1, good, "AUDIO=" + q + "234" + q) > 0).ToStr(), "truetruetrue") and ok
    poor = text.Replace("234", "235")
    ok = Check("only one sound", Nu_GoodSound(poor), poor) and ok
    more = text.Replace("NAME=" + q + "Default" + q + Chr(10) + "#EXT-X-MEDIA:URI=" + q + "b", "NAME=" + q + "Default" + q + Chr(10) + "#EXT-X-MEDIA:URI=" + q + "c" + q + ",TYPE=AUDIO,GROUP-ID=" + q + "233" + q + ",NAME=" + q + "French" + q + Chr(10) + "#EXT-X-MEDIA:URI=" + q + "b")
    ok = Check("no language lost", (more <> text).ToStr() + (Nu_GoodSound(more) = more).ToStr(), "truetrue") and ok
    ' The relay
    ok = Check("relay list", Nu_RelayText("URI=https://a.googlevideo.com/x", 8900), "URI=http://127.0.0.1:8900/a.googlevideo.com/x") and ok
    ok = Check("relay target", Nu_RelayTarget("/a--b.googlevideo.com/x/y%3D"), "https://a--b.googlevideo.com/x/y%3D") and ok
    ok = Check("relay others", Nu_RelayTarget("/evil.com/x.googlevideo.com") + Nu_RelayTarget("/") + Nu_RelayTarget("") + Nu_RelayTarget("/xgooglevideo.com/"), "") and ok

    ' Search suggestions, also from a broken answer
    tips = Nu_Suggestions(FormatJson(["gu", ["guitar", " ", 5, "guitar lessons "], []]))
    ok = Check("suggestions", tips.Join("|"), "guitar|guitar lessons") and ok
    ok = Check("no suggestions", Nu_Suggestions("<html>").Count() + Nu_Suggestions("[1]").Count() + Nu_Suggestions("").Count(), 0) and ok
    ' Search: videos, channels and playlists, each once and in order.
    owner = { runs: [{ text: "NASA", navigationEndpoint: { browseEndpoint: { browseId: "UC1" } } }] }
    live = [{ metadataBadgeRenderer: { style: "BADGE_STYLE_TYPE_LIVE_NOW" } }]
    overlay = [{ thumbnailOverlayTimeStatusRenderer: { style: "LIVE" } }]
    a = Video("a", owner)
    b = Video("b", owner)
    b.badges = live
    c = Video("c", owner)
    c.thumbnailOverlays = overlay
    soon = Video("soon", owner)
    soon.upcomingEventData = { startTime: "1" }
    channel = { channelId: "UC1", title: { simpleText: "NASA" }, videoCountText: { simpleText: "15M subscribers" }, thumbnail: { thumbnails: [{ url: "//yt3.example/a", width: 176 }] } }
    page = [Wrap("channelRenderer", channel), Wrap("videoRenderer", a), Wrap("videoRenderer", a), Wrap("videoRenderer", b), Wrap("videoRenderer", c), Wrap("videoRenderer", soon), Wrap("lockupViewModel", Lockup("PLAYLIST", "PL1", "197 videos", [["NASA", "Playlist"], ["Updated today"]])), Wrap("reelShelfRenderer", { items: [Wrap("reelItemRenderer", { videoId: "short", headline: { simpleText: "Short video" } })] }), Wrap("continuationItemRenderer", { trigger: "CONTINUATION_TRIGGER_ON_CLICK", x: { continuationCommand: { token: "no" } } }), Wrap("continuationItemRenderer", { trigger: "CONTINUATION_TRIGGER_ON_ITEM_SHOWN", x: { continuationCommand: { token: "yes" } } })]
    r = Nu_Parse({ contents: page, header: Wrap("videoRenderer", Video("header", owner)) })
    names = []
    for each it in r.items
        names.Push(it.kind + "=" + it.id)
    end for
    ok = Check("search", names.Join(" "), "channel=UC1 video=a video=b video=c playlist=PL1 video=short") and ok
    ok = Check("next page", r.more, "yes") and ok
    ok = Check("channel picture", r.items[0].p, "https://yt3.example/a") and ok
    ok = Check("views and age", r.items[1].n, "2M views  ·  1 day ago") and ok
    ok = Check("channel id", r.items[1].ci, "UC1") and ok
    ok = Check("length", r.items[1].l, "2:25") and ok
    ok = Check("live badge", r.items[2].live and r.items[2].l = "", true) and ok
    ok = Check("live picture", r.items[3].live, true) and ok
    ok = Check("not live", r.items[1].live, false) and ok
    ok = Check("playlist size", r.items[4].l, "197 videos") and ok
    ok = Check("a limit", Nu_Parse({ contents: page }, 2).items.Count(), 2) and ok
    ok = Check("compact Related renderer", Nu_Related({ contents: { twoColumnWatchNextResults: { secondaryResults: [Wrap("compactVideoRenderer", a)] } } }).Count(), 1) and ok
    ok = Check("nothing", Nu_Parse(invalid).items.Count(), 0) and ok

    it = Nu_FromLockup(Lockup("VIDEO", "v1", "3:10", [["Artist"], ["5M views", "2 days ago"]]))
    ok = Check("lockup", it.c + "|" + it.n + "|" + it.l, "Artist|5M views  ·  2 days ago|3:10") and ok
    it = Nu_FromLockup(Lockup("VIDEO", "v1", "3:10", [["5M views", "2 days ago"]]))
    ok = Check("views are not the channel", it.c + "|" + it.n, "|5M views  ·  2 days ago") and ok
    ok = Check("upcoming", Nu_FromLockup(Lockup("VIDEO", "v1", "Upcoming", [["x"]])) = invalid, true) and ok

    ' Playback
    p = Nu_Playback({ playabilityStatus: { status: "ERROR", reason: "Video unavailable" } })
    ok = Check("reason", p.error, "Video unavailable") and ok
    ok = Check("not a bot check", p.bot, false) and ok
    ok = Check("bot check", Nu_Playback({ playabilityStatus: { status: "LOGIN_REQUIRED", reason: "Sign in to confirm you’re not a bot" } }).bot, true) and ok
    ok = Check("age check", Nu_Playback({ playabilityStatus: { status: "LOGIN_REQUIRED", reason: "Sign in to confirm your age" } }).bot, false) and ok
    p = Nu_Playback({ streamingData: { hlsManifestUrl: "https://m.example/x" }, videoDetails: { title: "T", isLive: true, lengthSeconds: "90" }, captions: { playerCaptionsTracklistRenderer: { captionTracks: [{ baseUrl: "https://c.example/", languageCode: "en", kind: "asr", name: { runs: [{ text: "English" }] } }] } } })
    ok = Check("playable", p.url + " " + p.title + " " + p.length.ToStr(), "https://m.example/x T 90") and ok
    ok = Check("live", p.live, true) and ok
    ok = Check("caption track", p.captions[0].lang + p.captions[0].name, "enEnglish") and ok
    ok = Check("automatic", p.captions[0].auto, true) and ok

    q = Chr(34)
    master = ["#EXTM3U", "#EXT-X-MEDIA:URI=" + q + "a" + q + ",TYPE=AUDIO,GROUP-ID=" + q + "233" + q, "#EXT-X-MEDIA:URI=" + q + "s" + q + ",TYPE=SUBTITLES,GROUP-ID=" + q + "vtt" + q, "#EXT-X-STREAM-INF:BANDWIDTH=1,CODECS=" + q + "avc1.64,mp4a" + q + ",SUBTITLES=" + q + "vtt" + q + ",AUDIO=" + q + "233" + q, "https://h/1", "#EXT-X-STREAM-INF:BANDWIDTH=2,CODECS=" + q + "vp09.00,mp4a" + q, "https://h/2"].Join(Chr(10))
    made = Nu_Versions(master, 0, true)
    ok = Check("one H.264 version", made.count, 1) and ok
    ok = Check("the others are out", Instr(1, made.text, "https://h/2") = 0 and Instr(1, made.text, "SUBTITLES") = 0 and Instr(1, made.text, "https://h/1") > 0 and Instr(1, made.text, "AUDIO") > 0, true) and ok

    ' Followed channels
    feed = "<feed><title>A &amp; B</title><entry><yt:videoId>x1</yt:videoId><yt:channelId>UC9</yt:channelId><title>Q &quot;1&quot;</title><published>2026-12-01T10:00:00+00:00</published></entry><entry><yt:videoId>x2</yt:videoId><link href=" + q + "https://www.youtube.com/shorts/x2" + q + "/></entry><entry><yt:videoId>x3</yt:videoId><title>New</title><published>2026-12-05T10:00:00+00:00</published></entry></feed>"
    items = Nu_Feed(feed, 5)
    ok = Check("feed without Shorts", items.Count(), 2) and ok
    ok = Check("feed texts", items[0].c + "|" + items[0].t + "|" + items[0].ci, "A & B|Q " + q + "1" + q + "|UC9") and ok
    ok = Check("newest first", Nu_Newest(items, 1)[0].id, "x3") and ok

    ' SponsorBlock
    ok = Check("only 4 characters are sent", Nu_HashPrefix("dQw4w9WgXcQ"), "5f6b") and ok
    reply = [{ videoID: "other", segments: [Part(0, 9, "sponsor", "skip")] }, { videoID: "mine", segments: [Part(50, 60, "sponsor", "skip"), Part(10, 20, "sponsor", "skip"), Part(1, 2, "sponsor", "mute"), Part(3, 4, "filler", "skip")] }]
    parts = Nu_Segments(reply, "mine", ["sponsor"])
    ok = Check("this video's parts", parts.Count(), 2) and ok
    ok = Check("in order", parts[0].a, 10) and ok
    ok = Check("before", Nu_SkipAt(parts, 5) = invalid, true) and ok
    ok = Check("a sliver at the end", Nu_SkipAt(parts, 19.8) = invalid, true) and ok
    ok = Check("inside", Nu_SkipAt(parts, 12).b, 20) and ok
    ok = Check("once", Nu_SkipAt(parts, 12) = invalid, true) and ok
    ok = Check("no reply", Nu_Segments(invalid, "mine", ["sponsor"]).Count(), 0) and ok

    ' Captions, one line at a time
    pages = Nu_Captions({ events: [{ tStartMs: 0, dDurationMs: 5000 }, { tStartMs: 1000, dDurationMs: 4000, segs: [{ utf8: "one " }, { utf8: "two" }] }, { tStartMs: 2000, dDurationMs: 500, segs: [{ utf8: Chr(10) }] }, { tStartMs: 3000, dDurationMs: 2000, segs: [{ utf8: "three" }] }, { tStartMs: 59000, dDurationMs: 3000, segs: [{ utf8: "over" + Chr(10) + "it" }] }] })
    lines = Nu_CaptionPage(pages, 0)
    ok = Check("no caption yet", Nu_CaptionAt(lines, 500), "") and ok
    ok = Check("first caption", Nu_CaptionAt(lines, 2500), "one two") and ok
    ok = Check("second caption", Nu_CaptionAt(lines, 3000), "three") and ok
    ok = Check("after it", Nu_CaptionAt(lines, 5000), "") and ok
    ok = Check("into the next minute", Nu_CaptionAt(Nu_CaptionPage(pages, 1), 61000), "over" + Chr(10) + "it") and ok
    big = []
    for i = 0 to 999
        big.Push({ tStartMs: i * 1000, dDurationMs: 1000, segs: [{ utf8: String(1024, "X") }] })
    end for
    limited = Nu_Captions({ events: big })
    ok = Check("caption payload limit", Len(FormatJson(limited)) < 420000, true) and ok
    ok = Check("oversized cue trimmed", Len(Nu_CaptionAt(Nu_CaptionPage(limited, 0), 0)), 512) and ok
    long = []
    for i = 0 to 4499
        long.Push({ tStartMs: i * 2400, dDurationMs: 2400, segs: [{ utf8: "about thirty-eight letters in this line" }] })
    end for
    ok = Check("a three hour video keeps its captions", Nu_Captions({ events: long }).Count(), 180) and ok
    ok = Check("no captions", Nu_CaptionPage(invalid, 0).Count(), 0) and ok
    tracks = [{ lang: "en", auto: true }, { lang: "en-GB", auto: false }, { lang: "de", auto: false }]
    ok = Check("written ones win", Nu_PickTrack(tracks, "en"), 1) and ok
    ok = Check("another region", Nu_PickTrack(tracks, "de-DE"), 2) and ok
    ok = Check("missing language", Nu_PickTrack(tracks, "fr"), -1) and ok
    ok = Check("off", Nu_PickTrack(tracks, ""), -1) and ok

    ' Lists on this Roku
    list = Nu_AddFirst([{ id: "1" }, { id: "2" }, { id: "3" }], { id: "2" }, 3)
    ok = Check("moved to the front", list[0].id + list[1].id + list[2].id, "213") and ok
    ok = Check("resume", Nu_ResumeAt({ at: 100, d: 200 }), 100) and ok
    ok = Check("almost over", Nu_ResumeAt({ at: 198, d: 200 }), 0) and ok
    ok = Check("just started", Nu_ResumeAt({ at: 5, d: 200 }), 0) and ok
    ok = Check("clock", Nu_Clock(3725.4) + " " + Nu_Clock(65), "1:02:05 1:05") and ok
    ok = Check("a safe request", ParseJson(Nu_Body(Nu_Field("query", "it's " + q + "x" + q), "web", "V")).query, "it's " + q + "x" + q) and ok
    if ok then print "ALL PASSED"
end sub

function Wrap(name as string, v as object) as object
    out = {}
    out.SetModeCaseSensitive()
    out[name] = v
    return out
end function

function Video(id as string, owner as object) as object
    return { videoId: id, title: { runs: [{ text: "Video " + id }] }, ownerText: owner, shortViewCountText: { simpleText: "2M views" }, publishedTimeText: { simpleText: "1 day ago" }, lengthText: { simpleText: "2:25" } }
end function

function Lockup(kind as string, id as string, badge as string, rows as object) as object
    list = []
    for each row in rows
        parts = []
        for each text in row
            parts.Push({ text: { content: text } })
        end for
        list.Push({ metadataParts: parts })
    end for
    pic = { thumbnailViewModel: { overlays: [Wrap("thumbnailBadgeViewModel", { text: badge })] } }
    return { contentType: "LOCKUP_CONTENT_TYPE_" + kind, contentId: id, contentImage: pic, metadata: { lockupMetadataViewModel: { title: { content: "Lockup " + id }, metadata: { contentMetadataViewModel: { metadataRows: list } } } } }
end function

function Part(a as integer, b as integer, kind as string, act as string) as object
    return { segment: [a, b], category: kind, actionType: act }
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
