' uses: components/Util.brs components/I18n.brs components/Sports.brs components/SportsGame.brs
' The fixtures are ESPN's own feeds, cut down to a few plays, players and teams.
sub Main()
    ok = true
    d = Game("nfl-final", "football/nfl", false)
    ok = Check("away side first", d.a.score + "-" + d.b.score, "26-9") and ok
    ok = Check("quarters", d.heads.Join(" ") + " | " + d.a.line.Join(" "), "1 2 3 4 T | 7 13 3 3 26") and ok
    p = Rows(d, "plays")
    ok = Check("scoring plays", p.Count(), 9) and ok
    ok = Check("a play", p[1].t + " " + p[1].who + " " + p[1].score, "1st 3:38 ATL 7-3") and ok
    r = Rows(d, "leaders")
    ok = Check("each side's best", r[0].label + ": " + r[0].an + ", " + r[0].bn, "Passing Yards: Baker Mayfield, Daniel Jones") and ok
    r = Rows(d, "stats")
    ok = Check("a team stat", r[0].label + " " + r[0].a + " " + r[0].b, "Total Yards 360 199") and ok
    ok = Check("time as a number", Sg_Num("39:10"), 2350) and ok
    r = Rows(d, "table")
    ok = Check("table", r[1].team + " " + r[1].v.Join(" ") + " " + r[1].mine.ToStr(), "Tampa Bay 6 9 .400 true") and ok

    d = Game("nba-final", "basketball/nba", false)
    p = Rows(d, "plays")
    ok = Check("only the last plays of basketball", p.Count(), 8) and ok
    ok = Check("numbers with their unit", Rows(d, "leaders")[0].al, "29 PTS") and ok
    d = Game("nba-final", "basketball/nba", false, "in")
    ok = Check("newest first while it's on", Rows(d, "plays")[0].text, "End of Game") and ok
    ok = Check("live", d.state, "live") and ok

    d = Game("nhl-final", "hockey/nhl", false)
    ok = Check("goals", Rows(d, "plays").Count(), 4) and ok
    ok = Check("winning goalie", Rows(d, "list")[0].text, "Spencer Knight") and ok

    d = Game("mlb-final", "baseball/mlb", false)
    ok = Check("innings, hits and errors", d.heads.Join(" ") + " | " + d.b.line.Join(" "), "1 2 3 4 5 6 7 8 9 R H E | 0 1 0 0 0 0 0 0 1 2 6 0") and ok
    p = Rows(d, "plays")
    ok = Check("each run once", p.Count(), 3) and ok
    ok = Check("half inning", p[2].t, "Bot 9") and ok
    ok = Check("best bat", Rows(d, "leaders")[0].bn, "Junior Caminero") and ok

    d = Game("soccer-final", "soccer/eng.1", false)
    ok = Check("home side first", d.a.score + "-" + d.b.score, "1-3") and ok
    p = Rows(d, "plays")
    ok = Check("a goal", p[0].t + " " + p[0].who + " " + p[0].mark + " " + p[0].score, "7' CHE goal 0-1") and ok
    ok = Check("a substitution", p[3].text, "Entra Brandon Thomas-Asante, sale Sidiki Cherif") and ok
    ok = Check("line-ups", Rows(d, "pairs").Count(), 12) and ok
    r = Rows(d, "table")
    ok = Check("a long table is cut", r[4].n + " " + r[4].team, "8 Chelsea") and ok

    d = Game("rugby-final", "rugby/267979", false)
    ok = Check("no halves that don't add up", d.heads.Count(), 0) and ok
    p = Rows(d, "plays")
    ok = Check("a try", p[3].text + " " + p[3].score, "Try  ·  Lucio Cinti 3-5") and ok
    ok = Check("rugby table", Rows(d, "table").Count() > 3, true) and ok

    d = Game("soccer-before", "soccer/eng.1", false)
    ok = Check("no score before it starts", d.a.score + d.status, "") and ok
    ok = Check("form", Rows(d, "form")[0].r.Join(""), "LDLLW") and ok
    ok = Check("earlier meetings", Rows(d, "list")[1].extra, "2-0") and ok

    ' Hidden scores: nothing that gives the result away
    for each name in [["nfl-final", "football/nfl"], ["mlb-final", "baseball/mlb"], ["soccer-final", "soccer/eng.1"], ["rugby-final", "rugby/267979"]]
        d = Game(name[0], name[1], true)
        kinds = ""
        for each s in d.sections
            if s.kind <> "list" and s.kind <> "pairs" then kinds = kinds + s.kind
        end for
        ok = Check("hidden " + name[0], d.a.score + d.b.score + d.a.record + d.status + kinds + d.heads.Join(""), "") and ok
        ok = Check("hidden still says where", d.sections.Count() > 0, true) and ok
    end for

    ' Without a header, without two teams, without anything
    lg = Sp_League("football/nfl")
    g = { id: "football/nfl:1", lg: lg.id, sport: lg.sport, state: "live", status: "", tv: [] }
    ok = Check("an empty feed", Sg_Parse({}, g, false) = invalid, true) and ok
    bare = { header: { competitions: [{ competitors: [{ homeAway: "home", team: { id: "1" } }, { homeAway: "away", team: { id: "2" } }] }] }, plays: "?", leaders: [invalid], standings: { groups: [{}] }, boxscore: [] }
    ok = Check("a feed with nothing to show", Sg_Parse(bare, g, false).sections.Count(), 0) and ok

    raw = ParseJson(ReadAsciiFile("pkg:/tests/fixtures/ufc-event.json"))
    g = { id: "mma/ufc:1", lg: "mma/ufc", sport: "FIGHTING", state: "post", status: "Final", tv: [] }
    r = Rows(Sg_Event(raw, g, false), "list")
    ok = Check("the main event first", r[0].label, "Lightweight") and ok
    ok = Check("who won", Instr(1, r[0].text, " def. ") > 0, true) and ok
    ok = Check("who won, hidden", Instr(1, Rows(Sg_Event(raw, g, true), "list")[0].text, " def. "), 0) and ok
    if ok then print "ALL PASSED"
end sub

function Game(name as string, league as string, hide as boolean, state = "" as string) as object
    lg = Sp_League(league)
    root = ParseJson(ReadAsciiFile("pkg:/tests/fixtures/" + name + ".json"))
    if state <> "" then root.header.competitions[0].status.type.state = state
    return Sg_Parse(root, { id: league + ":1", lg: league, sport: lg.sport, state: "pre", status: "", tv: [] }, hide)
end function

function Rows(d as object, kind as string) as object
    for each s in d.sections
        if s.kind = kind then return s.rows
    end for
    return []
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
