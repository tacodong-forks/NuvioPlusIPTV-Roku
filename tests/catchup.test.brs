' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/Catch.brs components/CatchData.brs
sub Main()
    ok = true
    a = "1783419300".ToInt() ' 2026-07-07 10:15 UTC
    b = a + 1800
    now = b + 3600
    main = "https://provider.test"

    ' Which programs can be replayed
    two = Catch_Unpack(Catch_Pack("xtream", 2, "", 0, ""), main + "/live/u/p/17.ts")
    ok = Check("in the archive", Catch_Can(two, a, now), true) and ok
    ok = Check("still to come", Catch_Can(two, now, now), false) and ok
    ok = Check("too old", Catch_Can(two, now - 3 * 86400, now), false) and ok
    ok = Check("no archive", Catch_Can(Catch_Unpack("", main), a, now), false) and ok

    ' Xtream: provider's time, and the channel address's query kept
    x = Catch_Unpack(Catch_Pack("xtream", 2, "", 0, ""), main + "/live/u/p/17.ts?auth=fixture")
    t = Catch_Attempts(x, a, b, now, -14400)
    replay = main + "/timeshift/u/p/30/2026-07-07:06-15/17"
    ok = Check("xtream hls", t[0].url, replay + ".m3u8?auth=fixture") and ok
    ok = Check("xtream ts", t[1].url, replay + ".ts?auth=fixture") and ok
    ok = Check("xtream php", t[2].url, main + "/streaming/timeshift.php?username=u&password=p&stream=17&start=2026-07-07:06-15&duration=30") and ok
    tsFirst = Catch_Attempts(x, a, b, now, -14400, false)
    ok = Check("TS preference keeps HLS fallback", tsFirst[0].fmt + "/" + tsFirst[1].fmt, "ts/hls") and ok
    t = Catch_Attempts(x, a, b, a + 660, -14400)
    ok = Check("on now: only what has aired", t[2].url, main + "/timeshift/u/p/11/2026-07-07:06-15/17.m3u8?auth=fixture") and ok

    ' The other kinds
    s = a.ToStr()
    t = Catch_Attempts(Catch_Unpack(Catch_Pack("shift", 1, "", 0, ""), main + "/watch?t=1"), a, b, now, invalid)
    ok = Check("shift", t[0].url, main + "/watch?t=1&utc=" + s + "&lutc=" + now.ToStr()) and ok
    t = Catch_Attempts(Catch_Unpack(Catch_Pack("append", 1, "?s=${start:Y-m-d:H-M}&d={duration:60}", 3600, ""), main + "/live"), a, b, now, invalid)
    ok = Check("append with correction", t[0].url, main + "/live?s=2026-07-07:11-15&d=30") and ok
    t = Catch_Attempts(Catch_Unpack(Catch_Pack("flussonic", 1, "", 0, ""), main + "/stream/index.m3u8?q=test"), a, b, now, invalid)
    ok = Check("flussonic", t[0].url, main + "/stream/index-" + s + "-1800.m3u8?q=test") and ok
    t = Catch_Attempts(Catch_Unpack(Catch_Pack("default", 1, main + "/x/{utc}/{utcend}/{other}", 0, ""), main + "/a"), a, b, now, invalid)
    ok = Check("template", t[0].url, main + "/x/" + s + "/" + b.ToStr() + "/{other}") and ok

    ' Playlists
    q = Chr(34)
    ok = Check("plain channel", Catch_FromM3u("#EXTINF:-1 tvg-id=" + q + "a" + q + ",A"), "") and ok
    info = Catch_Unpack(Catch_FromM3u("#EXTINF:-1 catchup=" + q + "append" + q + " catchup-days=" + q + "7" + q + " catchup-source=" + q + "?utc={utc}" + q + " catchup-correction=" + q + "-1.5" + q + ",A"), "u")
    ok = Check("kind", info.kind, "append") and ok
    ok = Check("days", info.days, 7) and ok
    ok = Check("source", info.source, "?utc={utc}") and ok
    ok = Check("correction", info.fix, -5400) and ok
    info = Catch_Unpack(Catch_FromM3u("#EXTINF:-1 tvg-rec=" + q + "3" + q + ",A"), "u")
    ok = Check("tvg-rec", info.kind + info.days.ToStr(), "default3") and ok

    ' Merged channels keep the address that has the archive, through saving
    merged = Iptv_Merge([{ k: "1", n: "A", t: "a", e: "a", u: "http://h/one", g: "", l: "" }, { k: "2", n: "A HD", t: "a", e: "a", u: "http://h/two", g: "", l: "", cu: Catch_Pack("shift", 4, "", 0, "") }])
    pack = Iptv_Pack({ ok: true, errors: [], channels: merged })
    f = pack.rows.Split(Chr(9))
    info = Catch_Unpack(f[7], f[4])
    ok = Check("merged address", info.url, "http://h/two") and ok
    ok = Check("days of guide to keep", pack.past["a"], 4) and ok
    pack = Iptv_Pack({ ok: true, errors: [], channels: Iptv_Merge([{ k: "1", n: "A", t: "a", e: "a", u: "http://h/one", g: "", l: "" }]) })
    ok = Check("other channels take no more room", pack.rows.Split(Chr(9)).Count(), 7) and ok
    f = Iptv_Pack({ ok: true, errors: [], channels: [{ k: "1", n: "A", t: "", e: "guessed", u: "http://h/one", g: "", l: "" }] }).rows.Split(Chr(9))
    ok = Check("a guessed guide ID is told apart", f.Count().ToStr() + f[7] + f[8] + f[9], "10A") and ok

    ' The provider's clock
    ok = Check("offset", Catch_Offset({ server_info: { timestamp_now: a, time_now: "2026-07-07 06:15:04" } }), -14400) and ok
    ok = Check("offset ahead", Catch_Offset({ server_info: { timestamp_now: a.ToStr(), time_now: "2026-07-07 15:44:58" } }), 19800) and ok
    ok = Check("no clock", Catch_Offset({}) = invalid, true) and ok
    if ok then print "ALL PASSED"
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
