' uses: components/Util.brs components/KeyIndex.brs
sub Main()
    ok = Check("nothing loaded", Key_At("a"), -1)
    m.keyIndex = []
    ok = Check("empty list", Key_Has("a"), false) and ok

    keys = []
    for i = 0 to 2999
        keys.Push("list1:" + i.ToStr())
    end for
    m.keyIndex = Key_Build(keys)
    ok = Check("first", Key_At("list1:0"), 0) and ok
    ok = Check("last", Key_At("list1:2999"), 2999) and ok
    wrong = 0
    for i = 0 to 2999
        if Key_At(keys[i]) <> i then wrong = wrong + 1
    end for
    ok = Check("all found", wrong, 0) and ok
    most = 0
    for each slot in m.keyIndex
        n = slot.Split(Chr(10)).Count() - 2
        if n > most then most = n
    end for
    ok = Check("spread out", most < 60, true) and ok
    ok = Check("unknown", Key_At("list1:3000"), -1) and ok
    ok = Check("no key", Key_At(invalid), -1) and ok

    Key_Set("extra", 3000)
    ok = Check("added", Key_At("extra"), 3000) and ok
    Key_Drop("extra")
    ok = Check("removed", Key_Has("extra"), false) and ok
    ok = Check("others stay", Key_At("list1:2999"), 2999) and ok
    ok = Check("capitals don't matter", Key_At("LIST1:7"), 7) and ok
    ok = Check("part of a name", Key_At("ist1:7"), -1) and ok
    Key_Set("list1:7", 9)
    ok = Check("moved", Key_At("list1:7"), 9) and ok
    m.keyIndex = Key_Build(["a", "b", "a"])
    ok = Check("repeated name", Key_At("a"), 2) and ok
    m.keyIndex = Key_Build([])
    Key_Set("a", 0)
    Key_Set("b", 1)
    ok = Check("added to an empty list", Key_At("a") + Key_At("b"), 1) and ok
    if ok then print "ALL PASSED"
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
