' uses: components/ProfileParityData.brs
sub Main()
    if Prof_AmbientToggle(["one", "two", "three"], "four").Count() <> 3 then print "FAILED: limit": return
    if Prof_AmbientToggle(["one", "two", "three"], "two").Join(",") <> "one,three" then print "FAILED: deselection": return
    if Prof_AmbientToggle(["one"], "auto").Count() <> 0 then print "FAILED: hero default": return
    if Prof_AmbientToggle(["one"], "two").Join(",") <> "one,two" then print "FAILED: selection": return
    print "ALL PASSED"
end sub
