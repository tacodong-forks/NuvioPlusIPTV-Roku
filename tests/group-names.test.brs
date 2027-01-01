' uses: components/Util.brs components/I18n.brs
sub Main()
    dot = Chr(8226)
    if Str_Group(Chr(10026) + " US| NEWS NETWORK") <> dot + " US| NEWS NETWORK" then stop
    if Str_Group(Chr(9733) + "SPORTS") <> dot + "SPORTS" then stop
    if Str_Group("US| NEWS NETWORK") <> "US| NEWS NETWORK" then stop
    if Str_Group("") <> "" then stop
    if Str_Shown(Chr(10026) + " US| NEWS NETWORK", true) <> "US| NEWS NETWORK" then stop
    print "ALL PASSED"
end sub
