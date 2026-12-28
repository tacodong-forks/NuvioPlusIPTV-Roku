' uses: components/Util.brs components/I18n.brs components/LoadPerf.brs source/LiveMode.brs
sub Main()
    ok = true
    m.appLite = false
    DeleteFile(Lp_File())

    ' Nothing is measured outside a load
    Lp_Step("parse")
    Lp_Low()
    Lp_End()
    ok = Check("no load", Lp_All().Count(), 0) and ok

    ' What was only read from storage isn't kept
    lists = [{ type: "xtream", name: "SECRETNAME", server: "http://secret.test", user: "SECRETUSER", pass: "SECRETPASS" }, { type: "m3u", on: false }, { type: "m3u", url: "http://secret.test/l" }]
    Lp_Begin(lists)
    Lp_Step("cache")
    Lp_End()
    ok = Check("saved copy", Lp_All().Count(), 0) and ok

    Lp_Begin(lists)
    Lp_Step("download")
    Lp_Add("listkb", 100)
    Lp_Add("listkb", 20)
    Lp_Add("found", -1)
    Lp_Add("found", 7)
    Lp_Step("save")
    Lp_Step("show")
    Lp_Save()
    Lp_Step("guide-download")
    ok = Check("marker while loading", Lm_Marker().rec.laststep, "guide-download") and ok
    m.lp.rec.free = 90
    m.lp.rec.low = 12
    m.top = { ack: true }
    Lp_End()
    all = Lp_All()
    ok = Check("no marker after", Lm_Marker(), invalid) and ok
    ok = Check("saved twice, kept once", all.Count(), 1) and ok
    r = all[0]
    ok = Check("sizes add up", r.listkb, 120) and ok
    ok = Check("failed list adds nothing", r.found, 7) and ok
    ok = Check("lists by kind", r.xtream.ToStr() + r.m3u.ToStr(), "11") and ok
    ok = Check("method", r.method, "normal") and ok
    text = Lp_Text()
    ok = Check("steps after reading back", Instr(1, text, "guide-download=") > 0, true) and ok
    ok = Check("lowest memory", Instr(1, text, "start=90 MB lowest=12 MB") > 0, true) and ok
    ok = Check("nothing private", Instr(1, LCase(text + ReadAsciiFile(Lp_File())), "secret"), 0) and ok

    list = []
    for i = 1 to 13
        list = Lp_Insert(list, { id: i.ToStr() })
    end for
    ok = Check("keeps ten", list.Count(), 10) and ok
    ok = Check("newest first", list[0].id + "," + list[9].id, "13,4") and ok
    ok = Check("seconds", Lp_Secs(12345), "12.3") and ok
    ok = Check("unknown memory", Lp_Mb(-1), "unknown") and ok
    if ok then print "ALL PASSED"
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function

' The real ones need the app's storage
function Iptv_All() as object
    return []
end function

function Iptv_Sig(lists as object) as string
    return "v3"
end function
