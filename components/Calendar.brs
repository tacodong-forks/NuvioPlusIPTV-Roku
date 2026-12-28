' Rules for the Calendar page: which titles count, their dates, and what is
' looked up again when. They follow the Android app's calendar.

' Days since 1970, for a calendar date.
function Cal_DayNum(y as integer, mo as integer, d as integer) as integer
    if mo <= 2 then y = y - 1
    era = Int(y / 400)
    yoe = y - era * 400
    mp = (mo + 9) mod 12
    doy = Int((153 * mp + 2) / 5) + d - 1
    return era * 146097 + yoe * 365 + Int(yoe / 4) - Int(yoe / 100) + doy - 719468
end function

function Cal_DayParts(n as integer) as object
    z = n + 719468
    era = Int(z / 146097)
    doe = z - era * 146097
    yoe = Int((doe - Int(doe / 1460) + Int(doe / 36524) - Int(doe / 146096)) / 365)
    doy = doe - (365 * yoe + Int(yoe / 4) - Int(yoe / 100))
    mp = Int((5 * doy + 2) / 153)
    d = doy - Int((153 * mp + 2) / 5) + 1
    mo = mp + 3
    y = yoe + era * 400
    if mo > 12
        mo = mo - 12
        y = y + 1
    end if
    return { y: y, m: mo, d: d }
end function

function Cal_DayIso(n as integer) as string
    p = Cal_DayParts(n)
    return p.y.ToStr() + "-" + Right("0" + p.m.ToStr(), 2) + "-" + Right("0" + p.d.ToStr(), 2)
end function

' The day a moment falls on, in this Roku's time zone.
function Cal_LocalDay(at as integer) as integer
    dt = CreateObject("roDateTime")
    dt.FromSeconds(at)
    dt.ToLocalTime()
    return Cal_DayNum(dt.GetYear(), dt.GetMonth(), dt.GetDayOfMonth())
end function

' A release date from an addon, TMDB or Trakt. With a time zone it's a moment
' (a), shown on the local day. A plain date (d) stays the day the provider gave.
function Cal_When(text as string) as dynamic
    if m.calRx = invalid then m.calRx = CreateObject("roRegex", "(\d{4})-(\d\d)-(\d\d)(?:[T ](\d\d):(\d\d)(?::(\d\d))?(?:\.\d+)?\s*(Z|[+-]\d\d:?\d\d)?)?", "i")
    f = m.calRx.Match(text)
    if f.Count() < 4 then return invalid
    mo = f[2].ToInt()
    d = f[3].ToInt()
    if mo < 1 or mo > 12 or d < 1 or d > 31 then return invalid
    day = Cal_DayNum(f[1].ToInt(), mo, d)
    zone = ""
    if f.Count() > 7 and f[7] <> invalid then zone = UCase(f[7])
    if zone = "" then return { a: 0, d: day }
    at = day * 86400 + f[4].ToInt() * 3600 + f[5].ToInt() * 60
    if zone <> "Z"
        off = Mid(zone, 2, 2).ToInt() * 3600 + Right(zone, 2).ToInt() * 60
        if Left(zone, 1) = "-" then off = -off
        at = at - off
    end if
    return { a: at, d: 0 }
end function

function Cal_DayOf(e as object) as integer
    if ToInt(e.a, 0) > 0 then return Cal_LocalDay(e.a)
    return ToInt(e.d, 0)
end function

function Cal_IsShow(kind as string) as boolean
    k = LCase(kind)
    return k = "series" or k = "tv" or k = "show"
end function

' The titles to look up, most wanted first: shows watched in the last 90 days,
' the library, then shows watched longer ago. Watched movies are left out.
' progress: { metaId, kind, title, poster, updated }; watched: the saved marks.
function Cal_Targets(library as object, progress as object, watched as object, now as integer, maxShows as integer, maxMovies as integer) as object
    byId = {}
    list = []
    for each e in progress
        if Cal_IsShow(Str_Of(e.kind)) then Cal_AddSeen(byId, list, Str_Of(e.metaId), Str_Of(e.title), Str_Of(e.poster), ToInt(e.updated, 0))
    end for
    for each key in watched
        w = watched[key]
        if type(w) = "roAssociativeArray"
            id = Cal_ShowOf(key)
            if id = "" and Cal_IsShow(Str_Of(w.k)) then id = key
            if id <> "" then Cal_AddSeen(byId, list, id, Str_Of(w.t), "", ToInt(w.at, 0))
        end if
    end for
    list.SortBy("at", "r")
    recent = []
    older = []
    for each t in list
        if t.at >= now - 90 * 86400 then recent.Push(t) else older.Push(t)
    end for
    out = []
    used = {}
    shows = 0
    movies = 0
    for each group in [recent, library, older]
        for each t in group
            id = Str_Of(t.id)
            kind = LCase(Str_Of(t.kind))
            if id <> "" and Left(id, 4) <> "iptv" and not used.DoesExist(id)
                it = { id: id, kind: "series", name: Str_Of(t.name), poster: Str_Of(t.poster) }
                ' The library has the better picture and name for a watched show.
                if byId.DoesExist(id) and it.poster = "" then it.poster = byId[id].poster
                if Cal_IsShow(kind) and shows < maxShows
                    used[id] = true
                    shows = shows + 1
                    out.Push(it)
                else if kind = "movie" and movies < maxMovies and not watched.DoesExist(id)
                    used[id] = true
                    movies = movies + 1
                    it.kind = "movie"
                    out.Push(it)
                end if
            end if
        end for
    end for
    extra = {}
    for each e in library
        extra[Str_Of(e.id)] = e
    end for
    for each it in out
        e = extra[it.id]
        if e <> invalid
            if Str_Of(e.name) <> "" then it.name = e.name
            if it.poster = "" then it.poster = Str_Of(e.poster)
        end if
        if it.poster = "" and Left(it.id, 2) = "tt" then it.poster = "https://images.metahub.space/poster/medium/" + it.id + "/img"
    end for
    return out
