' uses: components/Util.brs components/Iptv.brs components/IptvPrefs.brs components/IptvLists.brs components/Catch.brs components/CatchData.brs components/CatchNext.brs components/Sleep.brs
sub Main()
    ok = true
    now = "1783419300".ToInt()
    h = 3600
    info = Catch_Unpack(Catch_Pack("shift", 2, "", 0, ""), "http://h/a")
    list = []
    for i = -6 to 3
        list.Push({ a: now - 1800 + i * h, b: now + 1800 + i * h, t: "P" + i.ToStr() })
    end for
    ' P0 is on now, since half an hour ago
    ok = Check("next past program", Name(CatchNext_Pick(list, info, list[2].b, now), now), "P-3 -12600 -9000") and ok
    ok = Check("the one on now", Name(CatchNext_Pick(list, info, list[5].b, now), now), "P0 -1800 1800") and ok
    ok = Check("goes on where it had aired", Name(CatchNext_Pick(list, info, now - 900, now), now), "P0 -900 1800") and ok
    ok = Check("caught up", Name(CatchNext_Pick(list, info, now - 60, now), now), "live") and ok
    ok = Check("no guide", CatchNext_Pick(invalid, info, now - h, now) = invalid, true) and ok
    ok = Check("last one known", CatchNext_Pick([list[0]], info, list[0].b, now) = invalid, true) and ok
    ok = Check("long gap", CatchNext_Pick([list[4]], info, list[2].a, now) = invalid, true) and ok
    ok = Check("no longer in the archive", CatchNext_Pick(list, Catch_Unpack(Catch_Pack("shift", 1, "", 0, ""), "u"), now - 30 * h, now + 20 * h) = invalid, true) and ok

    ' How far it was watched
    a = now - 2 * h
    ok = Check("ended", CatchNext_Edge(a, a + h, a + h, 3590, now) - a, h) and ok
    ok = Check("aired more while watching", CatchNext_Edge(now - 1800, now + 1800, now - 900, 1500, now) - now, -300) and ok
    ok = Check("wrong length", CatchNext_Edge(a, a + h, a + h, 99999, now) - a, h) and ok

    ' From the saved guide, also what is still to come
    t = CreateObject("roDateTime").AsSeconds()
    WriteAsciiFile("tmp:/iptv_epg_dir_" + Iptv_Pid() + ".txt", "tmp:/")
    sh = Iptv_Shard("a").ToStr()
    WriteAsciiFile("tmp:/" + "p" + sh + ".tsv", Line(t - 2 * h, t - h, "Old") + Line(t - h, t - 600, "Past"))
    WriteAsciiFile("tmp:/" + "s" + sh + ".tsv", Line(t - 600, t + h, "Now") + Line(t + h, t + 2 * h, "Later"))
    p = { cu: Catch_Pack("shift", 2, "", 0, ""), url: "http://h/a", id: "A" }
    ok = Check("past list", Titles(Catch_History(p).list), "Old Past Now") and ok
    p.after = t - h
    ok = Check("what follows", Titles(Catch_History(p).list), "Past Now Later") and ok

    m.sleep = { secs: 900, clock: CreateObject("roTimespan") }
    ok = Check("sleep time left", Sleep_Left() > 895, true) and ok
    if ok then print "ALL PASSED"
end sub

function Line(a as integer, b as integer, t as string) as string
    return ["a", a.ToStr(), b.ToStr(), t].Join(Chr(9)) + Chr(10)
end function

function Titles(list as object) as string
    out = []
    for each pr in list
        out.Push(pr.t)
    end for
    return out.Join(" ")
end function

function Name(pr as dynamic, now as integer) as string
    if pr = invalid then return "none"
    if pr.live = true then return "live"
    return pr.t + " " + (pr.a - now).ToStr() + " " + (pr.b - now).ToStr()
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
