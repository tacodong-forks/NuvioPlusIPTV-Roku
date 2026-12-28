' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/Catch.brs components/CatchData.brs components/Sports.brs components/SportsMatch.brs components/SportsGame.brs components/SportsFix.brs components/SportsProbe.brs components/SportsClips.brs components/SportsReplay.brs components/SportsMore.brs components/SportsMoreGame.brs
sub Main()
    ok = Fix_Tests()
    ok = Probe_Tests() and ok
    ok = Clip_Tests() and ok
    ok = Replay_Tests() and ok
    ok = More_Tests() and ok
    if ok then print "ALL PASSED"
end sub

function Fix_Game(id as string, a as integer) as object
    return { id: "football/nfl:" + id, lg: "football/nfl", sport: "AMERICAN_FOOTBALL", short: "NFL", state: "pre", a: a, b: a + 11700, tv: ["FOX"], title: "Bears at Lions", status: "", note: "", away: { id: "3", name: "Bears", full: "Chicago Bears", abbr: "CHI", city: "Chicago" }, home: { id: "8", name: "Lions", full: "Detroit Lions", abbr: "DET", city: "Detroit" } }
end function

function Keys(list as dynamic) as string
    out = []
    if list = invalid then return "none"
    for each c in list
        out.Push(c.k + "=" + c.score.ToStr())
    end for
    return out.Join(" ")
end function

function Fix_Tests() as boolean
    a = Sp_IsoTime("2027-01-15T08:00Z")
    game = Fix_Game("1", a)
    later = Fix_Game("2", a + 604800)
    rows = [["L:1", "US: FOX 2 Detroit", "US", "", "http://h/1", "fox2.us", ""], ["L:2", "Sky Action HD", "UK", "", "http://h/2", "sky.uk", "", "shift" + Chr(2) + "3"], ["L:3", "Secret Action", "Adult", "", "http://h/3", "", ""], ["L:4", "Fútbol Uno", "ES", "", "http://h/4", "", ""], ["M:9", "Sky Action HD", "UK", "", "http://h/9", "sky.uk", ""]]
    lines = []
    for each r in rows
        lines.Push(r.Join(Chr(9)))
    end for
    p = { events: [game, later], rows: lines.Join(Chr(10)), hidden: {}, hiddenGroups: {}, locks: { Adult: true }, names: {} }
    base = { k: "L:1", n: "US: FOX 2 Detroit", score: 82, cu: "", u: "http://h/1", e: "fox2.us", a: 5, b: 6, t: "NFL" }
    sky = { k: "L:2", n: "Sky Action HD", e: "sky.uk" }
    ok = true

    fix = Sfix_Pick(invalid, game, sky, "ev", "", a)
    r = Sfix_Apply(One(game.id, base), p, fix)
    ok = Check("only this game", Keys(r[game.id]) + ", " + Keys(r[later.id]), "L:2=200 L:1=82, none") and ok
    ok = Check("its archive", r[game.id][0].cu <> "" and r[game.id][0].u = "http://h/2", true) and ok

    fix = Sfix_Pick(invalid, game, sky, "team", Sfix_TeamKey(game, game.home), a)
    r = Sfix_Apply(One(game.id, base), p, fix)
    ok = Check("the team's next game too", Keys(r[later.id]), "L:2=150") and ok
    fix = Sfix_Pick(invalid, game, sky, "net", Sp_NetKey("FOX"), a)
    r = Sfix_Apply(One(later.id, base), p, fix)
    ok = Check("a network stays under a listed game", Keys(r[later.id]), "L:1=82 L:2=75") and ok
    fix = Sfix_Pick(invalid, game, { k: "L:1", n: "US: FOX 2 Detroit", e: "fox2.us" }, "lg", "", a)
    r = Sfix_Apply(One(later.id, base), p, fix)
    ok = Check("a competition, with what the guide said", Keys(r[later.id]) + r[later.id][0].t, "L:1=140NFL") and ok

    moved = { k: "L:77", n: "Sky Action", e: "sky.uk" }
    r = Sfix_Apply({}, p, Sfix_Pick(invalid, game, moved, "ev", "", a))
    ok = Check("found again after renumbering, same playlist", Keys(r[game.id]), "L:2=200") and ok
    r = Sfix_Apply({}, p, Sfix_Pick(invalid, game, { k: "L:3", n: "Secret Action", e: "secret action" }, "ev", "", a))
    ok = Check("locked groups stay out", Keys(r[game.id]), "none") and ok

    fix = Sfix_Pick(invalid, game, { k: "L:1", n: "x", e: "fox2.us" }, "team", Sfix_TeamKey(game, game.home), a)
    fix = Sfix_Block(ParseJson(FormatJson(fix)), game, "L:1")
    r = Sfix_Apply(One(game.id, base), p, fix)
    ok = Check("not this channel", Keys(r[game.id]) + ", " + fix.team.Count().ToStr() + fix.ev.Count().ToStr(), "none, 00") and ok
    ok = Check("something to undo", Sfix_Any(fix, game), true) and ok
    ok = Check("nothing after undoing", Sfix_Any(Sfix_Reset(fix, game), game), false) and ok
    fix = Sfix_Pick(fix, game, base, "ev", "", a)
    ok = Check("picking it again allows it", fix.no.Count(), 0) and ok
    fix = Sfix_Pick(fix, later, base, "ev", "", later.a)
    ok = Check("old games are forgotten", fix.ev.Count(), 1) and ok

    found = Sfix_Search("action", p)
    ok = Check("search", found.Count(), 2) and ok
    ok = Check("search over marks", Sfix_Search("sky action", p).Count(), 2) and ok
    ok = Check("search without accents", Sfix_Search("futbol uno", p).Count(), 1) and ok
    ok = Check("one letter is too little", Sfix_Search("a", p).Count(), 0) and ok

    ' A game that ended days ago, from the guide kept for replays
    sh = Iptv_Shard("sky.uk").ToStr()
    WriteAsciiFile("tmp:/p" + sh + ".tsv", ["sky.uk", a.ToStr(), (a + 10800).ToStr(), "NFL: Bears at Lions"].Join(Chr(9)) + Chr(10))
    p.guideDir = "tmp:/"
    p.shift = 0
    p.region = "UK"
    p.language = "en"
    p.now = game.b
    p.past = true
    game.state = "post"
    p.events = [game]
    r = Sp_MatchAll(p)
    has = false
    if r[game.id] <> invalid
        for each c in r[game.id]
            if c.k = "L:2" and c.a = a and c.cu <> "" then has = true
        end for
    end if
    ok = Check("a replay from the past guide", has, true) and ok
    return ok
