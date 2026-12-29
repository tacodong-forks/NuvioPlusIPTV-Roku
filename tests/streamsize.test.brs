' uses: components/StreamSize.brs
sub Main()
    nl = Chr(10)
    ok = Stream_Lines("", 50, 7) = 0
    ok = Stream_Lines("one", 50, 7) = 1 and ok
    ok = Stream_Lines("one" + nl + "two", 50, 7) = 2 and ok
    ok = Stream_Lines(String(120, "a"), 50, 7) = 3 and ok
    ok = Stream_Lines(String(900, "a"), 50, 7) = 7 and ok
    ok = Stream_Tidy(" one " + nl + nl + "two" + nl) = "one" + nl + "two" and ok
    ok = Stream_Height(1, 0, false) = 148 and ok
    ok = Stream_Height(2, 4, true) > Stream_Height(2, 4, false) and ok
    if ok then print "ALL PASSED" else print "FAILED"
end sub
