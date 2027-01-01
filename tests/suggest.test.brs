' uses: components/Util.brs components/SearchSuggestions.brs
sub Main()
    ranked = SearchSuggest_Rank(" Star ", ["Stardust", "A Star Is Born", "Astaroth", "Star", "stardust", "Star Trek"])
    if ranked.Count() <> 4 then stop
    if ranked[0] <> "Stardust" or ranked[1] <> "Star Trek" or ranked[2] <> "A Star Is Born" or ranked[3] <> "Astaroth" then stop
    if SearchSuggest_Rank("s", ranked).Count() <> 0 then stop
    print "ALL PASSED"
end sub
