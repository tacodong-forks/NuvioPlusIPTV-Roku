' uses: components/LiveMembership.brs
sub Main()
    added = LiveMembership_Append(["one", "two"], ["two", "other:two", "three"])
    if added.Join(",") <> "one,two,other:two,three" then stop
    result = LiveMembership_Checked(["one", "two", "last"], { two: false, new: true })
    if result.Join(",") <> "one,last,new" then stop
    print "ALL PASSED"
end sub
