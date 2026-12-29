' uses: components/Util.brs components/BrowseLibraryData.brs
sub Main()
    items = [{ kind: "movie", name: "zebra", browseWatched: true }, { kind: "series", name: "Beta" }, { kind: "movie", name: "apple" }]
    az = BrowseLib_Filter(items, "", "", "az")
    za = BrowseLib_Filter(items, "", "", "za")
    old = BrowseLib_Filter(items, "", "", "old")
    filtered = BrowseLib_Filter(items, "movie", "no", "")
    if az[0].name <> "apple" or za[0].name <> "zebra" or old[0].name <> "apple" or items[0].name <> "zebra" or filtered.Count() <> 1 or filtered[0].name <> "apple" then stop
    print "Browse Library: 5 checks passed"
end sub