end function

sub Cal_AddSeen(byId as object, list as object, id as string, name as string, poster as string, at as integer)
    if id = "" then return
    t = byId[id]
    if t = invalid
        t = { id: id, kind: "series", name: name, poster: poster, at: at }
        byId[id] = t
        list.Push(t)
        return
    end if
    if at > t.at then t.at = at
    if t.poster = "" then t.poster = poster
    if t.name = "" then t.name = name
end sub

' "tt123:2:5" is an episode of "tt123"; "tmdb:9" is a title of its own.
function Cal_ShowOf(key as string) as string
    parts = key.Split(":")
    n = parts.Count()
    if n < 3 then return ""
    if parts[n - 1].ToInt() <= 0 then return ""
    parts.Pop()
    parts.Pop()
    return parts.Join(":")
end function

' The episodes worth keeping: from yesterday to 120 days ahead, soonest first.
' last is the newest one already out, for deciding when to look again.
function Cal_Episodes(videos as dynamic, now as integer, limit as integer) as object
    r = { eps: [], last: 0, any: false }
    if type(videos) <> "roArray" then return r
    today = Cal_LocalDay(now)
    skip = Cal_DayIso(today - 31)
    seen = {}
    for each v in videos
        if type(v) = "roAssociativeArray"
            text = Str_Of(v.released)
            if text = "" then text = Str_Of(v.firstAired)
            if text <> "" then r.any = true
            if text <> "" and not (Mid(text, 5, 1) = "-" and Left(text, 10) < skip)
                w = Cal_When(text)
                if w <> invalid
                    day = Cal_DayOf(w)
                    s = ToInt(v.season, 0)
                    e = ToInt(v.episode, ToInt(v.number, 0))
                    key = s.ToStr() + ":" + e.ToStr()
                    if day <= today and day * 86400 > r.last then r.last = day * 86400
                    if day >= today - 1 and day <= today + 120 and not seen.DoesExist(key)
                        seen[key] = true
                        name = Str_Of(v.name)
                        if name = "" then name = Str_Of(v.title)
                        r.eps.Push({ s: s, e: e, n: Left(name, 90), a: w.a, d: w.d, o: day * 10000 + (e mod 10000) })
                    end if
                end if
            end if
        end if
    end for
    r.eps.SortBy("o")
    while r.eps.Count() > limit
        r.eps.Pop()
    end while
    for each e in r.eps
        e.Delete("o")
    end for
    return r
end function

' Theaters, at home, disc: the first of each in the person's country, or in the
' US if that country has none. fallback is the title's main release date.
function Cal_MovieDates(results as dynamic, country as string, fallback as string) as object
    found = {}
    for each code in [country, "US"]
        if type(results) = "roArray" and not found.DoesExist("t") and not found.DoesExist("h")
            for each r in results
                if type(r) = "roAssociativeArray" and UCase(Str_Of(r.iso_3166_1)) = UCase(code) and type(r.release_dates) = "roArray"
                    for each x in r.release_dates
                        w = invalid
                        if type(x) = "roAssociativeArray" then w = Cal_When(Left(Str_Of(x.release_date), 10))
                        if w <> invalid
                            kind = ToInt(x["type"], 0)
                            tag = ""
                            if kind = 2 or kind = 3 then tag = "t"
                            if kind = 4 then tag = "h"
                            if kind = 5 then tag = "b"
                            if tag <> "" and (not found.DoesExist(tag) or w.d < found[tag]) then found[tag] = w.d
                        end if
                    end for
                end if
            end for
        end if
    end for
    if not found.DoesExist("t")
        w = Cal_When(Left(fallback, 10))
        if w <> invalid then found.t = w.d
    end if
    if found.DoesExist("h") then found.Delete("b")
    out = []
    for each tag in ["t", "h", "b"]
        if found.DoesExist(tag) then out.Push({ g: tag, a: 0, d: found[tag] })
    end for
    return out
end function

