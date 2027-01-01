' uses: components/Util.brs components/LiveAccess.brs components/Iptv.brs components/Catch.brs components/CatchData.brs components/KeyIndex.brs components/views/LivePlaylists.brs components/views/LiveGroups.brs
function L(t as string) as string
    return t
end function

function Iptv_Store(name as string) as object
    return {}
end function

function Iptv_Prefs() as object
    return {}
end function

function Order_Apply(list as object, runs as dynamic) as object
    return list
end function

sub Order_Stop()
end sub

function Source_ExtraCount() as integer
    return 0
end function

function Live_Recent() as object
    return []
end function

function LiveSearch_Group() as object
    return { id: "search", label: "Search", count: 0 }
end function

function Order_Groups(list as object) as object
    return list
end function

function Chan(lst as string, id as string, guide as string, grp as string) as object
    return { k: lst + ":" + id, n: id, t: guide, e: guide, u: "http://" + lst + "/" + id, g: grp, l: "", s: lst }
end function

sub Main()
    one = Chan("A", "one", "", "US: News")
    two = Chan("A", "two", "", "US: News")
    three = Chan("A", "three", "", "UK: News")
    one.n = "US: News One HD"
    two.n = "US: News One FHD"
    three.n = "UK: News One HD"
    inferred = Iptv_Merge([one, two, three], true)
    if inferred.Count() <> 3 or one.a.Count() <> 2 or two.a.Count() <> 2 or three.a.Count() <> 1 then stop

    pack = Iptv_Pack({ ok: true, errors: [], channels: Iptv_Merge([Chan("A", "1", "cnn", "News"), Chan("A", "2", "cnn", "News"), Chan("A", "3", "", "Kids"), Chan("B", "1", "CNN", "News"), Chan("B", "2", "fox", "Sports")]) })
    ' The copy inside A is a backup. B keeps its own, and each has the other's as backup.
    if pack.count <> 4 or pack.lists.Count() <> 2 then stop
    a = pack.lists[0]
    b = pack.lists[1]
    if a.from <> 0 or a.to <> 1 or b.from <> 2 or b.to <> 3 then stop
    if a.counts["News"] <> 1 or b.counts["Sports"] <> 1 or pack.counts["News"] <> 2 then stop
    rows = pack.rows.Split(Chr(10))
    if Instr(1, rows[2].Split(Chr(9))[6], "http://B/1") <> 1 or Instr(1, rows[2], "http://A/2") = 0 then stop
    if Instr(1, rows[0].Split(Chr(9))[6], "http://A/1") <> 1 or Instr(1, rows[0], "http://B/1") = 0 then stop

    m.all = rows
    m.allKeys = pack.keys.Split(Chr(10))
    m.allGroups = pack.groups.Split(Chr(10))
    m.keyIndex = Key_Build(m.allKeys)
    m.gOrder = pack.order
    m.gCounts = pack.counts
    m.gLists = pack.lists
    m.plist = ""
    m.plShut = {}
    m.prefs = {}
    m.unlocked = {}
    m.plNames = { A: "First", B: "Second" }
    m.hidden = {}
    m.hiddenGroups = {}
    m.favGroups = {}
    m.favOrder = []
    m.locks = {}
    m.groupIdx = 3
    Live_BuildGroups()
    if Ids() <> "search fav recent all list:First News Kids list:Second News Sports" then stop
    if Groups_FindLabel("News", "B") <> 8 or Groups_FindLabel("News", "A") <> 5 then stop
    if Plist_Only([0, 2], "B").Count() <> 1 then stop

    ' Closed, but the group on screen stays.
    m.groupLabel = "News"
    m.groupSrc = "B"
    m.plShut = { B: true, A: true }
    Live_BuildGroups()
    if Ids() <> "search fav recent all list:First list:Second News" or m.groupIdx <> 6 then stop

    ' One playlist by itself.
    m.plist = "B"
    Live_BuildGroups()
    if Ids() <> "search fav recent all News Sports" or m.groups[3].count <> 2 then stop
    m.hidden = { "B:2": true }
    Live_BuildGroups()
    if Ids() <> "search fav recent all News" or m.groups[3].count <> 1 then stop
    ' A playlist that isn't loaded: everything.
    m.plist = "gone"
    m.hidden = {}
    m.hiddenGroups = { News: true }
    m.plShut = {}
    Live_BuildGroups()
    if Ids() <> "search fav recent all list:First Kids list:Second Sports" or m.groups[3].count <> 2 then stop

    ' Hiding a group in one playlist leaves the other's alone, and a PIN locks adult groups.
    m.hiddenGroups = {}
    m.hiddenGroups[LiveAccess_Key("A", "News")] = true
    Live_BuildGroups()
    if Ids() <> "search fav recent all list:First Kids list:Second News Sports" then stop
    if Groups_GroupAllowed("A", "News") or not Groups_GroupAllowed("B", "News") then stop
    if not Groups_GroupAllowed("A", "XXX") then stop
    m.prefs = { pin: "1234" }
    Live_BuildGroups()
    if Groups_GroupAllowed("A", "XXX") or not Groups_GroupAllowed("A", "Adult Swim") then stop
    print "ALL PASSED"
end sub

function Ids() as string
    out = []
    for each g in m.groups
        if g.id = "g" then out.Push(g.label) else if g.id = "list" then out.Push("list:" + g.label) else out.Push(g.id)
    end for
    return out.Join(" ")
end function