end function

function One(id as string, c as object) as object
    out = {}
    out[id] = [ParseJson(FormatJson(c))]
    return out
end function

function Probe_Tests() as boolean
    ok = true
    ok = Check("one account", Sprobe_Account("http://h:80/live/u/p/1.m3u8") = Sprobe_Account("http://h:80/u/p/2.ts"), true) and ok
    ok = Check("two accounts", Sprobe_Account("http://h:80/live/u/p/1.m3u8") = Sprobe_Account("http://h:80/live/w/p/1.m3u8"), false) and ok
    ok = Check("as the player does", Sprobe_Urls("http://h/a/1.ts?x=1").Join(" "), "http://h/a/1.m3u8?x=1 http://h/a/1.ts?x=1") and ok
    ok = Check("playlist", Sprobe_Judge(200, 35, "#EXTM3U" + Chr(10) + "#EXTINF:10,", 40, true), "ok") and ok
    ok = Check("playlist without anything", Sprobe_Judge(200, 35, "#EXTM3U" + Chr(10) + "#EXT-X-TARGETDURATION:10", 40, true), "bad") and ok
    ok = Check("stream still coming", Sprobe_Judge(0, 71, "", 5000, false), "ok") and ok
    ok = Check("too early", Sprobe_Judge(0, -1, "", 0, false), "more") and ok
    ok = Check("not found", Sprobe_Judge(404, 60, "<html>", 6, true), "bad") and ok
    ok = Check("no answer", Sprobe_Judge(0, -1, "", 0, true), "bad") and ok
    ok = Check("busy account isn't a broken channel", Sprobe_Judge(403, -1, "", 0, true), "") and ok
    ok = Check("account in use", Sprobe_Full({ user_info: { active_cons: "1", max_connections: "1" } }), true) and ok
    ok = Check("account free", Sprobe_Full({ user_info: { active_cons: "0", max_connections: "1" } }), false) and ok
    list = [{ k: "a", u: "http://h/live/u/p/1.m3u8" }, { k: "b", u: "http://i/x.m3u8" }, { k: "c", u: "http://i/y.m3u8" }]
    known = { b: { s: "bad", at: 1000 } }
    ok = Check("nothing on the account that plays", Sprobe_Due(list, known, Sprobe_Account(list[0].u), 1100).Count(), 1) and ok
    ok = Check("again after ten minutes", Sprobe_Due(list, known, "", 1700).Count(), 3) and ok
    rest = Sprobe_Rest(list, "a", known)
    ok = Check("the broken one last", rest[0].k + " " + rest[1].k, "c b") and ok
    ok = Check("backup includes source data", rest[0].u, list[2].u) and ok
    return ok
end function

