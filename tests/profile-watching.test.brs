' uses: components/Util.brs components/ProfileWatchingUi.brs
sub Main()
    items = [{ now: "A program" }, { now: "" }]
    if Prof_HomeListings(items, false).Count() = 2 and Prof_HomeListings(items, true).Count() = 1 and Prof_HomeListings(invalid, true).Count() = 0
        print "ALL PASSED"
    else
        print "FAILED: Home listings filter"
    end if
end sub
