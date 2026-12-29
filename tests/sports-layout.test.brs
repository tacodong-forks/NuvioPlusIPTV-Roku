' uses: components/SportsLayout.brs components/SportsFollow.brs
sub Main()
    events = [{ id: "late", sport: "a", state: "pre", a: 30100 }, { id: "final", sport: "a", state: "post", a: 25000 }, { id: "old", sport: "a", state: "pre", a: 1 }, { id: "live", sport: "a", state: "live", a: 29000 }, { id: "soon", sport: "a", state: "pre", a: 30010 }, { id: "other", sport: "b", state: "post", a: 20000 }]
    sections = Sl_Sections(events, "a", 30000)
    ok = Sl_Expect("live", sections[0][0].id, "live")
    ok = Sl_Expect("sorted upcoming", sections[1][0].id, "soon") and ok
    ok = Sl_Expect("stale upcoming omitted", sections[1].Count(), 2) and ok
    ok = Sl_Expect("sport filter", sections[2].Count(), 1) and ok
    ok = Sl_Expect("live anchor", Sl_Anchor(events), 3) and ok
    ok = Sl_Expect("right edge", Sl_Index(100, 100), 99) and ok
    ok = Sl_Expect("left edge", Sl_Index(-1, 100), 0) and ok
    ok = Sl_Expect("small shelf", Sl_First(7, 1, 2, 5), 0) and ok
    ok = Sl_Expect("scroll right", Sl_First(0, 5, 100, 5), 1) and ok
    ok = Sl_Expect("scroll left", Sl_First(20, 19, 100, 5), 19) and ok
    cup = { lg: "soccer/cup", away: { id: "123" }, home: { id: "456" }, a: 200 }
    ok = Sl_Expect("cross-league followed team", Sl_Followed([cup], "soccer/home", "123").Count(), 1) and ok
    ok = Sl_Expect("unrelated team", Sl_Followed([cup], "soccer/home", "789").Count(), 0) and ok
    ok = Sl_Expect("score breakdown", Sl_SectionTab("plays", ""), "overview") and ok
    ok = Sl_Expect("standing", Sl_SectionTab("table", ""), "table") and ok
    ok = Sl_Expect("head-to-head", Sl_SectionTab("list", "form"), "form") and ok
    ok = Sl_Expect("broadcast info", Sl_SectionTab("list", "info"), "info") and ok
    ok = Sl_Expect("catch-up replay", Sl_IsReplay("r:7"), true) and ok
    ok = Sl_Expect("clip tray", Sl_IsReplay("videos"), true) and ok
    ok = Sl_Expect("fix stays in Channels", Sl_IsReplay("fix"), false) and ok
    if not ok then stop
    print "Sports layout tests passed (19 assertions)"
end sub

function Sl_Expect(name as string, actual as dynamic, expected as dynamic) as boolean
    if actual = expected then return true
    print name; ": expected "; expected; ", got "; actual
    return false
end function
