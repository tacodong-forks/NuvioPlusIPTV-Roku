' uses: components/Config.brs components/Util.brs components/Store.brs
sub Main()
    m.stIsTask = false
    ok = true
    St_WriteFile("copytest", { a: 1 })
    ok = ok and ReadAsciiFile("cachefs:/copytest.json") <> "" and ReadAsciiFile("tmp:/copytest.json") <> ""
    DeleteFile("cachefs:/copytest.json") ' As the Roku does
    got = St_ReadFile("copytest")
    ok = ok and got <> invalid
    if got <> invalid then ok = ok and got.a = 1
    ok = ok and ReadAsciiFile("cachefs:/copytest.json") <> ""
    St_WriteFile("copytest", { a: 2 })
    DeleteFile("cachefs:/copytest.json")
    ok = ok and St_ReadFile("copytest").a = 2
    ' Too large for two copies: the old one must not come back.
    St_WriteFile("copytest", { a: String(400001, "x") })
    DeleteFile("cachefs:/copytest.json")
    ok = ok and St_ReadFile("copytest") = invalid
    if ok then print "ALL PASSED" else print "FAILED"
end sub
