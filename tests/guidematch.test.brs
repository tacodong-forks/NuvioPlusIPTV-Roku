' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/IptvLists.brs
sub Main()
    m.appLite = false
    m.global = { appLite: false }
    ok = true
    ok = Check("quality", Iptv_NameKey("US| FOX News HD"), "foxnews") and ok
    ok = Check("brackets", Iptv_NameKey("CNN (Backup) [1080p]"), "cnn") and ok
    ok = Check("id", Iptv_IdKey("FoxNews.us"), "foxnews") and ok
    ok = Check("no information", Iptv_NoShow("No Information.").ToStr(), "true") and ok
    ok = Check("a real title", Iptv_NoShow("The Program").ToStr(), "false") and ok

    tb = Chr(9)
    rows = ["l:1", "FOX News HD", "News", "", "u", "fox.main", ""].Join(tb) + Chr(10) + ["l:2", "FOX News FHD", "News", "", "u", "fox.second", ""].Join(tb) + Chr(10) + ["l:3", "UK| Gold", "UK", "", "u", "", ""].Join(tb) + Chr(10) + ["l:4", "Picked", "x", "", "u", "none.at.all", ""].Join(tb)
    wanted = { "fox.main": true, "fox.second": true, "uk| gold": true, "none.at.all": true }
    chosen = {}
    chosen["l:|none.at.all|Picked"] = "extra" + Chr(1) + "Other.tv"
    found = Iptv_EpgNames(rows, chosen)
    now = CreateObject("roDateTime").AsSeconds()
    st = { dir: "tmp:/gt/", spare: "tmp:/gx1/", spares: ["tmp:/gx1/", "tmp:/gx2/"], i: 1, id: "own", n: {}, links: {}, names: found.names, picks: found.picks, wanted: wanted }
    fs = CreateObject("roFileSystem")
    for each d in ["tmp:/gt/", "tmp:/gx1/", "tmp:/gx2/"]
        fs.CreateDirectory(d)
    end for
    q = Chr(34)
    one = "<tv><channel id=" + q + "fox.main" + q + "><display-name>FOX News</display-name></channel>"
    one = one + "<channel id=" + q + "Gold.de" + q + "><display-name>Gold</display-name></channel>"
    one = one + Show("fox.main", now - 600, "Morning &amp; News") + Show("fox.main", now + 1200, "Later") + Show("Gold.de", now - 600, "German show") + Show("fox.second", now - 600, "No information") + Show("stranger", now, "Nothing") + "</tv>"
    WriteAsciiFile("tmp:/g1.xml", one)
    two = "<tv><channel id=" + q + "Gold.uk" + q + "><display-name>Gold HD</display-name></channel><channel id=" + q + "Other.tv" + q + "><display-name>Other</display-name></channel>"
    two = two + Show("Gold.uk", now - 600, "British show") + Show("Other.tv", now - 600, "Chosen show") + "</tv>"
    WriteAsciiFile("tmp:/g2.xml", two)
    n1 = Iptv_EpgParse("tmp:/g1.xml", st, wanted, now - 10800, now + 86400)
    st.i = 2
    st.id = "extra"
    st.spare = "tmp:/gx2/"
    n2 = Iptv_EpgParse("tmp:/g2.xml", st, wanted, now - 10800, now + 86400)
    ok = Check("programs read", n1.ToStr() + " " + n2.ToStr(), "2 2") and ok
    ok = Check("filled", Iptv_EpgFill(st).ToStr(), "3") and ok
    ok = Check("by id", First("fox.main"), "Morning & News") and ok
    ok = Check("by name", First("fox.second"), "Morning & News") and ok
    ok = Check("the right country", First("uk| gold"), "British show") and ok
    ok = Check("picked by hand", First("none.at.all"), "Chosen show") and ok

    ' Two channels picked by hand, one from the other: both get the programs asked for.
    for each d in ["tmp:/gt/", "tmp:/gx1/", "tmp:/gx2/"]
        Iptv_ClearDir(d)
    end for
    own = { "a.x": true, "b.x": true, "c.x": true }
    m.epgPast = { "a.x": 3, "d.x": 3 }
    st = { dir: "tmp:/gt/", spare: "tmp:/gx1/", spares: ["tmp:/gx1/", "tmp:/gx2/"], i: 1, id: "own", n: {}, links: {}, names: invalid, picks: {}, wanted: own }
    WriteAsciiFile("tmp:/g3.xml", "<tv>" + Show("a.x", now - 600, "A") + Show("b.x", now - 600, "B") + Show("c.x", now - 600, "C") + Show("a.x", now - 40000, "A before") + "</tv>")
    Iptv_EpgParse("tmp:/g3.xml", st, own, now - 10800, now + 86400)
    st.links = { "a.x": [{ g: "b.x", i: 1, r: 9 }], "b.x": [{ g: "c.x", i: 1, r: 9 }] }
    Iptv_EpgFill(st)
    ok = Check("chained picks", First("a.x") + First("b.x") + First("c.x"), "BCC") and ok

    ' Past programs come from a later guide too, and from one guide per channel.
    st.i = 2
    st.spare = "tmp:/gx2/"
    st.wanted["d.x"] = true
    WriteAsciiFile("tmp:/g4.xml", "<tv>" + Show("a.x", now - 50000, "A again") + Show("d.x", now - 40000, "D before") + "</tv>")
    Iptv_EpgParse("tmp:/g4.xml", st, st.wanted, now - 10800, now + 86400)
    ok = Check("past", Past("a.x") + "," + Past("d.x"), "A before,D before") and ok
    if ok then print "ALL PASSED"
end sub

function Show(ch as string, at as integer, title as string) as string
    q = Chr(34)
    return "<programme start=" + q + When0(at) + q + " stop=" + q + When0(at + 1800) + q + " channel=" + q + ch + q + "><title>" + title + "</title><desc>About it</desc></programme>"
end function

function When0(t as integer) as string
    d = CreateObject("roDateTime")
    d.FromSeconds(t)
    return d.ToISOString().Replace("-", "").Replace(":", "").Replace("T", "").Replace("Z", "") + " +0000"
end function

function First(eid as string) as string
    for each line in ReadAsciiFile("tmp:/gt/s" + Iptv_Shard(eid).ToStr() + ".tsv").Split(Chr(10))
        f = line.Split(Chr(9))
        if f.Count() > 3 and f[0] = eid then return f[3]
    end for
    return "(none)"
end function

function Past(eid as string) as string
    out = ""
    for each line in ReadAsciiFile("tmp:/gt/p" + Iptv_Shard(eid).ToStr() + ".tsv").Split(Chr(10))
        f = line.Split(Chr(9))
        if f.Count() > 3 and f[0] = eid then out = out + f[3]
    end for
    return out
end function

function Check(name as string, got as string, want as string) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
