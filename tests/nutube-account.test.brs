' uses: components/Util.brs components/I18n.brs components/NuTube.brs components/NuTubeAccount.brs
sub Main()
    ok = true
    q = Chr(34)
    ' The TV app's id, out of YouTube's own page
    ok = Check("script", NuA_Script("y=" + q + "/s/_/kabuki/_/js/k\x3da.b\/m=base" + q + " x=" + q + "\/s\/_\/kabuki\/_\/js\/k=a.b\/m=base" + q), "/s/_/kabuki/_/js/k=a.b/m=base") and ok
    ok = Check("no script", NuA_Script("<html>"), "") and ok
    ids = NuA_Ids("a='1-x.apps.googleusercontent.com';b={clientId:" + q + "1-a.apps.googleusercontent.com" + q + ",Oi:" + q + "shh_-1" + q + "}")
    ok = Check("ids", ids.id + " " + ids.secret, "1-a.apps.googleusercontent.com shh_-1") and ok
    ok = Check("changed page", NuA_Ids("changed") = invalid, true) and ok
    body = ParseJson(Nu_Body(Nu_Field("browseId", "default"), "tv", ""))
    ok = Check("asks as a TV, without a visitor id", body.context.client.clientName + Str_Of(body.context.client.visitorData), "TVHTML5") and ok

    ' Pages
    one = Tile("v1", "VIDEO", "One", ["NASA", "•", "2M views", "•", "1 day ago"], "DEFAULT", "3:07")
    short = Tile("v2", "VIDEO", "Short", ["x"], "SHORTS", "0:30")
    live = Tile("v3", "VIDEO", "Now", ["CNN", "•", "5K watching"], "LIVE", "LIVE")
    mix = Tile("VLPL1", "PLAYLIST", "Mix", ["4 videos"], "DEFAULT", "4 videos")
    page = Wrap("sectionListRenderer", { contents: [Shelf("For you", [one, short, live, one]), Shelf("", [mix])], continuations: [{ nextContinuationData: { continuation: "more" } }] })
    r = NuA_Page(page, 100)
    ok = Check("one titled row", r.shelves.Count(), 1) and ok
    row = r.shelves[0]
    ok = Check("Shorts retained, no repeats", row.t + row.items.Count().ToStr(), "For you3") and ok
    v = row.items[0]
    ok = Check("video", [v.id, v.c, v.n, v.l].Join("|"), "v1|NASA|2M views  ·  1 day ago|3:07") and ok
    gap = " " + Chr(160) + " "
    told = NuA_Words({ lines: [{ lineRenderer: { items: [Piece("ESPN", ""), Piece(gap, ""), { lineItemRenderer: { icon: { iconType: "PLAY_ARROW_OUTLINED" } } }, Piece("4.6K", "4.6 thousand views"), Piece(gap, ""), Piece("1h ago", "1 hour ago")] } }] }, false)
    ok = Check("empty pieces cut, views named", told.Join("|"), "ESPN|4.6K visualizaciones|1h ago") and ok
    owner = { a: [{ videoOwnerRenderer: { navigationEndpoint: { browseEndpoint: { browseId: "UCx" } } } }] }
    ok = Check("a video's channel", Nu_OwnerOf(ParseJson(FormatJson(owner).Replace("videoownerrenderer", "videoOwnerRenderer").Replace("navigationendpoint", "navigationEndpoint").Replace("browseendpoint", "browseEndpoint").Replace("browseid", "browseId"))) + Nu_OwnerOf(invalid), "UCx") and ok
    ok = Check("few views", NuA_Views({ accessibility: { accessibilityData: { label: "1 view" } } }, "1", false), "1 view") and ok
    ok = Check("live", row.items[2].live and row.items[2].l = "", true) and ok
    ok = Check("playlist", r.items[0].kind + r.items[0].id, "playlistPL1") and ok
    ok = Check("next part", NuA_Next(page), "more") and ok
    ok = Check("a row's own next part", NuA_Next(Wrap("horizontalListRenderer", { continuations: [{ nextContinuationData: { continuation: "no" } }] })), "") and ok
    ok = Check("a plain list", NuA_Page({ a: [one, live] }, 100).items.Count(), 2) and ok
    ok = Check("nothing", NuA_Page(invalid, 100).items.Count(), 0) and ok

    ' Followed channels: favourites are repeated in the full list
    ch = NuA_Channels([Side("All", ""), Side("B", "b"), Side("A", "a"), Side("B", "b")])
    ok = Check("channels", ch.Count().ToStr() + ch[0].t + Left(ch[0].id, 5), "2BUCbbb") and ok
    lists = NuA_Lists([Wrap("playlistAddToOptionRenderer", { playlistId: "PL1", title: { simpleText: "Mix" }, containsSelectedVideos: "ALL" }), Wrap("playlistAddToOptionRenderer", { playlistId: "WL", title: { simpleText: "Later" }, containsSelectedVideos: "NONE" })])
    ok = Check("lists", lists[0].has and not lists[1].has, true) and ok
    saved = NuA_Remember("", "k", "WL", "v", true, 1798697607&)
    saved = NuA_Remember(saved, "k", "PL1", "v", true, 1798697608&)
    saved = NuA_Remember(saved, "k", "PL1", "v", false, 1798697609&)
    fixed = NuA_Corrected(lists, saved, "k", "v", 1798697700&)
    ok = Check("own changes count for more", not fixed[0].has and fixed[1].has, true) and ok
    lists = [{ id: "PL1", has: true }]
    ok = Check("not another video's or account's, nor old ones", NuA_Corrected(lists, saved, "k", "w", 1798697700&)[0].has and NuA_Corrected(lists, saved, "j", "v", 1798697700&)[0].has and NuA_Corrected(lists, saved, "k", "v", 1798698300&)[0].has, true) and ok
    ok = Check("name", NuA_Name([Wrap("accountItem", { accountName: { simpleText: "A" } }), Wrap("accountItem", { isSelected: true, accountName: { simpleText: "Me" } })]).name, "Me") and ok

    ok = Check("subscriptions of this sign-in", NuA_Subscribed("k|UC1|UC2|", "k", "UC1") and not NuA_Subscribed("k|UC1|", "k", "UC2"), true) and ok
    ok = Check("not of another", NuA_Subscribed("k|UC1|", "j", "UC1") or NuA_SubsKnown("k|", "") or NuA_SubsKnown(invalid, "k"), false) and ok

    ' Start with exactly the on-device record written by the old app.
    pid = "account-migration"
    sec = CreateObject("roRegistrySection", "nuviotv")
    old = { refresh: "fixture1", key: "one", name: "Existing" }
    sec.Write(NuA_Key(pid), FormatJson(old))
    ok = Check("legacy remains selected on first start", NuA_KeyOf(pid), "one") and ok
    ok = Check("legacy shown without credential fields", NuA_Accounts(pid)[0].DoesExist("refresh"), false) and ok
    ok = Check("second sign-in saved", NuA_Add(pid, { refresh: "fixture2", key: "two" }), true) and ok
    ok = Check("new sign-in selected", NuA_KeyOf(pid), "two") and ok
    ok = Check("legacy kept in picker and selectable", NuA_Accounts(pid).Count() = 2 and NuA_Select(pid, "one"), true) and ok
    ok = Check("legacy refresh value preserved", NuA_Get(pid).refresh, "fixture1") and ok
    NuA_End(pid, "one")
    NuA_Save(pid, old)
    ok = Check("late refresh cannot restore removed account", NuA_Read(pid, "one") = invalid, true) and ok
    ok = Check("remaining account selectable", NuA_Select(pid, "two"), true) and ok
    NuA_End(pid, "two")

    ' Chapters
    text = "Hi" + Chr(10) + "0:00 Intro" + Chr(10) + "1:05 - Middle" + Chr(10) + "1:02:03 End"
    parts = Nu_Chapters(text)
    ok = Check("chapters", parts.Count().ToStr() + parts[1].t + parts[2].at.ToStr(), "3Middle3723") and ok
    ok = Check("two times aren't chapters", Nu_Chapters("0:00 a" + Chr(10) + "0:10 b").Count(), 0) and ok

    ' Versions and sounds
    nl = Chr(10)
    dub = "#EXT-X-MEDIA:URI=" + q + "a" + q + ",TYPE=AUDIO,GROUP-ID=" + q + "233" + q + ",LANGUAGE=" + q + "es" + q + ",NAME=" + q + "Spanish" + q + ",DEFAULT=NO,YT-EXT-AUDIO-CONTENT-ID=" + q + "es.3" + q
    own = "#EXT-X-MEDIA:URI=" + q + "b" + q + ",TYPE=AUDIO,GROUP-ID=" + q + "233" + q + ",LANGUAGE=" + q + "zh" + q + ",NAME=" + q + "Chinese - original" + q + ",DEFAULT=NO,YT-EXT-AUDIO-CONTENT-ID=" + q + "zh.4" + q
    master = "#EXTM3U" + nl + dub + nl + own + nl + "#EXT-X-STREAM-INF:BANDWIDTH=1,CODECS=" + q + "vp09" + q + ",RESOLUTION=1920x960,AUDIO=" + q + "233" + q + nl + "https://h/1080" + nl + "#EXT-X-STREAM-INF:BANDWIDTH=1,CODECS=" + q + "avc1.6" + q + ",RESOLUTION=640x360" + nl + "https://h/360" + nl
    made = Nu_Versions(master, 720, false)
    ok = Check("up to 720p", made.count.ToStr() + (Instr(1, made.text, "h/1080") = 0).ToStr(), "1true") and ok
    ok = Check("any quality", Nu_Versions(master, 0, false).count, 2) and ok
    ok = Check("nothing that low: the lowest", Instr(1, Nu_Versions(master, 144, false).text, "h/360") > 0, true) and ok
    ok = Check("H.264 only: the lowest of those", Nu_Versions(master, 144, true).count, 1) and ok
    low = master + "#EXT-X-STREAM-INF:BANDWIDTH=1,CODECS=" + q + "vp09" + q + ",RESOLUTION=256x144" + nl + "https://h/144" + nl
    ok = Check("H.264 only, with a lower VP9", Instr(1, Nu_Versions(low, 144, true).text, "h/360") > 0, true) and ok
    ok = Check("a wide film is 1080p", Nu_Versions(master, 1080, false).count, 2) and ok
    ok = Check("the original sound", Instr(1, made.text, "original" + q + ",YT-EXT-AUDIO-CONTENT-ID=" + q + "zh.4" + q + ",DEFAULT=YES") > 0 and Instr(1, made.text, "original") < Instr(1, made.text, "Spanish"), true) and ok
    if ok then print "ALL PASSED"
