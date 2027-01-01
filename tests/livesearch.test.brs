' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/LiveMarks.brs components/LiveSearch.brs components/LiveAccess.brs
sub Main()
    ok = true
    ok = Check("no accents or punctuation", LiveSearch_Norm("  Télé-Québec  HD!"), "tele quebec hd") and ok
    ok = Check("other alphabets", LiveSearch_Norm("Россия 1"), "россия 1") and ok
    ok = Check("name without region and quality", LiveSearch_Read("US: CNN HD").clean, "cnn") and ok
    ok = Check("exact name", LiveSearch_Tier("tnt", LiveSearch_Read("tnt hd").clean), 0) and ok
    ok = Check("starts with it", LiveSearch_Tier("tnt sports 1", "tnt"), 1) and ok
    ok = Check("a word starts with it", LiveSearch_Tier("us tnt", "tnt"), 2) and ok
    ok = Check("4K before HD", LiveSearch_Read("4K| CNN").quality < LiveSearch_Read("CNN HD").quality, true) and ok
    ok = Check("backups last", LiveSearch_Read("CNN HD backup").quality, 5) and ok

    now = 1798480000
    rows = []
    for each r in [["t:1", "CNN International", "News", "", "u1", "cnni"], ["t:2", "US: CNN HD", "News", "", "u2", "cnn.us"], ["t:3", "US: CNN 4K", "News", "logo3", "u3", "cnn4"], ["t:4", "Télé Québec", "CA", "", "u4", "TeleQ"], ["t:5", "CNN Hidden", "News", "", "u5", "h"], ["t:6", "CNN Locked", "Adult", "", "u6", "adult"], ["t:7", "Channel (7)", "UK", "", "u7", ""], ["t:8", "Movies", "UK", "", "u8", "movies"], ["t:9", "ABCNN", "UK", "", "u9", "x"], ["t:10", "Россия 1", "RU", "", "u10", "ru"], ["t:11", "Quiet", "Away", "", "u11", "movies"]]
        r.Push("")
        rows.Push(r.Join(Chr(9)))
    end for
    guide = {}
    Guide_Add(guide, "movies", now - 9000, now - 100, "Amelie (over)")
    Guide_Add(guide, "movies", now + 7200, now + 9000, "LIVE: Amélie Poulain (NEW)")
    Guide_Add(guide, "movies", now + 20000, now + 30000, "Amélie again")
    Guide_Add(guide, "cnni", now - 600, now + 600, "Amelie special")
    Guide_Add(guide, "channel (7)", now + 90000, now + 95000, "Amelie in two days")
    Guide_Add(guide, "adult", now - 600, now + 600, "Amelie")
    Guide_Add(guide, "teleq", now - 600, now + 600, "Journal", "Amelie in the description")
    for each sh in guide
        WriteAsciiFile("tmp:/s" + sh + ".tsv", guide[sh])
    end for
    p = { query: "cnn", rows: rows.Join(Chr(10)), guideDir: "tmp:/", shift: 0, now: now, limit: 200, hidden: { "t:5": true }, hiddenGroups: { Away: true }, locks: { Adult: true }, names: { "t:8": "My CNN" } }
    ok = Check("best name and copy first", Keys(LiveSearch_Names(p)), "t:3 t:2 t:1 t:8 t:9") and ok
    ok = Check("logo and guide id", LiveSearch_Names(p)[0].l + LiveSearch_Names(p)[0].e, "logo3cnn4") and ok
    ok = Check("a renamed channel", LiveSearch_Names(p)[3].n, "My CNN") and ok
    p.limit = 2
    ok = Check("limit", LiveSearch_Names(p).Count(), 2) and ok
    p.limit = 200
    p.query = "tele quebec"
    ok = Check("typed without accents", Keys(LiveSearch_Names(p)), "t:4") and ok
    p.query = "TÉLÉ"
    ok = Check("typed with accents", Keys(LiveSearch_Names(p)), "t:4") and ok
    p.query = "channel 7"
    ok = Check("punctuation", Keys(LiveSearch_Names(p)), "t:7") and ok
    p.query = "россия"
    ok = Check("Russian", Keys(LiveSearch_Names(p)), "t:10") and ok
    p.query = "c"
    ok = Check("one letter finds nothing", LiveSearch_Names(p).Count() + LiveSearch_Guide(p).Count(), 0) and ok

    p.query = "amelie"
    p.names = {}
    shows = LiveSearch_Guide(p)
    hits = LiveSearch_Programs(p, shows, LiveSearch_Names(p))
    ok = Check("on now or in 24 hours, playlist order", Keys(hits), "t:1 t:8") and ok
    ok = Check("the next one, without marks", hits[1].show.t + " " + (hits[1].show.a - now).ToStr(), "Amélie Poulain 7200") and ok
    ok = Check("its marks", hits[1].show.live and hits[1].show.isNew, true) and ok
    p.shift = -3600
    ok = Check("guide moved an hour", LiveSearch_Guide(p).movies.a - now, 3600) and ok
    p.shift = 0
    p.query = "live"
    ok = Check("a mark is not part of the title", LiveSearch_Guide(p).Count(), 0) and ok
    if ok then print "ALL PASSED"
end sub

function Keys(list as object) as string
    out = []
    for each c in list
        out.Push(c.k)
    end for
    return out.Join(" ")
end function

sub Guide_Add(guide as object, id as string, a as integer, b as integer, t as string, d = "" as string)
    sh = Iptv_Shard(id).ToStr()
    if guide[sh] = invalid then guide[sh] = ""
    guide[sh] = guide[sh] + [id, a.ToStr(), b.ToStr(), t, d, "", "", ""].Join(Chr(9)) + Chr(10)
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if type(got) = type(want) and got = want then return true
    if Str_Any(got) = Str_Any(want) then return true
    print "FAILED "; name; ": got "; got; ", wanted "; want
    return false
end function