' When to look a title up again. ok is false if nothing answered.
function Cal_NextCheck(kind as string, eps as object, last as integer, ok as boolean, now as integer) as integer
    if not ok then return now + 3600
    today = Cal_LocalDay(now)
    soon = 0
    newest = Int(last / 86400)
    for each e in eps
        day = Cal_DayOf(e)
        at = ToInt(e.a, 0)
        if at = 0 then at = day * 86400
        if at > now
            if soon = 0 or at < soon then soon = at
        else if day > newest
            newest = day
        end if
    end for
    if soon > 0
        if soon + 10800 < now + 86400 then return soon + 10800
        return now + 86400
    end if
    if kind = "movie"
        if newest > 0 and newest < today - 60 then return now + 30 * 86400
        return now + 86400
    end if
    if newest >= today - 14 then return now + 2 * 86400
    return now + 7 * 86400
end function

' What the page shows: one entry per episode or release, from today, by day.
' Several episodes of a show on one day become one entry.
function Cal_Entries(targets as object, store as object, trakt as object, watched as object, now as integer, limit as integer) as object
    today = Cal_LocalDay(now)
    all = []
    seen = {}
    for each t in targets
        got = store[t.id]
        if got <> invalid and type(got.eps) = "roArray" then Cal_AddEntries(all, seen, t, got, watched, today)
    end for
    for each t in trakt
        Cal_AddEntries(all, seen, t, t, watched, today)
    end for
    all.SortBy("o")
    out = []
    for each e in all
        prev = invalid
        if out.Count() > 0 then prev = out[out.Count() - 1]
        if prev <> invalid and e.kind = "series" and prev.id = e.id and prev.day = e.day and prev.s = e.s and prev.to + 1 = e.e
            prev.to = e.e
            prev.seen = prev.seen and e.seen
        else if out.Count() < limit
            out.Push(e)
        end if
    end for
    return out
end function

sub Cal_AddEntries(all as object, seen as object, t as object, got as object, watched as object, today as integer)
    name = Str_Of(got.name)
    if name = "" or Str_HasForeign(name) then name = Str_Of(t.name)
    id = Str_Of(got.imdb)
    if id = "" then id = t.id
    for each e in got.eps
        day = Cal_DayOf(e)
        if day >= today and day <= today + 120
            s = ToInt(e.s, 0)
            n = ToInt(e.e, 0)
            tag = Str_Of(e.g)
            key = LCase(name) + "|" + s.ToStr() + "|" + n.ToStr() + "|" + tag + "|" + day.ToStr()
            also = id + "|" + s.ToStr() + "|" + n.ToStr() + "|" + tag
            if not seen.DoesExist(key) and not seen.DoesExist(also)
                seen[key] = true
                seen[also] = true
                poster = Str_Of(t.poster)
                if poster = "" then poster = Str_Of(got.poster)
                at = ToInt(e.a, 0)
                done = false
                if t.kind = "series" then done = watched.DoesExist(St_WatchedKey(t.id, s, n)) or watched.DoesExist(St_WatchedKey(id, s, n))
                order = Right("000000" + day.ToStr(), 6) + Right("0000000000" + at.ToStr(), 10) + LCase(name) + "|" + Right("000" + s.ToStr(), 4) + Right("0000" + n.ToStr(), 5)
                all.Push({ id: t.id, kind: t.kind, name: name, poster: poster, s: s, e: n, to: n, t: Str_Of(e.n), at: at, day: day, g: tag, seen: done, o: order })
            end if
        end if
    end for
end sub

' Trakt's own calendar: rows of { first_aired or released, episode, show or movie }.
function Cal_Trakt(rows as dynamic) as object
    out = []
    if type(rows) <> "roArray" then return out
    for each r in rows
        if out.Count() >= 150 then exit for
        if type(r) = "roAssociativeArray"
            src = r.show
            kind = "series"
            when = Cal_When(Str_Of(r.first_aired))
            if type(src) <> "roAssociativeArray"
                src = r.movie
                kind = "movie"
                when = Cal_When(Str_Of(r.released))
            end if
            if type(src) = "roAssociativeArray" and type(src.ids) = "roAssociativeArray" and when <> invalid
                id = Str_Of(src.ids.imdb)
                poster = ""
                if Left(id, 2) = "tt"
                    poster = "https://images.metahub.space/poster/medium/" + id + "/img"
                else
                    id = Str_Any(src.ids.tmdb)
                    if id <> "" then id = "tmdb:" + id
                end if
                ep = { s: 0, e: 0, n: "", a: when.a, d: when.d }
                if kind = "movie" then ep.g = "t"
                if type(r.episode) = "roAssociativeArray"
                    ep.s = ToInt(r.episode.season, 0)
                    ep.e = ToInt(r.episode.number, 0)
                    ep.n = Left(Str_Of(r.episode.title), 90)
                end if
                if id <> "" then out.Push({ id: id, kind: kind, name: Str_Of(src.title), poster: poster, eps: [ep] })
            end if
        end if
    end for
    return out
end function
