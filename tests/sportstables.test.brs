' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/Store.brs components/Sports.brs components/SportsFollow.brs components/SportsGame.brs components/SportsMore.brs components/SportsTables.brs components/SportsNetworks.brs components/SetupSync.brs components/SportsLayout.brs components/views/SportsArt.brs
sub Main()
    m.global = { appLite: false }
    ok = true
    entry = []
    for i = 1 to 7
        entry.Push({ team: { id: i.ToStr(), displayName: "Team " + i.ToStr(), shortDisplayName: "T" + i.ToStr(), logos: [] }, stats: [{ name: "wins", displayValue: (10 - i).ToStr() }, { name: "losses", displayValue: i.ToStr() }, { name: "ties", displayValue: "0" }, { name: "winPercent", displayValue: ".500" }, { name: "gamesBehind", displayValue: "-" }, { name: "streak", displayValue: "W" + i.ToStr() }, { name: "playoffSeed", displayValue: (8 - i).ToStr() }] })
    end for
    root = { children: [{ name: "AFC", children: [{ name: "AFC East", standings: { entries: entry } }] }, { name: "NFC", children: [{ name: "NFC East", standings: { entries: [entry[0]] } }] }] }
    t = Stb_Parse("football/nfl", root)
    ok = Check("columns", t.heads.Join(" "), "W L PCT GB STRK") and ok
    ok = Check("groups", t.groups.Count().ToStr() + t.groups[0].name, "2AFC East") and ok
    ok = Check("order", t.groups[0].rows[0].id, "7") and ok
    mini = Stb_Mini(t, { home: { id: "1" }, away: { id: "2" } }, {})
    ok = Check("small table", mini.rows.Count().ToStr() + mini.rows[4].name + mini.rows[4].key + mini.rows[4].on.ToStr(), "5T1W1true") and ok
    ok = Check("no table for a fight", Stb_Url("mma/ufc"), "") and ok

    s = Chr(9)
    rows = ["a", "US: NFL Network HD", "USA", "", "u", ""].Join(s) + Chr(10) + ["b", "NFL RedZone", "USA", "", "u", ""].Join(s) + Chr(10) + ["c", "NFL Network 4K", "USA", "", "u", ""].Join(s) + Chr(10) + ["d", "NBA TV Canada", "CA", "", "u", ""].Join(s) + Chr(10) + ["e", "My own", "x", "", "u", ""].Join(s)
    nets = Snet_Find({ rows: rows, hidden: {}, hiddenGroups: {}, locks: {}, names: {}, region: "US", language: "en", picks: { golf: "e" } })
    byId = {}
    for each net in nets
        byId[net.id] = net
    end for
    ok = Check("network", byId.nfl.lead.k + byId.nfl.count.ToStr(), "c1") and ok
    ok = Check("redzone apart", byId.redzone.lead.k, "b") and ok
    ok = Check("canada apart", (byId.nbatv.lead = invalid).ToStr() + byId.nbatvca.lead.k, "trued") and ok
    ok = Check("picked by hand", byId.golf.lead.k, "e") and ok

    q = Chr(34)
    mine = { teams: [{ l: "football/nfl", id: "9", n: "Packers", a: "GB", c: -16769482, logo: "x" }], pins: ["basketball/nba"], words: ["Littler"] }
    data = "{" + q + "sports_mine_p2" + q + ":{" + q + "t" + q + ":" + q + "str" + q + "," + q + "v" + q + ":" + FormatJson(FormatJson(mine)) + "}}"
    ok = Check("other profile", (SSync_ReadFollows(data, "n1") = invalid).ToStr(), "true") and ok
    there = SSync_ReadFollows(data, "n2")
    ok = Check("follow color", there.teams[0].color, "001e36") and ok
    here = Sf_Clean({ teams: [{ lg: "football/nfl", id: "3", name: "Bears" }], leagues: ["hockey/nhl"] })
    joined = Sf_Merge(here, there, invalid)
    ok = Check("joined", joined.teams.Count().ToStr() + joined.leagues.Count().ToStr() + joined.names.Count().ToStr(), "221") and ok
    gone = Sf_Merge(joined, { teams: [], leagues: [], names: [] }, Sf_Keys(there).Keys())
    ok = Check("removed there", gone.teams.Count().ToStr() + gone.leagues.Count().ToStr() + gone.names.Count().ToStr(), "110") and ok
    kept = Sf_Merge(here, there, Sf_Keys(there).Keys())
    ok = Check("removed here stays removed", kept.teams.Count().ToStr(), "1") and ok
    ok = Check("color", Sa_Paint(Sa_Vivid("013369")), Sa_Paint(Sa_Vivid("013369"))) and ok
    pair = Sa_Pair("ff0000", "ff0000")
    ok = Check("same color set apart", (pair[0] <> pair[1]).ToStr() + pair[0].Len().ToStr(), "true10") and ok
    if ok then print "ALL PASSED"
end sub

function Check(name as string, got as string, want as string) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
