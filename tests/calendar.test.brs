' uses: components/Util.brs components/I18n.brs components/Store.brs components/Calendar.brs
sub Main()
    ok = true
    day = Cal_DayNum(2026, 12, 28)
    ok = Check("day number", day, 20815) and ok
    ok = Check("day text", Cal_DayIso(day) + " " + Cal_DayIso(day + 4) + " " + Cal_DayIso(Cal_DayNum(2028, 2, 29)), "2026-12-28 2027-01-01 2028-02-29") and ok

    ' Dates: a moment is the same everywhere, a plain date keeps its day
    w = Cal_When("2026-12-29T02:00:00.000Z")
    ok = Check("moment", w.a, day * 86400 + 26 * 3600) and ok
    ok = Check("offset", Cal_When("2026-12-29T11:00:00+09:00").a, w.a) and ok
    p = Cal_When("2026-12-29")
    ok = Check("plain date", p.a = 0 and p.d = day + 1, true) and ok
    ok = Check("no zone", Cal_When("2026-12-29T23:00:00").d, day + 1) and ok
    ok = Check("no date", Cal_When("TBA") = invalid, true) and ok

    now = day * 86400 + 18 * 3600
    noon = now - 6 * 3600
    today = Cal_LocalDay(now)
    watched = { "tt1:1:1": { k: "series", t: "Old show", at: now - 200 * 86400 }, "tmdb:77:2:3": { k: "series", t: "Recent", at: now - 86400 }, tt8: { k: "movie", t: "Seen film", at: now } }
    library = [{ id: "tt5", kind: "series", name: "Library show", poster: "http://p/5" }, { id: "tt8", kind: "movie", name: "Seen film" }, { id: "tt9", kind: "movie", name: "New film" }, { id: "iptv:4", kind: "movie", name: "Playlist film" }]
    progress = [{ metaId: "tt3", kind: "series", title: "Watching", poster: "", updated: now - 3600 }, { metaId: "tt4", kind: "movie", title: "Half a film", updated: now }]
    ts = Cal_Targets(library, progress, watched, now, 60, 30)
    ok = Check("which titles", Ids(ts), "tt3 tmdb:77 tt5 tt9 tt1") and ok
    ok = Check("a cap", Ids(Cal_Targets(library, progress, watched, now, 2, 0)), "tt3 tmdb:77") and ok

    videos = [{ season: 1, episode: 1, name: "Ancient", released: "2001-01-01T00:00:00.000Z" }]
    videos.Push({ season: 2, episode: 6, title: "Later", released: Cal_DayIso(today + 7) })
    videos.Push({ season: 2, episode: 5, name: "Tonight", released: Cal_DayIso(today) })
    videos.Push({ season: 2, episode: 5, name: "Again", released: Cal_DayIso(today) })
    videos.Push({ season: 2, episode: 4, name: "Last week", released: Cal_DayIso(today - 7) })
    videos.Push({ season: 3, episode: 1, name: "Far", released: Cal_DayIso(today + 200) })
    r = Cal_Episodes(videos, now, 30)
    ok = Check("episodes kept", r.eps.Count(), 2) and ok
    ok = Check("soonest first", r.eps[0].n + " " + r.eps[1].n, "Tonight Later") and ok
    ok = Check("last one out", r.last, today * 86400) and ok
    ok = Check("only old ones", Cal_Episodes([videos[0]], now, 30).any, true) and ok

    ' Looking again: after an episode airs, at most a day while one is coming
    ok = Check("airs tonight", Cal_NextCheck("series", [{ a: now + 3600, d: 0 }], 0, true, now), now + 3600 + 10800) and ok
    ok = Check("airs next week", Cal_NextCheck("series", [{ a: now + 7 * 86400, d: 0 }], 0, true, now), now + 86400) and ok
    ok = Check("between seasons", Cal_NextCheck("series", [], (today - 100) * 86400, true, now), now + 7 * 86400) and ok
    ok = Check("old film", Cal_NextCheck("movie", [{ a: 0, d: today - 400 }], 0, true, now), now + 30 * 86400) and ok
    ok = Check("no answer", Cal_NextCheck("movie", [], 0, false, now), now + 3600) and ok

    us = { iso_3166_1: "US", release_dates: [{ "type": 3, release_date: "2026-12-25T00:00:00.000Z" }, { "type": 4, release_date: "2027-01-20T00:00:00.000Z" }, { "type": 5, release_date: "2027-02-20T00:00:00.000Z" }] }
    fr = { iso_3166_1: "FR", release_dates: [{ "type": 3, release_date: "2026-12-30T00:00:00.000Z" }] }
    ok = Check("own country", Tags(Cal_MovieDates([us, fr], "FR", "2026-12-20")), "t2026-12-30") and ok
    ok = Check("else the US, no disc", Tags(Cal_MovieDates([us, fr], "DE", "")), "t2026-12-25 h2027-01-20") and ok
    ok = Check("main date", Tags(Cal_MovieDates(invalid, "DE", "2026-12-20")), "t2026-12-20") and ok

    ' The list
    store = { tt3: { eps: r.eps }, tt5: { eps: [{ s: 1, e: 1, n: "A", a: 0, d: today + 1 }, { s: 1, e: 2, n: "B", a: 0, d: today + 1 }, { s: 1, e: 4, n: "D", a: 0, d: today + 1 }] }, tt9: { eps: [{ g: "h", a: 0, d: today + 1 }] } }
    trakt = Cal_Trakt([{ first_aired: Cal_DayIso(today) + "T18:00:00.000Z", episode: { season: 2, number: 5, title: "Tonight" }, show: { title: "Watching", ids: { imdb: "tt3" } } }, { released: Cal_DayIso(today + 3), movie: { title: "From Trakt", ids: { tmdb: 12 } } }])
    list = Cal_Entries(ts, store, trakt, { "tt3:2:5": {} }, now, 100)
    got = []
    for each e in list
        got.Push(e.id + ":" + e.e.ToStr() + "-" + e.to.ToStr() + "@" + (e.day - today).ToStr())
    end for
    ok = Check("the list", got.Join(" "), "tt3:5-5@0 tt5:1-2@1 tt5:4-4@1 tt9:0-0@1 tmdb:12:0-0@3 tt3:6-6@7") and ok
    ok = Check("watched", list[0].seen and not list[1].seen, true) and ok
    ok = Check("a limit", Cal_Entries(ts, store, trakt, {}, now, 2).Count(), 2) and ok
    if ok then print "ALL PASSED"
end sub

function Ids(list as object) as string
    out = []
    for each t in list
        out.Push(t.id)
    end for
    return out.Join(" ")
end function

function Tags(list as object) as string
    out = []
    for each t in list
        out.Push(t.g + Cal_DayIso(t.d))
    end for
    return out.Join(" ")
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
