' uses: components/Util.brs components/I18n.brs components/Sports.brs components/SportsFollow.brs components/SportsAlert.brs
sub Main()
    ok = true
    now = Sp_IsoTime("2026-12-28T17:30Z")
    day = Sp_IsoTime("2026-12-28T05:00Z")
    f = Sf_Clean({})
    ok = Check("off until turned on", f.start or f.score or f.only, false) and ok
    ok = Check("nothing followed", Sf_Empty(f), true) and ok

    ' Teams, in every competition of their sport
    Sf_ToggleTeam(f, { lg: "soccer/eng.1", id: "359", name: "Arsenal" })
    cup = Sp_Event(Sp_League("soccer/uefa.champions"), Raw("9", "2026-12-28T20:00Z", "pre", "359", "Arsenal", "86", "Real Madrid", "0", "0"), now)
    Sf_Mark(cup, invalid, f)
    ok = Check("a cup game", cup.mine and cup.tell, true) and ok
    ok = Check("whose scores", cup.hits.Join(","), "home") and ok
    nhl = Sp_Event(Sp_League("hockey/nhl"), Raw("8", "2026-12-28T20:00Z", "pre", "359", "Bruins", "2", "Rangers", "0", "0"), now)
    Sf_Mark(nhl, invalid, f)
    ok = Check("the same number in another sport", nhl.mine, false) and ok
    ok = Check("leagues to load", Sf_With(["hockey/nhl"], f, [cup], day).Join(" "), "hockey/nhl soccer/eng.1 soccer/uefa.champions") and ok
    ok = Check("nothing followed, nothing added", Sf_With(["hockey/nhl"], invalid, invalid, day).Join(" "), "hockey/nhl") and ok
    ok = Check("an unpicked league only shows followed games", Sf_Keep(nhl, {}, { leagues: [], follow: f }), false) and ok
    ok = Check("a picked league shows all", Sf_Keep(nhl, {}, { leagues: ["hockey/nhl"], follow: f }), true) and ok

    ' Whole leagues and names
    Sf_ToggleLeague(f, "hockey/nhl")
    Sf_Mark(nhl, invalid, f)
    ok = Check("a whole league has no reminders", nhl.mine and not nhl.tell, true) and ok
    Sf_ToggleName(f, { n: "Alex Pereira", lg: "mma/ufc", t: "" })
    Sf_ToggleName(f, { n: "LeBron James", lg: "basketball/nba", t: "Philadelphia 76ers" })
    st = { type: { name: "STATUS_SCHEDULED", state: "pre" } }
    card = { id: "7", date: "2026-12-29T02:00Z", name: "UFC 330", status: st, competitions: [{ status: st, competitors: [{ athlete: { displayName: "Ann Lee" } }, { athlete: { displayName: "Bo Diaz" } }] }, { status: st, competitors: [{ athlete: { displayName: "Alex Pereira" } }, { athlete: { displayName: "Jon Doe" } }] }] }
    ufc = Sp_Event(Sp_League("mma/ufc"), card, now)
    Sf_Mark(ufc, card, f)
    ok = Check("the fight of a followed fighter", ufc.note, "Alex Pereira - Jon Doe") and ok
    Sf_ToggleName(f, { n: "Alex Pereira", lg: "mma/ufc", t: "" })
    Sf_Mark(ufc, card, f)
    ok = Check("not followed any more", ufc.mine, false) and ok
    nba = Sp_Event(Sp_League("basketball/nba"), Raw("6", "2026-12-28T20:00Z", "pre", "20", "Philadelphia 76ers", "2", "Boston Celtics", "0", "0"), now)
    Sf_Mark(nba, invalid, f)
    ok = Check("a player's team", nba.hits.Join(","), "home") and ok

    ' The order of the list
    nhl.state = "live"
    nhl.mine = false
    done = { id: "x", mine: true, hits: [], state: "post", a: now - 9000, lg: "hockey/nhl" }
    later = Sp_Event(Sp_League("soccer/eng.1"), Raw("5", "2026-12-30T20:00Z", "pre", "1", "Fulham", "2", "Leeds", "0", "0"), now)
    later.hits = ["home"]
    again = Sp_Event(Sp_League("soccer/eng.1"), Raw("4", "2026-12-31T20:00Z", "pre", "359", "Arsenal", "2", "Leeds", "0", "0"), now)
    again.hits = ["home"]
    ids = []
    for each ev in Sf_Order([nhl, done, cup], [again, later], now, day + 86400)
        ids.Push(ev.id)
    end for
    ok = Check("followed first, next game only without one today", ids.Join(" "), "soccer/uefa.champions:9 soccer/eng.1:5 x hockey/nhl:8") and ok

    ' ESPN's feeds
    teams = Sf_ParseTeams("hockey/nhl", { sports: [{ leagues: [{ teams: [{ team: { id: "2", displayName: "Zed City", color: "AABBCC", logos: [{ href: "u" }] } }, { team: { id: 1, displayName: "Alpha Town" } }] }] }] })
    ok = Check("teams by name", teams.Count() = 2 and teams[0].id = "1" and teams[1].color = "aabbcc" and teams[1].logo = "u", true) and ok
    raw1 = Raw("3", "2026-12-30T19:30Z", "pre", "359", "Arsenal", "2", "Leeds", "0", "0")
    raw1.league = { slug: "eng.fa" }
    raw1.competitions[0].broadcasts = [{ market: { type: "National" }, media: { shortName: "BBC" } }]
    ev = Sf_ParseNext({ lg: "soccer/eng.1", id: "359" }, { team: { nextEvent: [raw1] } }, now)
    ok = Check("next game's competition", ev.lg + " " + ev.tv.Join(","), "soccer/eng.fa BBC") and ok
    ok = Check("no next game", Sf_ParseNext({ lg: "soccer/eng.1", id: "1" }, { team: { nextEvent: [] } }, now) = invalid, true) and ok
    people = Sf_ParsePeople({ results: [{ contents: [{ displayName: "Lando Norris", sport: "racing", defaultLeagueSlug: "f1" }, { displayName: "A", sport: "mma" }, { displayName: "B", sport: "soccer", defaultLeagueSlug: "mys.1" }, { displayName: "C", sport: "hockey", defaultLeagueSlug: "nhl", subtitle: "Boston Bruins" }] }] })
    names = []
    for each n in people
        names.Push(n.n + "=" + n.lg + n.t)
    end for
    ok = Check("people", names.Join(" "), "Lando Norris=racing/f1 A=mma/ufc C=hockey/nhlBoston Bruins") and ok

    ' Reminders
    ok = Check("too early", Sa_Due([cup], {}, cup.a - 100).Count(), 0) and ok
    ok = Check("about to start", Sa_Due([cup], {}, cup.a - 80).Count(), 1) and ok
    cup.tbd = true
    ok = Check("no time yet", Sa_Due([cup], {}, cup.a).Count(), 0) and ok
    cup.tbd = false
    seen = {}
    seen[cup.id] = true
    ok = Check("only once", Sa_Due([cup], seen, cup.a).Count(), 0) and ok

    ' Score alerts
    ok = Check("nothing on", Sa_Watch([cup], cup.a - 1).Count(), 0) and ok
    ok = Check("should be on", Sa_Watch([cup], cup.a + 60).Count(), 1) and ok
    ok = Check("late start", Sa_Every([cup]), 180) and ok
    ok = Check("one game", Sa_Urls([cup])[0].url, "https://site.api.espn.com/apis/site/v2/sports/soccer/uefa.champions/scoreboard/9") and ok
    ok = Check("one request a league", Sa_Urls([later, again, cup]).Count(), 3) and ok
    two = Sa_Urls([cup, cup])
    ok = Check("two games in a league", two.Count() = 1 and Instr(1, two[0].url, "scoreboard?dates=20261228&") > 0, true) and ok
    a = Score("0", "0", "live", 1)
    b = Score("1", "0", "live", 1)
    ok = Check("a goal", Sa_Change(a, b, ["home"]), "home") and ok
    ok = Check("the other team's goal", Sa_Change(a, b, ["away"]), "") and ok
    ok = Check("a goal taken back", Sa_Change(b, a, ["home"]), "") and ok
    ok = Check("no change", Sa_Change(b, b, ["home"]), "") and ok
    ok = Check("ten is more than nine", Sa_Change(Score("9", "0", "live", 1), Score("10", "0", "live", 1), ["home"]), "home") and ok
    ok = Check("final", Sa_Change(b, Score("1", "0", "post", 2), ["away"]), "final") and ok
    ok = Check("final only once", Sa_Change(Score("1", "0", "post", 2), Score("1", "0", "post", 2), ["away"]), "") and ok
    ok = Check("home first in soccer", Sa_Line(b), "Arsenal 1 - 0 Madrid") and ok
    a.sport = "BASKETBALL"
    b.sport = "BASKETBALL"
    ok = Check("no alert for each basket", Sa_Change(a, b, ["home"]), "") and ok
    b.period = 2
    ok = Check("each quarter", Sa_Change(a, b, ["home"]), "period") and ok
    if ok then print "ALL PASSED"
end sub

function Score(h as string, a as string, state as string, period as integer) as object
    return { sport: "FOOTBALL", state: state, period: period, home: { name: "Arsenal", score: h }, away: { name: "Madrid", score: a } }
end function

function Raw(id as string, at as string, state as string, h as string, hn as string, a as string, an as string, hs as string, sa as string) as object
    st = { type: { name: "STATUS", state: state, shortDetail: "" } }
    return { id: id, date: at, name: an + " at " + hn, competitions: [{ status: st, competitors: [{ homeAway: "home", score: hs, team: { id: h, shortDisplayName: hn, displayName: hn } }, { homeAway: "away", score: sa, team: { id: a, shortDisplayName: an, displayName: an } }] }] }
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
