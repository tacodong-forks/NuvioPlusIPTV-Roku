' uses: components/Util.brs components/HomeTitleVisibility.brs
sub Main()
    if Home_TitleKey("TV", "tt123") <> "series:tt123" then stop
    if Home_TitleKey("movie", "tmdb:4") <> "movie:tmdb:4" then stop
    if Home_TitleKey("folder", "name") <> "" or Home_TitleKey("series", "") <> "" then stop
    print "ALL PASSED"
end sub
