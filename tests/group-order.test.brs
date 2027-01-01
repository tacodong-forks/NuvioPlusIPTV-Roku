' uses: components/Util.brs components/I18n.brs components/Config.brs components/Store.brs components/Catch.brs components/Iptv.brs
sub Main()
    ok = true
    cats = ["US| NEWS", "US| ABC", "US| CBS", "EMPTY", "CA| LOCALS", "UK| SPORTS"]

    ' Channels mixed together, sorted by name: the provider's list of groups decides.
    mixed = [["a", "UK| SPORTS"], ["a", "US| CBS"], ["a", "Sin grupo"], ["a", "US| NEWS"], ["a", "UK| SPORTS"], ["a", "CA| LOCALS"], ["a", "US| ABC"], ["a", "US| NEWS"]]
    m.iptvCats = { a: cats }
    right = "US| NEWS,US| ABC,US| CBS,CA| LOCALS,UK| SPORTS,Sin grupo"
    ok = Check("mixed channels", Order(mixed), right) and ok
    pack = Pack(mixed)
    ok = Check("channels stay where they were", pack.groups.Split(Chr(10)).Join(","), "UK| SPORTS,US| CBS,Sin grupo,US| NEWS,UK| SPORTS,CA| LOCALS,US| ABC,US| NEWS") and ok
    ok = Check("counts", pack.counts["US| NEWS"], 2) and ok

    ' Group by group: that is the order, even if the list of groups says something else.
    tidy = [["a", "UK| SPORTS"], ["a", "UK| SPORTS"], ["a", "US| NEWS"], ["a", "US| CBS"], ["a", "US| CBS"]]
    ok = Check("group by group", Order(tidy), "UK| SPORTS,US| NEWS,US| CBS") and ok

    ' An M3U file has no list of groups: the file's order.
    file = [["f", "Kids"], ["f", "US| NEWS"], ["f", "Kids"], ["f", "Movies"]]
    ok = Check("file", Order(file), "Kids,US| NEWS,Movies") and ok

    ' Several playlists: each keeps its place, and a shared group stays with the first.
    both = []
    both.Append(file)
    both.Append(mixed)
    ok = Check("file, then login", Order(both), "Kids,US| NEWS,Movies,US| ABC,US| CBS,CA| LOCALS,UK| SPORTS,Sin grupo") and ok
    both = []
    both.Append(mixed)
    both.Append(file)
    ok = Check("login, then file", Order(both), right + ",Kids,Movies") and ok
    m.iptvCats = { a: cats, b: ["Two", "One"] }
    both = [["b", "One"], ["b", "Two"], ["b", "One"]]
    both.Append(mixed)
    ok = Check("two logins", Order(both), "Two,One," + right) and ok

    ' The provider's list didn't load.
    m.iptvCats = { a: [] }
    ok = Check("no list", Order([["a", "B"], ["a", "A"], ["a", "B"]]), "B,A") and ok
    m.iptvCats = invalid
    ok = Check("nothing kept", Order([["a", "B"], ["a", "A"], ["a", "B"]]), "B,A") and ok
    if ok then print "ALL PASSED"
end sub

function Pack(rows as object) as object
    list = []
    for each r in rows
        id = list.Count().ToStr()
        list.Push({ k: r[0] + ":" + id, n: "Channel " + id, l: "", g: r[1], e: "", t: "", s: r[0], u: "http://h/" + id })
    end for
    return Iptv_Pack({ ok: true, errors: [], channels: Iptv_Merge(list) })
end function

function Order(rows as object) as string
    return Pack(rows).order.Join(",")
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
