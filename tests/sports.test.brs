' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/Catch.brs components/CatchData.brs components/Sports.brs components/SportsMatch.brs components/SportsLayout.brs
sub Main()
    ok = true
    arranged = Sl_RowOrder([{ id: "a" }, { id: "b" }, { id: "c" }], ["b", "gone", "b"])
    if arranged.Count() <> 3 or arranged[0].id <> "b" or arranged[1].id <> "a" or arranged[2].id <> "c" then stop
    ok = Check("words", Sp_Norm("Atlético  vs. N.E.C. & Köln!"), " atletico vs nec and koln ") and ok
    ok = Check("winter day", Sp_EasternDay(Sp_IsoTime("2026-12-29T04:30Z")), "20261228") and ok
    lg = { id: "hockey/nhl" }
    ok = Check("a New York day", Sp_Urls(lg, Sp_IsoTime("2026-12-28T05:00Z")).Join(" "), "https://site.api.espn.com/apis/site/v2/sports/hockey/nhl/scoreboard?dates=20261228&limit=1000") and ok
    west = Sp_Urls(lg, Sp_IsoTime("2026-12-28T08:00Z"))
    ok = Check("a Los Angeles day", west.Count(), 2) and ok
    ok = Check("never a range", Instr(1, west.Join(" "), "20261228-") = 0 and Instr(1, west[1], "dates=20261229&") > 0, true) and ok
    ok = Check("summer day", Sp_EasternDay(Sp_IsoTime("2026-07-08T04:30Z")), "20260708") and ok
    nfl = Sp_League("football/nfl")
    st = { type: { name: "STATUS_SCHEDULED", state: "pre", shortDetail: "" } }
    raw = { id: "1", date: "2026-12-28T18:00Z", name: "Chicago Bears at Detroit Lions", competitions: [{ status: st, broadcasts: [{ market: "national", names: ["FOX"] }], competitors: [
        { homeAway: "home", score: "0", team: { shortDisplayName: "Lions", displayName: "Detroit Lions", abbreviation: "DET", location: "Detroit" } }
        { homeAway: "away", score: "0", team: { shortDisplayName: "Bears", displayName: "Chicago Bears", abbreviation: "CHI", location: "Chicago" } }
    ] }] }
    now = Sp_IsoTime("2026-12-28T17:30Z")
    ev = Sp_Event(nfl, raw, now)
    ok = Check("away", ev.away.name, "Bears") and ok
    ok = Check("no score before it starts", ev.home.score, "") and ok
    t = Sp_Terms(ev)
    ok = Check("both teams", Sp_Score(t, Sp_Norm("NFL Football: Bears at Lions"), " "), 100) and ok
    ok = Check("one team and the league", Sp_Score(t, Sp_Norm("NFL: Lions pregame"), " "), 58) and ok
    ok = Check("city only", Sp_Score(t, Sp_Norm("Detroit news"), " "), 0) and ok
    ok = Check("short names", Sp_InName(t, Sp_Norm("NFL 03: CHI vs DET")), true) and ok
    ok = Check("another game", Sp_OtherGame(t, Sp_Norm("Bills at Raiders")), true) and ok
    ok = Check("FOX News is not FOX", Sp_IsNetwork(Sp_Network("FOX"), Sp_Norm("FOX News HD")), false) and ok
    ok = Check("local FOX", Sp_IsNetwork(Sp_Network("FOX"), Sp_Norm("US: FOX 2 Detroit")), true) and ok
    ok = Check("regional network", Sp_IsNetwork(Sp_Network("FanDuel Sports Network Detroit"), Sp_Norm("FanDuel Sports Detroit HD")), true) and ok

    ' The whole search, with a guide on disk
    a = Sp_IsoTime("2026-12-28T18:00Z")
    rows = [["k1", "US: FOX 2 Detroit", "US", "", "http://h/1", "fox2.us", ""], ["k2", "FOX News", "US", "", "http://h/2", "foxnews", ""], ["k3", "NFL 03: Bears @ Lions", "Events", "", "http://h/3", "", ""], ["k4", "Sky Action", "UK", "", "http://h/4", "sky.uk", "", "shift" + Chr(2) + "3"], ["k5", "Hidden Bears Lions", "US", "", "http://h/5", "", ""], ["k6", "US: FOX 4 Dallas", "US", "", "http://h/6", "fox4.us", ""], ["k7", "FOX 12: Bills vs. Raiders", "Events", "", "http://h/7", "", ""], ["k8", "##### US FOX PPV #####", "US", "", "http://h/8", "", ""], ["k9", "NFL 07: Bills vs. Raiders", "Events", "", "http://h/9", "sky.uk", ""]]
    lines = []
    for each r in rows
        lines.Push(r.Join(Chr(9)))
    end for
    guide = {}
    Guide_Add(guide, "fox2.us", a, a + 10800, "NFL Football", "Regional coverage")
    Guide_Add(guide, "sky.uk", a - 1800, a + 12600, "Live NFL", "Chicago Bears take on the Detroit Lions")
    Guide_Add(guide, "sky.uk", a + 40000, a + 50000, "Bears at Lions", "Repeat")
    Guide_Add(guide, "foxnews", a, a + 3600, "Bears and Lions highlights", "")
    Guide_Add(guide, "fox4.us", a, a + 10800, "NFL Football: Cowboys at Eagles", "")
    for each sh in guide
        WriteAsciiFile("tmp:/s" + sh + ".tsv", guide[sh])
    end for
    r = Sp_MatchAll({ events: [ev], rows: lines.Join(Chr(10)), guideDir: "tmp:/", shift: 0, now: now, hidden: { k5: true }, hiddenGroups: {}, locks: {}, names: {}, region: "US", language: "en" })
    got = r[ev.id]
    if got = invalid then got = []
    names = []
    for each g in got
        names.Push(g.k + "=" + g.score.ToStr())
    end for
    ok = Check("channels found", names.Join(" "), "k3=95 k4=82 k1=52") and ok
    ok = Check("show times kept", got.Count() > 1 and got[1].a = a - 1800, true) and ok
    ok = Check("Vietnamese", Str_Glyphs("Người Vợ Cuối Cùng · Lấy cảm hứng, Ử Ỹ đ"), "Nguòi Vo Cuôi Cùng · Lây cam húng, U Y đ") and ok
    ok = Check("emoji", Str_Shown("📺 News"), "News") and ok
    ok = Check("a long channel number", Str_Any(ParseJson("{""id"":15473350}").id), "15473350") and ok
    ok = Check("raised letters", Str_Glyphs("4K ᵂᵉᵇ⁻ᵈˡ · HDR¹⁰"), "4K Web-dl · HDR10") and ok
    ok = Check("small capitals", Str_Glyphs("DD+ 5.1 | ᴇɴ/ᴊᴀ ꜱᴜʙ"), "DD+ 5.1 | EN/JA SUB") and ok
    ok = Check("a heading", Sp_Banner("##### UK ESPN+ PPV #####"), true) and ok
    ok = Check("not a heading", Sp_Banner("US: FOX 2 - Detroit (HD)"), false) and ok
    if ok then print "ALL PASSED"
end sub

sub Guide_Add(guide as object, id as string, a as integer, b as integer, t as string, d as string)
    sh = Iptv_Shard(id).ToStr()
    guide[sh] = Str_Of(guide[sh]) + [id, a.ToStr(), b.ToStr(), t, d, "", "", ""].Join(Chr(9)) + Chr(10)
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
