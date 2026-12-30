' uses: components/Util.brs components/I18n.brs components/NuTube.brs components/NuTubeAccount.brs components/Music.brs components/MusicBrowse.brs
sub Main()
    ok = true
    mix = Mood("爵士樂", "music-moods", "jazz", "4281558681", false)
    dance = Mood("Dance", "music-moods", "dance", -65536, true)
    data = { contents: { sections: [MoodRow("Para ti", [mix]), MoodRow("Genres", [mix, dance, {}]), MoodRow("Broken", [{}])] } }
    pages = Mu_Moods(data)
    ok = Check("localized duplicate section removed", pages.Count(), 1) and ok
    ok = Check("mood parameters and non-Latin title", pages[0].items[0].t + "|" + pages[0].items[0].params, "爵士樂|jazz") and ok
    ok = Check("ARGB to RGBA", pages[0].items[0].tint + "|" + pages[0].items[1].tint, "0x336699FF|0xFF0000FF") and ok
    ok = Check("missing mood endpoint", Mu_Moods({ contents: MoodRow("Genres", [Mood("x", "", "", invalid, false)]) }).Count(), 0) and ok

    track = Tile("contentId", "TILE_CONTENT_TYPE_VIDEO", "Song", "Artist")
    track.tileRenderer.onSelectCommand = { watchEndpoint: { videoId: "songId" } }
    list = Tile("VLPLlist", "TILE_CONTENT_TYPE_PLAYLIST", "Private playlist", "Owner")
    liked = Tile("VLLM", "TILE_CONTENT_TYPE_PLAYLIST", "Likes", "")
    album = Tile("opaque", "TILE_CONTENT_TYPE_MUSIC_ALBUM", "Album", "Artist")
    album.tileRenderer.onSelectCommand = { browseEndpoint: { browseId: "MPREb_123" } }
    artist = Tile("UCartist", "TILE_CONTENT_TYPE_CHANNEL", "Artist", "")
    grid = { gridRenderer: { items: [track, track, list, liked, artist, album, { tileRenderer: {} }], continuations: [{ nextContinuationData: { continuation: "grid-next" } }] } }
    reply = { contents: grid }
    songs = Mu_TvMusicPage(reply, "song")
    ok = Check("defensive dedupe and endpoint ID", songs.tiles.ToStr() + "|" + songs.items.Count().ToStr() + "|" + songs.items[0].id, "7|1|songId") and ok
    ok = Check("TV square image and subtitle", songs.items[0].p + "|" + songs.items[0].a, "https://example.test/square|Artist") and ok
    ok = Check("grid token", songs.more, "grid-next") and ok
    playlists = Mu_TvMusicPage(reply, "playlist").items
    ok = Check("playlist stays VL and private", playlists[0].id + "|" + playlists[1].id, "VLPLlist|VLLM") and ok
    ok = Check("own playlist", playlists[0].own, true) and ok
    ok = Check("album browse ID", Mu_TvMusicPage(reply, "album").items[0].id, "MPREb_123") and ok
    ok = Check("channel from landing", Mu_TvMusicPage(reply, "artist").items[0].id, "UCartist") and ok
    nextAction = { appendContinuationItemsAction: { continuationItems: [track, { continuationItemRenderer: { continuationEndpoint: { continuationCommand: { token: "next-action" } } } }] } }
    ok = Check("appended token", Mu_TvMusicPage({ onResponseReceivedActions: [nextAction] }, "song").more, "next-action") and ok
    legacy = { contents: { playlistVideoListRenderer: { contents: [{ playlistVideoRenderer: { videoId: "private", title: "Legacy" } }] } } }
    ok = Check("legacy private playlist", Mu_TvMusicPage(legacy, "song").items[0].own, true) and ok
    ok = Check("empty page", Mu_TvMusicPage({ contents: { gridRenderer: { items: [] } } }, "album").items.Count(), 0) and ok
    ok = Check("bad envelope", Mu_TvMusicPage(invalid, "album").items.Count(), 0) and ok
    if ok then print "ALL PASSED" else print "FAILED"
end sub

function Mood(title as string, id as string, p as string, tint as dynamic, nav as boolean) as object
    b = { buttonText: { runs: [{ text: title }] }, solid: { leftStripeColor: tint } }
    command = "clickCommand"
    if nav then command = "navigationEndpoint"
    b[command] = { browseEndpoint: { browseId: id, params: p } }
    return { musicNavigationButtonRenderer: b }
end function

function MoodRow(title as string, items as object) as object
    return { gridRenderer: { header: { gridHeaderRenderer: { title: { simpleText: title } } }, items: items } }
end function

function Tile(id as string, kind as string, title as string, subtitle as string) as object
    return { tileRenderer: { contentId: id, contentType: kind, header: { tileHeaderRenderer: { thumbnail: { thumbnails: [{ url: "//example.test/square", width: 400 }] } } }, metadata: { tileMetadataRenderer: { title: { simpleText: title }, subtitle: { simpleText: subtitle } } } } }
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAIL "; name; ": got "; got; " want "; want
    return false
end function
