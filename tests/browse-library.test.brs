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
    films = [{ name: "No date", kind: "movie" }, { name: "A", kind: "movie", released: "2020-02-02", genres: ["Drama"] }, { name: "B", kind: "movie", year: 2019, genres: "Drama, Comedy" }, { name: "C", kind: "series", released: "2019–2021", genres: ["Comedy"] }]
    if BrowseLib_Filter(films, "", "", "released_asc")[3].name <> "No date" then stop
    if BrowseLib_Filter(films, "", "", "released_desc")[0].name <> "A" then stop
    both = BrowseLib_Filter(films, "movie", "", "", "drama", "2019")
    if both.Count() <> 1 or both[0].name <> "B" then stop
    dims = BrowseLib_Dimensions(films, { kind: "movie", genre: "comedy", year: "2020" })
    if dims.genres.Count() <> 1 or not dims.genres.DoesExist("drama") then stop
    if dims.years.Count() <> 1 or not dims.years.DoesExist("2019") then stop
    print "ALL PASSED"
end sub