end sub

function Wrap(name as string, v as object) as object
    out = {}
    out.SetModeCaseSensitive()
    out[name] = v
    return out
end function

function Piece(text as string, said as string) as object
    return { lineItemRenderer: { text: { simpleText: text, accessibility: { accessibilityData: { label: said } } } } }
end function

function Tile(id as string, kind as string, title as string, words as object, style as string, length as string) as object
    items = []
    for each w in words
        items.Push({ lineItemRenderer: { text: { simpleText: w } } })
    end for
    return Wrap("tileRenderer", { contentId: id, contentType: "TILE_CONTENT_TYPE_" + kind, onSelectCommand: { watchEndpoint: { videoId: id } }, header: { tileHeaderRenderer: { thumbnailOverlays: [Wrap("thumbnailOverlayTimeStatusRenderer", { text: { simpleText: length }, style: style })] } }, metadata: { tileMetadataRenderer: { title: { simpleText: title }, lines: [{ lineRenderer: { items: items } }] } } })
end function

function Shelf(title as string, items as object) as object
    s = { content: { horizontalListRenderer: { items: items } } }
    if title <> "" then s.headerRenderer = { shelfHeaderRenderer: { title: { simpleText: title } } }
    return Wrap("shelfRenderer", s)
end function

function Side(title as string, letter as string) as object
    params = ""
    if letter <> ""
        ba = CreateObject("roByteArray")
        ba.FromAsciiString("xx" + "UC" + String(22, letter))
        ba[0] = 202
        ba[1] = 1
        params = ba.ToBase64String().Replace("=", "%3D")
    end if
    return Wrap("tabRenderer", { title: title, endpoint: { browseEndpoint: { browseId: "FEsubscriptions", params: params } } })
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
