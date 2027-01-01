' uses: components/Util.brs components/CollectionTvData.brs
sub Main()
    old = { addonId: "a", type: "movie", catalogId: "one", future: { keep: true } }
    f = { title: "A", catalogSources: [old], newField: { key: 1 } }
    c = { title: "Old", newField: ["keep"], folders: [f] }
    if not ColTv_Patch(c, f, { field: "title", value: " New title " }) then stop
    if f.title <> "New title" or f.newField.key <> 1 or c.newField[0] <> "keep" then stop
    if ColTv_Patch(c, f, { field: "newField", value: "bad" }) then stop
    fresh = { addonId: "b", type: "movie", catalogId: "two" }
    if not ColTv_AddSource(f, fresh) then stop
    if f.sources.Count() <> 2 or not f.sources[0].future.keep or f.catalogSources.Count() <> 2 or not f.catalogSources[0].future.keep then stop
    if ColTv_AddSource(f, fresh) then stop
    print "ALL PASSED"
end sub
