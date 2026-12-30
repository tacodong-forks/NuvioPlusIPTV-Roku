' uses: components/Util.brs components/BrowseLibraryData.brs
sub Main()
    items = [{ kind: "movie", name: "zebra", browseWatched: true }, { kind: "series", name: "Beta" }, { kind: "movie", name: "apple" }]
    az = BrowseLib_Filter(items, "", "", "az")
    za = BrowseLib_Filter(items, "", "", "za")
    old = BrowseLib_Filter(items, "", "", "old")
    filtered = BrowseLib_Filter(items, "movie", "no", "")
    if az[0].name <> "apple" or za[0].name <> "zebra" or old[0].name <> "apple" or items[0].name <> "zebra" or filtered.Count() <> 1 or filtered[0].name <> "apple" then stop
    many = []
    for i = 1 to 55
        many.Push({ name: (100 - i).ToStr(), kind: "movie", browseWatched: i > 40 })
    end for
    if BrowseLib_Filter(many, "movie", "yes", "az")[0].name <> "45" then stop
    if BrowseLib_Filter(many, "", "", "old").Count() <> 55 then stop
    if BrowseLib_Target(0, 55) <> 24 or BrowseLib_Target(2, 55) <> 24 then stop
    if BrowseLib_Target(3, 55) <> 48 or BrowseLib_Target(7, 55) <> 55 then stop
    print "ALL PASSED"
end sub
