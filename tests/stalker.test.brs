' uses: components/Util.brs components/I18n.brs components/Config.brs components/ForkConfig.brs components/Store.brs components/IptvLists.brs components/SetupSync.brs components/Catch.brs components/Iptv.brs components/Stalker.brs components/StalkerSync.brs components/StalkerData.brs
sub Main()
    ok = true
    q = Chr(34)

    ' What people type
    for each typed in ["00:1a:79:aa:bb:cc", "00-1A-79-AA-BB-CC", "001A79AABBCC", " 00 1a 79 aa bb cc "]
        ok = Check("mac " + typed, Stalker_Mac(typed), "00:1A:79:AA:BB:CC") and ok
    end for
    for each bad in ["", "00:1A:79:", "00:1A:79:AA:BB:CG", "00:1A:79:AA:BB:CC:DD", "001A79AABBC"]
        ok = Check("bad mac " + bad, Stalker_Mac(bad), "") and ok
    end for
    ok = Check("address", Stalker_Address(" tv.test:8080/c/ "), "http://tv.test:8080/c/") and ok
    for each bad in ["", "http://", "ftp://tv.test", "http://a b", "http://me@tv.test"]
        ok = Check("bad address " + bad, Stalker_Address(bad), "") and ok
    end for
    e = Stalker_Entry({ server: "tv.test/c/", mac: "001A79AABBCC", user: "", pass: "", name: "" }, "A")
    ok = Check("entry", e.err + e.lst.name + e.lst.type + e.lst.owner, "tv.teststalkerA") and ok
    ok = Check("entry without a MAC", Stalker_Entry({ server: "tv.test", mac: "1" }, "A").err, "mac") and ok

    ' Where the portal may answer
    ok = Check("root", Stalker_Endpoints("http://tv.test/").Join(" "), "http://tv.test/portal.php http://tv.test/server/load.php http://tv.test/stalker_portal/server/load.php") and ok
    ok = Check("/c/", Stalker_Endpoints("http://tv.test:8080/stalker_portal/c/").Join(" "), "http://tv.test:8080/stalker_portal/portal.php http://tv.test:8080/stalker_portal/server/load.php") and ok
    ok = Check("c/index.html", Stalker_Endpoints("http://tv.test/c/index.html")[0], "http://tv.test/portal.php") and ok
    ok = Check("the file itself", Stalker_Endpoints("http://tv.test/x/server/load.php?a=1").Join(" "), "http://tv.test/x/server/load.php?a=1 http://tv.test/x/portal.php http://tv.test/x/server/load.php") and ok
    ok = Check("another file", Stalker_Endpoints("http://tv.test/p/api.php").Join(" "), "http://tv.test/p/api.php http://tv.test/p/portal.php http://tv.test/p/server/load.php") and ok
    ep = "http://tv.test/stalker_portal/server/load.php"
    ok = Check("folder", Stalker_Base(ep) + " " + Stalker_Base("http://tv.test/portal.php"), "http://tv.test/stalker_portal/ http://tv.test/") and ok
    ok = Check("request", Stalker_Request(ep, [["type", "itv"], ["cmd", "ffmpeg http://a/b"]]), ep + "?type=itv&cmd=ffmpeg%20http%3A%2F%2Fa%2Fb&JsHttpRequest=1-xml") and ok
    h = Stalker_Headers({ mac: "00:1A:79:AA:BB:CC", sn: "" }, ep, "T")
    ok = Check("headers", h["Cookie"] + "|" + h["Authorization"] + "|" + h["Referer"], "mac=00%3A1A%3A79%3AAA%3ABB%3ACC; stb_lang=en; timezone=UTC|Bearer T|http://tv.test/stalker_portal/c/") and ok

    ' Answers
    ok = Check("fine", Stalker_Read(200, "{" + q + "js" + q + ":[]}", "x").err, "") and ok
    ok = Check("expired", Stalker_Read(200, "Authorization failed.", "x").err, "auth") and ok
    ok = Check("expired inside", Stalker_Read(200, "{" + q + "js" + q + ":{" + q + "error" + q + ":" + q + "Token expired" + q + "}}", "x").err, "auth") and ok
    ok = Check("web page", Stalker_Read(200, "<html>", "x").err, "invalid") and ok
    ok = Check("codes", Stalker_Read(404, "", "x").err + Stalker_Read(502, "", "x").err + Stalker_Read(-6, "", "x").err + Stalker_Read(0, "", "x").err, "unsupportedservernotfoundtimeout") and ok
    ok = Check("rows", Stalker_Rows({ data: [{ id: 1 }, { id: 2 }] }).Count() + Stalker_Rows({ a: { id: 1 } }).Count() + Stalker_Rows([]).Count(), 3) and ok
    ok = Check("not rows", Stalker_Rows(false) = invalid and Stalker_Rows({ data: "x" }) = invalid, true) and ok

    ' Links
    ref = Stalker_Unpack(Stalker_Pack("l-1", true, "5|a", "ffmpeg http://a/b|c"))
    ok = Check("channel address", ref.lid + " " + ref.id + " " + ref.cmd + " " + ref.fixed.ToStr(), "l-1 5|a ffmpeg http://a/b|c true") and ok
    ok = Check("other address", Stalker_Unpack("http://a") = invalid, true) and ok
    ok = Check("direct", Stalker_Direct("ffrt3  http://cdn.test/a.ts"), "http://cdn.test/a.ts") and ok
    ok = Check("placeholders", Stalker_Direct("ffmpeg http://localhost/ch/1_") + Stalker_Direct("http://127.0.0.1:88/x") + Stalker_Direct("/ch/1"), "") and ok
    ok = Check("whole link", Stalker_Resolved("ffmpeg http://cdn.test/1?t=2", ep, ""), "http://cdn.test/1?t=2") and ok
    ok = Check("from the folder", Stalker_Resolved("/media/1.ts", ep, ""), "http://tv.test/stalker_portal/media/1.ts") and ok
    ok = Check("folder not twice", Stalker_Resolved("/stalker_portal/media/1.ts", ep, ""), "http://tv.test/stalker_portal/media/1.ts") and ok
    ok = Check("only a query", Stalker_Resolved("?token=1", ep, "ffmpeg http://cdn.test/a.ts?old=1"), "http://cdn.test/a.ts?token=1") and ok
    ok = Check("no link", Stalker_Resolved("", ep, "") + Stalker_Resolved("ffmpeg http://localhost/x", ep, "") + Stalker_Resolved("rtsp://a/b", ep, ""), "") and ok
    ok = Check("logo", Stalker_Image("/i/1.png", ep) + " " + Stalker_Image("i/1.png", ep), "http://tv.test/i/1.png http://tv.test/stalker_portal/i/1.png") and ok
    for each pair in [["/a/1.ts?t=1", "/a/1.m3u8?t=1"], ["/play/live.php?stream=1&extension=ts&play_token=x", "/play/live.php?stream=1&extension=m3u8&play_token=x"], ["/ch/mpegts?token=1", "/ch/index.m3u8?token=1"], ["/live/u/p/12?play_token=x", "/live/u/p/12.m3u8?play_token=x"], ["/a/x.m3u8", "/a/x.m3u8"], ["/udp/1", "/udp/1"]]
        ok = Check("hls " + pair[0], Stalker_Hls("http://c.test:80" + pair[0]), "http://c.test:80" + pair[1]) and ok
    end for

    ' Channels
    c = Stalker_Channel({ id: 7, name: "Seven", cmd: "ffmpeg http://localhost/ch/7_", tv_genre_id: "3", use_http_tmp_link: "1", use_load_balancing: 0, xmltv_id: "seven.x", tv_archive: 1, tv_archive_duration: "72", logo: "" }, "L", ep, { "3": "News" })
    ok = Check("channel", [c.k, c.n, c.g, c.e, c.u].Join(" "), "L:7 Seven News seven.x stalker:L|t|7|ffmpeg http://localhost/ch/7_") and ok
    ok = Check("days kept", Catch_Unpack(c.cu, c.u).days, 3) and ok
    ok = Check("no link needed", Stalker_Unpack(Stalker_Channel({ id: 7, cmd: "http://a/1", use_http_tmp_link: 0 }, "L", ep, {}).u).fixed, true) and ok
    ok = Check("unknown: ask for a link", Stalker_Unpack(Stalker_Channel({ id: 7, cmd: "http://a/1" }, "L", ep, {}).u).fixed, false) and ok
    ok = Check("hours and days", Stalker_Days(168).ToStr() + Stalker_Days(7).ToStr() + Stalker_Days(24).ToStr() + Stalker_Days(100).ToStr(), "7715") and ok

    ' Guide
    list = Stalker_Programs([{ id: "9", name: "A" + Chr(9) + "b", start_timestamp: "1783419300", stop_timestamp: 1783421100, mark_archive: "1" }, { name: "B", time: "2026-07-07 10:45:00", time_to: "2026-07-07 11:15:00" }, { name: "no time" }], "UTC")
    ok = Check("programs", list.Count().ToStr() + list[0].t + list[0].r + list[1].t + list[1].r, "2A b9B") and ok
    ok = Check("dates as text", list[1].a, list[0].b) and ok
    ok = Check("another zone isn't guessed", Stalker_Time("2026-07-07 10:45:00", "Europe/Kyiv"), 0) and ok
    ok = Check("joined", Stalker_Join([{ a: 1, t: "old" }, { a: 3 }], [{ a: 1, t: "new" }, { a: 2 }]).Count(), 3) and ok

    ' Setup Sync: our apps' shape, both ways
    raw = J("{'id':'p3','name':'Portal','sourceType':'stalker','url':'','enabled':true,'importLive':true,'guidesOff':['g'],'stalkerConfig':{'portalUrl':'http://tv.test/c/','mac':'00:1a:79:aa:bb:cc','username':'','password':'','serialNumber':'S1','deviceId':'','deviceId2':'','signature':'','timezone':'Europe/Paris','language':'en','Later':12345678901234567890}}")
    it = SSync_Item(raw)
    ok = Check("read", [it.src.type, it.src.name, it.src.server, it.src.sn, it.src.tz].Join(" "), "stalker Portal http://tv.test/c/ S1 Europe/Paris") and ok
    ok = Check("without an address", SSync_Item(J("{'id':'p','sourceType':'stalker','stalkerConfig':{'mac':'00:1A:79:AA:BB:CC'}}")).src = invalid, true) and ok
    ok = Check("older name", SSync_Item(raw.Replace("stalkerConfig", "stalker").Replace(J("'sourceType':'stalker'"), J("'x':1"))).src.server, "http://tv.test/c/") and ok
    r = SSync_Merge([], [], "A", "[" + raw + "]", [])
    lst = r.all[0]
    ok = Check("comes in", r.ok and r.localChanged and not r.remoteChanged and r.all.Count() = 1, true) and ok
    ok = Check("comes in whole", lst.id + lst.mac + lst.sn + lst.owner, "p300:1a:79:aa:bb:ccS1A") and ok
    again = SSync_Merge(r.base, r.all, "A", r.text, [])
    ok = Check("settled", again.localChanged or again.remoteChanged, false) and ok
    lst.mac = "00:1A:79:AA:BB:DD"
    out = SSync_Merge(r.base, [lst], "A", r.text, [])
    ok = Check("changed here", out.text, "[" + raw.Replace("00:1a:79:aa:bb:cc", "00:1A:79:AA:BB:DD") + "]") and ok
    back = SSync_Merge(r.base, r.all, "A", "[" + raw.Replace("Europe/Paris", "UTC").Replace("/c/", "/d/") + "]", [])
    ok = Check("changed there", back.all[0].tz + back.all[0].server, "UTChttp://tv.test/d/") and ok
    mine = Stalker_Entry({ server: "http://TV.test:80", mac: "001A79AABBCC", user: "", pass: "", name: "Mine" }, "A").lst
    twin = SSync_Merge([], [mine], "A", "[" + raw + "]", [])
    ok = Check("same portal, not twice", twin.all.Count().ToStr() + Str_Of(twin.all[0].sid), "1p3") and ok
    added = SSync_Merge([], [mine], "A", "[]", [])
    got = ParseJson(added.text)[0]
    ok = Check("new one", [got.sourceType, got.name, got.stalkerConfig.portalUrl, got.stalkerConfig.mac, got.stalkerConfig.timezone, got.stalkerConfig.language].Join(" "), "stalker Mine http://TV.test:80 00:1A:79:AA:BB:CC UTC en") and ok
    ok = Check("all of Android's fields", got.stalkerConfig.Count(), 10) and ok
    gone = SSync_Merge(added.base, [], "A", added.text, [mine.id])
    ok = Check("removed", gone.text, "[]") and ok

    portal = { id: "mag", sid: "sync-id", type: "stalker", name: "Old", server: "http://portal.example/c/", mac: "02:00:00:00:00:02", owner: "A", shareto: ["B"], shared: true, sportsonly: true, on: false, epg: "http://guide.example", dev: "fixture" }
    edit = Stalker_EditForm(portal)
    edit.mac = "02-00-00-00-00-03"
    edit.name = "New"
    made = Stalker_Entry(edit, "A")
    before = Stalker_Sig(portal)
    ok = Check("edit normalizes MAC", made.lst.mac, "02:00:00:00:00:03") and ok
    ok = Check("check uses same device ID", made.lst.dev, "fixture") and ok
    ok = Check("form has not changed saved portal", portal.name, "Old") and ok
    Stalker_ApplyEdit(portal, made.lst)
    ok = Check("edit invalidates session/cache signature", Stalker_Sig(portal) <> before, true) and ok
    ok = Check("edit preserves playlist identity and options", portal.id + " " + portal.sid + " " + portal.owner + " " + portal.epg, "mag sync-id A http://guide.example") and ok
    ok = Check("edit preserves sharing, Sports-only and enabled state", portal.shared and portal.shareto[0] = "B" and portal.sportsonly and not portal.on, true) and ok

    if ok then print "ALL PASSED"
end sub

function J(text as string) as string
    return text.Replace("'", Chr(34))
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if type(got) = type(want) or (GetInterface(got, "ifInt") <> invalid and GetInterface(want, "ifInt") <> invalid) or (IsStr(got) and IsStr(want)) or (IsBool(got) and IsBool(want))
        if got = want then return true
    end if
    print "FAILED "; name; ": "; got; " instead of "; want
    return false
end function
