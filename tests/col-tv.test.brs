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
    tmdb = { "provider": "tmdb", "tmdbSourceType": "PERSON", "tmdbId": "1", "mediaType": "MOVIE" }
    if not ColTv_AddSource(f, tmdb) or f.catalogSources.Count() <> 2 then stop
    if not ColTv_EditSource(f, { action: "move", index: 2, key: ColTv_SourceKey(tmdb), delta: -1 }) then stop
    if f.sources[1].provider <> "tmdb" or not f.sources[0].future.keep then stop
    if not ColTv_EditSource(f, { action: "remove", index: 0, key: ColTv_SourceKey(old) }) then stop
    if f.catalogSources.Count() <> 1 or f.sources.Count() <> 2 then stop
    if ColTv_EditSource(f, { action: "remove", index: 0, key: ColTv_SourceKey(old) }) then stop
    if not ColTv_EditSource(f, { action: "title", index: 0, key: ColTv_SourceKey(tmdb), value: "Credits" }) then stop
    if f.sources[0].title <> "Credits" then stop
    print "ALL PASSED"
end sub
