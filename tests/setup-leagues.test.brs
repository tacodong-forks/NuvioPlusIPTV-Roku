' uses: components/Util.brs components/SetupSync.brs components/SetupSyncLeagues.brs
sub Main()
    m.failed = false
    q = Chr(34)
    catalog = [{ id: "default", regions: ["US"] }, { id: "extra", regions: ["GB"] }, { id: "away", regions: ["UK"] }]
    flags = "[" + q + "default" + q + "," + q + "+extra" + q + "," + q + "+Future\u002fLeague" + q + "]"
    other = q + "OTHERKey" + q + ":12345678901234567"
    side = q + "side_menu_order_p2" + q + ":" + SSync_Object([{ k: "t", v: SSync_Raw("str") }, { k: "v", v: SSync_Raw("home,sports,FUTURE") }])
    envelope = { body: "{" + q + "hiddenLeagues" + q + ":" + flags + "," + other + "}", side: side }
    data = League_TestData(envelope)
    first = SSL_Merge(data, invalid, invalid, catalog, "US")
    League_Check(first.data = data and FormatJson(first.leagues) = "[" + q + "extra" + q + "]", "first pull")
    first = SSL_Merge(data, ["default", "Local/Future"], invalid, catalog, "US")
    League_Check(first.data = data and FormatJson(first.leagues) = FormatJson(["Local/Future", "extra"]), "existing remote wins first contact and local unknown survives")
    changed = SSL_Merge(data, ["default", "Local/Future"], ["extra", "Local/Future"], catalog, "US")
    League_Check(changed.data <> data and FormatJson(changed.leagues) = FormatJson(["default", "Local/Future"]), "push local changes")
    sports = SSync_Find(SSync_Members(changed.data), "sports")
    typed = SSync_Members(sports.v)
    body = SSync_Unwrap(SSync_Find(typed, "v").v)
    League_Check(Instr(1, body, other) > 0 and Instr(1, body, q + "+Future\u002fLeague" + q) > 0 and Instr(1, changed.data, side) > 0 and SSync_Find(typed, "opaque").v = "true", "preserve unknown keys, flag text, large number and wrapper metadata")
    stale = SSL_Merge(data, invalid, ["default"], catalog, "US")
    League_Check(stale.data = data and FormatJson(stale.leagues) = FormatJson(["extra"]), "missing local never clears remote")
    seeded = SSL_Merge("{}", ["extra"], invalid, catalog, "US")
    back = SSL_Merge(seeded.data, invalid, invalid, catalog, "US")
    League_Check(seeded.data <> "{}" and FormatJson(back.leagues) = FormatJson(["extra"]), "seed missing remote from explicit choices")
    empty = SSL_Merge("{}", invalid, invalid, catalog, "US")
    League_Check(empty.data = "{}" and empty.leagues = invalid, "missing both sides does not fabricate a choice")
    explicit = SSL_Merge("{}", [], invalid, catalog, "US")
    League_Check(explicit.leagues <> invalid and explicit.leagues.Count() = 0, "explicit empty is not missing")
    envelope.body = "{" + q + "region" + q + ":" + q + "UK" + q + "," + q + "hiddenLeagues" + q + ":[] }"
    region = SSL_Merge(League_TestData(envelope), invalid, invalid, catalog, "US")
    League_Check(FormatJson(region.leagues) = FormatJson(["away"]), "honor Android's saved region")
    for each bad in ["{" + q + "hiddenLeagues" + q + ":[null]}", "{" + q + "hiddenLeagues" + q + ":false}", "{" + q + "hiddenLeagues" + q + ":[]," + q + "hidden\u004ceagues" + q + ":[]}", "invalid"]
        envelope.body = bad
        broken = League_TestData(envelope)
        res = SSL_Merge(broken, ["extra"], ["default"], catalog, "US")
        League_Check(res.data = broken and res.leagues = invalid, "unreadable remote unchanged: " + bad)
    end for
    if not m.failed then print "ALL PASSED"
end sub

function League_TestData(envelope as object) as string
    q = Chr(34)
    typed = SSync_Object([{ k: "t", v: SSync_Raw("str") }, { k: "v", v: SSync_Wrap(envelope.body) }, { k: "opaque", v: "true" }])
    return "{" + q + "sports" + q + ":" + typed + "," + envelope.side + "}"
end function

sub League_Check(ok as boolean, label0 as string)
    if ok then return
    print "FAILED: "; label0
    m.failed = true
end sub
