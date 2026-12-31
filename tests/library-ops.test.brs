' uses: components/Util.brs components/Account.brs
sub Main()
    first = { op: "add", id: "tt1", kind: "movie", name: "One", poster: "" }
    second = { op: "remove", id: "tt2", kind: "movie", name: "Two", poster: "" }
    changed = { op: "remove", id: "tt1", kind: "movie", name: "One", poster: "" }
    ok = Nuvio_OpsLeft([first], [ParseJson(FormatJson(first))]).Count() = 0
    left = Nuvio_OpsLeft([first], [first, second])
    ok = ok and left.Count() = 1 and left[0].id = "tt2"
    left = Nuvio_OpsLeft([first], [changed])
    ok = ok and left.Count() = 1 and left[0].op = "remove"
    ok = ok and Nuvio_OpsLeft([first], invalid).Count() = 0
    if ok then print "ALL PASSED" else print "FAILED"
end sub
