' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/Catch.brs components/CatchData.brs components/Sports.brs components/SportsMatch.brs
sub Main()
    ok = true
    now = Sp_IsoTime("2026-12-31T20:00Z")
    st = { type: { name: "STATUS_IN_PROGRESS", state: "in", shortDetail: "" } }
    raw = { id: "1", date: "2026-12-31T19:30Z", name: "Baltimore Ravens at Cincinnati Bengals", competitions: [{ status: st, broadcasts: [{ market: "national", names: ["ESPN+"] }], competitors: [
        { homeAway: "home", score: "0", team: { shortDisplayName: "Bengals", displayName: "Cincinnati Bengals", abbreviation: "CIN", location: "Cincinnati" } }
        { homeAway: "away", score: "0", team: { shortDisplayName: "Ravens", displayName: "Baltimore Ravens", abbreviation: "BAL", location: "Baltimore" } }
    ] }] }
    ev = Sp_Event(Sp_League("football/nfl"), raw, now)
    rows = []
    for each name in ["BENGALS CINCINNATI OH", "BALTIMORE RAVENS", "BROWNS CLEVELAND OH", "NFL: Cincinnati Bengals at Cleveland Browns", "NO EVENT STREAMING - US: ESPN+ PPV 11", "ESPN+ 1"]
        rows.Push(["k" + rows.Count().ToStr(), name, "G", "", "u", "id" + rows.Count().ToStr()].Join(Chr(9)))
    end for
    p = { events: [ev], rows: rows.Join(Chr(10)), guideDir: "tmp:/noguide/", shift: 0, now: now, hidden: {}, hiddenGroups: {}, locks: {}, names: {}, region: "US", language: "en" }
    got = []
    found = Sp_MatchAll(p)[ev.id]
    if found <> invalid
        for each c in found
            got.Push(c.n)
        end for
    end if
    got.Sort()
    if got.Join(",") <> "BALTIMORE RAVENS,BENGALS CINCINNATI OH,ESPN+ 1" then print "FAILED channels without a guide: "; got.Join(",") : ok = false
    if not Sp_Idle("- NO EVENT STREAMING - | US: ESPN+ PPV 11") or Sp_Idle("ESPN+ 1") or Sp_Idle("No Limit Sports") then print "FAILED idle" : ok = false
    if ok then print "ALL PASSED"
end sub
