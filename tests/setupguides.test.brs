' uses: components/Util.brs components/SetupSync.brs
sub Main()
    q = Chr(34)
    sources = [{ id: "g1", name: "One", url: "http://example.test/a.xml", enabled: true, shiftMinutes: 60 }, { id: "g2", url: "http://example.test/b.xml", enabled: false }]
    picks = "{" + q + "pl|cnn.us|CNN" + q + ":" + q + "g1\u0001CNN.us" + q + "," + q + "pl||BBC" + q + ":" + q + "auto_x\u0001bbc" + q + "," + q + "pl||Off" + q + ":" + q + "__none__\u0001none" + q + "}"
    data = "{" + q + "epg_sources" + q + ":{" + q + "t" + q + ":" + q + "str" + q + "," + q + "v" + q + ":" + FormatJson(FormatJson(sources)) + "}," + q + "epg_overrides" + q + ":{" + q + "t" + q + ":" + q + "str" + q + "," + q + "v" + q + ":" + FormatJson(picks) + "}}"
    g = SSync_ReadGuides(data)
    ok = g.list.Count() = 1 and g.list[0].shift = 60
    if ok then ok = g.picks.Count() = 2 and g.picks["pl:|cnn.us|CNN"] = "g1" + Chr(1) + "CNN.us" and g.picks["pl:||BBC"] = "own" + Chr(1) + "bbc"
    if ok then ok = SSync_ReadGuides("{}").list.Count() = 0
    if ok then print "ALL PASSED" else print "FAILED "; FormatJson(g)
end sub
