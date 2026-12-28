' uses: components/Order.brs
sub Main()
    ok = true
    list = ["a", "b", "c", "d", "e"]
    ok = Check("no moves", J(Order_Apply(list, invalid)), "abcde") and ok

    runs = Order_Drop(list, invalid, "d", "a", "b")
    ok = Check("moved", J(Order_Apply(list, runs)), "adbce") and ok
    ok = Check("only the move is saved", FormatJson(runs), FormatJson([["a", "d"]])) and ok
    runs = Order_Drop(list, runs, "e", "", "a")
    ok = Check("moved to the start", J(Order_Apply(list, runs)), "eadbc") and ok
    runs = Order_Drop(list, runs, "a", "c", "")
    ok = Check("moved to the end", J(Order_Apply(list, runs)), "edbca") and ok

    ' The playlist changes
    ok = Check("new channel keeps its place", J(Order_Apply(["a", "b", "x", "c", "d", "e"], runs)), "edbxca") and ok
    ok = Check("moved one is gone", J(Order_Apply(["a", "b", "c", "e"], runs)), "ebca") and ok
    ok = Check("the one before is gone", J(Order_Apply(["a", "b", "d", "e"], [["c", "a", "e"]])), "aebd") and ok
    ok = Check("damaged save loses nothing", J(Order_Apply(list, [["b", "c"], ["c", "d"]])), "abcde") and ok

    ' Back where it was: nothing left to save
    runs = Order_Drop(list, invalid, "b", "c", "d")
    ok = Check("moved one down", J(Order_Apply(list, runs)), "acbde") and ok
    ok = Check("moved back", Order_Drop(list, runs, "b", "a", "c").Count(), 0) and ok

    ok = Check("place", J(Order_Place(list, "e", "b", "c")), "abecd") and ok
    ok = Check("place, unknown neighbour", J(Order_Place(list, "e", "zz", "")), "abcde") and ok
    if ok then print "ALL PASSED"
end sub

function J(list as object) as string
    return list.Join("")
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