function Clip_Tests() as boolean
    video = ParseJson("{""headline"":""TD!"",""duration"":22,""tracking"":{""coverageType"":""OnePlay""},""links"":{""source"":{""href"":""https://a/1.mp4"",""HD"":{""href"":""https://a/1.mp4""},""HLS"":{""href"":""https://b/1.m3u8""}}}}")
    main = ParseJson("{""headline"":""Bears vs. Lions: Game Highlight"",""tracking"":{""coverageType"":""Final Game Highlight""},""links"":{""source"":{""href"":""https://a/2.mp4""}}}")
    plain = ParseJson("{""headline"":""Not safe"",""links"":{""source"":{""href"":""http://a/3.mp4""}}}")
    clips = Sclip_Parse({ header: { id: "7" }, videos: [video, main, plain, video] }, "7")
    ok = Check("clips", clips.Count(), 2)
    ok = Check("highlights first", clips.Count() = 2 and clips[0].kind = "highlights" and clips[1].urls.Join(" ") = "https://b/1.m3u8 https://a/1.mp4", true) and ok
    ok = Check("another game's summary", Sclip_Parse({ header: { id: "8" }, videos: [video] }, "7").Count(), 0) and ok
    ok = Check("no videos", Sclip_Parse({}, "7").Count(), 0) and ok
    return ok
end function

function More_Tests() as boolean
    ok = true
    now = Sp_IsoTime("2026-12-29T02:00Z")
    file = ParseJson("{""events"":[{""id"":""1"",""league"":""wwe"",""name"":""RAW #1753"",""start"":""2026-12-29T01:00:00Z"",""hasTime"":true,""venue"":""Arena"",""city"":null},{""id"":""2"",""league"":""boxing"",""name"":""Amanda Serrano vs Skye Falzon"",""start"":""2027-01-09T00:00:00Z"",""hasTime"":true},{""id"":""3"",""league"":""boxing"",""name"":""Zuffa Boxing 15: Berlanga vs Coyle"",""start"":""2027-01-29T00:00:00Z"",""hasTime"":false},{""id"":""4"",""league"":""tna"",""name"":""iMPACT"",""start"":""2027-01-01T01:00:00Z""}]}")
    wwe = Sp_League("guide/wwe")
    raw = Smore_Body(wwe, file, now, now).events
    ok = Check("wrestling", raw.Count(), 1) and ok
    ev = Sp_Event(wwe, raw[0], now)
    ok = Check("on now, by the clock", ev.id + " " + ev.state + " " + ev.note, "guide/wwe:1 live Arena") and ok
    ok = Check("RAW in the guide", Sp_Score(Sp_Terms(ev), Sp_Norm("WWE Monday Night RAW"), " "), 92) and ok
    ok = Check("another show", Sp_Score(Sp_Terms(ev), Sp_Norm("WWE NXT"), " "), 0) and ok
    fight = Sp_League("guide/boxing")
    raw = Smore_Body(fight, file, now, now).events
    ev = Sp_Event(fight, raw[0], now)
    ok = Check("a fight in the guide", Sp_Score(Sp_Terms(ev), Sp_Norm("Boxing: Serrano v Falzon"), " "), 100) and ok
    ev = Sp_Event(fight, raw[1], now)
    ok = Check("only the day is known", Catch_Time("Y-m-d H", ev.a, invalid), "2027-01-29 12") and ok
    ok = Check("not a list", Smore_Body(fight, { a: 1 }, now, now) = invalid, true) and ok

    panel = Sp_League("cricket/panel")
    day = Sp_IsoTime("2026-12-28T05:00Z")
    now = Sp_IsoTime("2026-12-28T15:00Z")
    st = "{""type"":{""state"":""in"",""name"":""""}}"
    two = """competitors"":[{""homeAway"":""home"",""team"":{""shortDisplayName"":""SA"",""displayName"":""South Africa"",""abbreviation"":""SA""}},{""homeAway"":""away"",""team"":{""shortDisplayName"":""ENG"",""displayName"":""England"",""abbreviation"":""ENG""}}]"
    body = ParseJson("{""scores"":[{""events"":[{""id"":""5"",""date"":""2026-12-26T08:00Z"",""status"":" + st + ",""competitions"":[{""class"":{""generalClassCard"":""Test""}," + two + "}]},{""id"":""6"",""date"":""2026-12-28T08:00Z"",""competitions"":[{""class"":{""generalClassCard"":""First-class""}}]}]}]}")
    raw = Smore_Body(panel, body, day, now).events
    ok = Check("only internationals", raw.Count(), 1) and ok
    ev = Sp_Event(panel, raw[0], now)
    ok = Check("today's play", ev.home.name + " " + (ev.a - Sp_IsoTime("2026-12-28T08:00Z")).ToStr(), "South Africa 0") and ok
    ok = Check("its page", Smore_Path("cricket/panel") + Smore_Path("soccer/eng.1"), "cricket/8048soccer/eng.1") and ok

    milb = Sp_League("milb/11")
    body = ParseJson("{""dates"":[{""games"":[{""gamePk"":815497,""gameDate"":""2026-08-12T16:05:00Z"",""status"":{""abstractGameState"":""Final"",""detailedState"":""Final""},""venue"":{""name"":""Polar Park""},""broadcasts"":[{""type"":""TV"",""name"":""MiLB.TV""},{""type"":""AM"",""name"":""Radio""}],""linescore"":{""innings"":[{""home"":{""runs"":2},""away"":{""runs"":1}}]},""teams"":{""away"":{""score"":1,""team"":{""id"":422,""name"":""Buffalo Bisons"",""teamName"":""Bisons"",""abbreviation"":""BUF""}},""home"":{""score"":2,""isWinner"":true,""team"":{""id"":533,""name"":""Worcester Red Sox"",""teamName"":""Red Sox"",""abbreviation"":""WOR""}}}}]}]}")
    raw = Smore_Body(milb, body, day, now).events
    ev = Sp_Event(milb, raw[0], now)
    ok = Check("minor leagues", ev.id + " " + ev.away.name + ev.away.score + " " + ev.home.name + ev.home.score + " " + ev.state + " " + ev.tv.Join(","), "milb/11:815497 Bisons1 Red Sox2 post MiLB.TV") and ok
    d = Sg_Parse({ header: { competitions: raw[0].competitions }, gameInfo: { venue: raw[0].competitions[0].venue } }, ev, false)
    ok = Check("its innings", d.heads.Count() > 0 and d.b.win, true) and ok
    ok = Check("addresses", Smore_Urls(milb, day)[0], "https://statsapi.mlb.com/api/v1/schedule?sportId=11&startDate=2026-12-28&endDate=2026-12-28&hydrate=team,venue,linescore,broadcasts(all)") and ok
    ok = Check("ESPN's stay the same", Smore_Urls(Sp_League("hockey/nhl"), day)[0], Sp_Urls(Sp_League("hockey/nhl"), day)[0]) and ok

    ev = { sport: "RUGBY", state: "live", home: {}, a: now - 3600, status: "23'" }
    was = Smore_Rugby([ev], now)[0].status
    ok = Check("a rugby clock that stopped", was <> "23'", true) and ok
    ev.status = "55'"
    ok = Check("a rugby clock that runs", Smore_Rugby([ev], now)[0].status, "55'") and ok
    return ok
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function

