' uses: components/Util.brs components/Addon.brs components/tasks/SearchTask.brs
sub Main()
    man = [
        { name: "A", base: "https://a.test", search: [{ kind: "tv", id: "x" }, { kind: "series", id: "s" }, { kind: "movie", id: "m" }] }
        { name: "B", base: "https://b.test", search: [{ kind: "anime", id: "n" }, { kind: "movie", id: "m2" }] }
    ]
    jobs = Search_Jobs(man, "harry potter")
    order = ""
    for each job in jobs
        order = order + job.addon + job.kind + " "
    end for
    ok = order = "Amovie Bmovie Aseries Banime Atv "
    ok = ok and Search_Jobs([], "x").Count() = 0

    m.total = 0
    m.top = { row: invalid }
    m.nextRow = 0
    m.ready = { "1": { row: { items: [1, 2] } } }
    Search_Flush(3, false)
    ok = ok and m.total = 0 ' The first one is still on its way
    Search_Flush(3, true)
    ok = ok and m.total = 2 and m.nextRow = 0
    m.ready["0"] = { row: { items: [1] } }
    Search_Flush(3, false)
    ok = ok and m.total = 3 and m.nextRow = 2 ' The second one is not shown twice
    m.ready["2"] = { row: invalid }
    Search_Flush(3, false)
    ok = ok and m.total = 3 and m.nextRow = 3
    if ok then print "ALL PASSED" else print "FAILED "; order; m.total; m.nextRow
end sub
