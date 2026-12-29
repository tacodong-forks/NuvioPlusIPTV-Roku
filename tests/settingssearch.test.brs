' uses: components/views/SettingsScreen.brs
sub Main()
    flags = [{ kind: "header", label: "Guide layout" }, { id: "line", kind: "toggle", label: "Time line", desc: "Highlight current time" }, { id: "disabled", kind: "value", label: "Time", disabled: true }]
    rows = [{ id: "guide", kind: "group", label: "TV guide", rows: flags }, { id: "exact", kind: "value", label: "Time" }, { id: "prefix", kind: "value", label: "Time display" }, { id: "status", kind: "info", label: "Time status" }]
    list = [{ id: "live", label: "Live TV", rows: rows }]
    hits = Set_Find(list, "  TIME  ")

    if hits.Count() <> 3 then stop
    if hits[0].row <> "exact" or hits[1].row <> "prefix" or hits[2].row <> "line" then stop
    hits = Set_Find(list, "guide current")

    if hits.Count() <> 1 then stop
    if hits[0].section <> "live" or hits[0].group <> "guide" or hits[0].row <> "line" then stop
    if Set_Find(list, "   ").Count() <> 0 then stop
    if Set_Find(list, "missing word").Count() <> 0 then stop
    print "Settings search: passed"
end sub