function Replay_Tests() as boolean
    a = Sp_IsoTime("2027-01-15T08:00Z")
    game = Fix_Game("1", a)
    game.state = "post"
    now = a + 86400
    cu = Catch_Pack("shift", 3, "", 0, "")
    rows = []
    for each c in [{ k: "x:1", n: "FOX HD", g: "Sports" }, { k: "x:2", n: "Chosen", g: "Sports" }, { k: "x:3", n: "FOX Hidden", g: "Sports" }, { k: "x:4", n: "FOX Locked", g: "Locked" }, { k: "x:5", n: "Unrelated", g: "Sports" }, { k: "x:6", n: "FOX Blocked", g: "Sports" }, { k: "x:7", n: "Bears at Lions", g: "Sports" }]
        rows.Push([c.k, c.n, c.g, "", "http://h/live/u/p/" + Right(c.k, 1) + ".ts", c.k, "", cu].Join(Chr(9)))
    end for
    p = { rows: rows.Join(Chr(10)), names: {}, hidden: { "x:3": true }, hiddenGroups: {}, locks: { Locked: true }, blocked: { "x:6": true } }
    hint = [{ k: "x:2", score: 200 }]
    list = Sreplay_Candidates(game, p, hint, now, 3)
    ok = Check("archive selection is bounded, ranked and respects visibility", Keys(list), "x:2=200 x:7=95 x:1=45")
    ok = Check("drop expired archive channels", Sreplay_Candidates(game, p, hint, a + 345600, 3).Count(), 0) and ok
    hist = [{ a: a, b: a + 9000, t: "NFL: Packers at Seahawks" }, { a: a - 86400, b: a - 77400, t: "NFL: Bears at Lions" }, { a: a, b: a + 23000, t: "NFL: Bears at Lions" }]
    ok = Check("reject the wrong game, day and filler", Sreplay_Show(game, list[0], hist, now) = invalid, true) and ok
    hist.Push({ a: a - 900, b: a + 9000, t: "NFL: Bears at Lions" })
    show = Sreplay_Show(game, list[0], hist, now)
    ok = Check("use the archived broadcast time", show <> invalid and show.a = a - 900, true) and ok
    return ok
end function
