' Builds the Calendar page. What was found is kept per title, so opening the
' page again only asks about titles that are due. One request at a time.

sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    pid = St_ActiveProfile().id
    now = St_Now()
    integ = St_Integrations()
    watched = St_Watched()
    maxShows = 60
    m.keep = 30
    m.limit = 240
    m.maxBody = 6000000
    if App_Lite()
        maxShows = 30
        m.keep = 12
        m.limit = 100
        m.maxBody = 1500000
    end if
    library = St_Library()
    if Track_LibSource(integ) <> "" then library = Track_Watchlist()
    m.selections = Cal_Selections(pid)
    targets = Cal_SelectionTargets(Cal_Targets(library, St_ProgressView(), watched, now, maxShows, maxShows / 2), m.selections)
    m.key = ""
    if integ.tmdbEnabled then m.key = Key_Tmdb(integ)
    m.lang = Tmdb_Lang()
    sources = m.lang
    if m.key <> "" then sources = sources + "+tmdb"
    file = "cal_" + pid
    saved = St_ReadFile(file)
    if type(saved) <> "roAssociativeArray" or type(saved.titles) <> "roAssociativeArray" or type(saved.trakt) <> "roArray" or Str_Of(saved.from) <> sources then saved = { from: sources, titles: {}, trakt: [], traktAt: 0 }
    if m.top.fresh then saved.traktAt = 0
    due = []
    titles = {}
    for each t in targets
        got = saved.titles[t.id]
        if got <> invalid then titles[t.id] = got
        if got = invalid or m.top.fresh or ToInt(got.next, 0) <= now then due.Push(t)
    end for
    saved.titles = titles
    useTrakt = Str_Of(integ.traktToken) <> "" and Key_TraktId(integ) <> ""
    if not useTrakt then saved.trakt = []
    askTrakt = useTrakt and ToInt(saved.traktAt, 0) < now - 86400
    if askTrakt then left = due.Count() + 1 else left = due.Count()
    Cal_Send(targets, saved, watched, now, left)
    if left = 0 then return
    clock = CreateObject("roTimespan")
    failed = 0
    if askTrakt
        from = Cal_DayIso(Cal_LocalDay(now) - 1)
        shows = Trakt_Get("/calendars/my/shows/" + from + "/31", integ)
        movies = Trakt_Get("/calendars/my/movies/" + from + "/31", integ)
        if shows.code = 200
            saved.trakt = Cal_Trakt(shows.json)
            saved.trakt.Append(Cal_Trakt(movies.json))
            saved.traktAt = now
        else
            failed = failed + 1
        end if
    end if
    done = 0
    for each t in due
        if m.top.quit then exit for
        got = invalid
        try
            if t.kind = "movie" then got = Cal_Movie(t) else got = Cal_Show(t, now)
        catch e
            Dbg_Log("calendar failed " + t.id + " " + Str_Of(e.message))
        end try
        if got = invalid
            ' Keep the old dates when nothing answers.
            failed = failed + 1
            got = titles[t.id]
            if got = invalid then got = { eps: [] }
            got.next = Cal_NextCheck(t.kind, [], 0, false, now)
        else
            got.next = Cal_NextCheck(t.kind, got.eps, ToInt(got.last, 0), true, now)
        end if
        titles[t.id] = got
        done = done + 1
        if done mod 8 = 0
            St_WriteFile(file, saved)
            Cal_Send(targets, saved, watched, now, due.Count() - done)
        end if
        sleep(120)
    end for
    St_WriteFile(file, saved)
    Dbg_Log("calendar titles=" + targets.Count().ToStr() + " asked=" + done.ToStr() + " failed=" + failed.ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    if not m.top.quit then Cal_Send(targets, saved, watched, now, 0, failed)
end sub

sub Cal_Send(targets as object, saved as object, watched as object, now as integer, left as integer, failed = 0 as integer)
    entries = Cal_Entries(targets, saved.titles, Cal_SelectionVisible(saved.trakt, m.selections.hidden), watched, now, m.limit)
    m.top.result = { entries: Str_CleanDeep(entries, true), left: left, failed: failed, titles: targets.Count(), today: Cal_LocalDay(now) }
end sub

' invalid: no answer. A title that doesn't exist (404) counts as an answer.
function Cal_Get(url as string) as dynamic
    r = { ok: false, json: invalid }
    port = CreateObject("roMessagePort")
    t = Http_Transfer(url, port)
    if not t.AsyncGetToString() then return r
    msg = wait(15000, port)
    if type(msg) <> "roUrlEvent"
        t.AsyncCancel()
        return r
    end if
    code = msg.GetResponseCode()
    r.ok = code = 404
    if code <> 200 then return r
    body = msg.GetString()
    msg = invalid
    if Len(body) > m.maxBody then return r
    r.json = Json_Parse(body)
    r.ok = type(r.json) = "roAssociativeArray"
    return r
end function

function Cal_AddonMeta(t as object, field as string) as dynamic
    urls = []
    for each entry in m.top.manifests
        if urls.Count() < 3 and Addon_Supports(entry.manifest, "meta", t.kind, t.id) then urls.Push(Addon_ResourceUrl(entry.base, "meta", t.kind, t.id))
    end for
    if Left(t.id, 2) = "tt" then urls.Push(Addon_ResourceUrl("https://v3-cinemeta.strem.io", "meta", t.kind, t.id))
    answered = false
    used = {}
    for each url in urls
        if not used.DoesExist(url)
            used[url] = true
            r = Cal_Get(url)
            if r.ok then answered = true
            if r.ok and r.json <> invalid and type(r.json.meta) = "roAssociativeArray"
                v = r.json.meta[field]
                if (type(v) = "roArray" and v.Count() > 0) or Str_Of(v) <> "" then return { ok: true, meta: r.json.meta }
            end if
        end if
    end for
    return { ok: answered, meta: invalid }
end function

' TMDB's id for a title, and whether TMDB answered.
function Cal_TmdbId(t as object) as object
    if LCase(Left(t.id, 5)) = "tmdb:" then return { ok: true, id: Mid(t.id, 6).Split(":")[0] }
    if Left(t.id, 2) <> "tt" then return { ok: true, id: "" }
    r = Cal_Get("https://api.themoviedb.org/3/find/" + t.id + "?external_source=imdb_id&api_key=" + m.key)
    if r.json = invalid then return { ok: r.ok, id: "" }
    list = r.json.tv_results
    if t.kind = "movie" then list = r.json.movie_results
    if type(list) = "roArray" and list.Count() > 0 then return { ok: true, id: Str_Any(list[0].id) }
    return { ok: true, id: "" }
end function

function Cal_Show(t as object, now as integer) as dynamic
    r = Cal_AddonMeta(t, "videos")
    found = { eps: [], last: 0, any: false }
    got = { eps: [] }
    if r.meta <> invalid
        found = Cal_Episodes(r.meta.videos, now, m.keep)
        got = { eps: found.eps, last: found.last, name: Str_Of(r.meta.name) }
        if Str_Of(t.poster) = "" then got.poster = Str_Of(r.meta.poster)
        if LCase(Left(t.id, 5)) = "tmdb:" then got.imdb = Addon_ImdbId(r.meta)
    end if
    r.meta = invalid
    ' TMDB fills in for the addons, and has the names in the metadata language.
    if m.key = "" or (found.any and (found.eps.Count() = 0 or LCase(Left(m.lang, 2)) = "en"))
        if not r.ok then return invalid
        return got
    end if
    ids = Cal_TmdbId(t)
    if ids.id = ""
        if not r.ok and not ids.ok then return invalid
        return got
    end if
    base = "https://api.themoviedb.org/3/tv/" + ids.id
    q = "api_key=" + m.key + "&language=" + m.lang
    d = Cal_Get(base + "?" + q + "&append_to_response=external_ids")
    if d.json = invalid
        if r.ok or d.ok then return got
        return invalid
    end if
    if Str_Of(d.json.name) <> "" then got.name = d.json.name
    if type(d.json.external_ids) = "roAssociativeArray" and Left(Str_Of(d.json.external_ids.imdb_id), 2) = "tt" then got.imdb = d.json.external_ids.imdb_id
    if Str_Of(t.poster) = "" and Str_Of(d.json.poster_path) <> "" then got.poster = "https://image.tmdb.org/t/p/w154" + d.json.poster_path
    if ToInt(got.last, 0) = 0
        w = Cal_When(Str_Of(d.json.last_air_date))
        if w <> invalid then got.last = w.d * 86400
    end if
    nextEp = d.json.next_episode_to_air
    if type(nextEp) <> "roAssociativeArray" then nextEp = d.json.last_episode_to_air
    if type(nextEp) <> "roAssociativeArray" then return got
    season = Cal_Get(base + "/season/" + ToInt(nextEp.season_number, 1).ToStr() + "?" + q)
    if season.json = invalid or type(season.json.episodes) <> "roArray" then return got
    list = []
    for each e in season.json.episodes
        if type(e) = "roAssociativeArray" then list.Push({ season: e.season_number, episode: e.episode_number, name: e.name, released: e.air_date })
    end for
    more = Cal_Episodes(list, now, m.keep)
    ' The addon's times are kept: TMDB only has the day.
    for each e in more.eps
        same = invalid
        for each x in got.eps
            if x.s = e.s and x.e = e.e then same = x
        end for
        if same <> invalid
            if e.n <> "" and not Str_HasForeign(e.n) then same.n = e.n
        else if not found.any
            got.eps.Push(e)
        end if
    end for
    return got
end function

function Cal_Movie(t as object) as dynamic
    ok = false
    if m.key <> ""
        ids = Cal_TmdbId(t)
        ok = ids.ok
        if ids.id <> ""
            d = Cal_Get("https://api.themoviedb.org/3/movie/" + ids.id + "?api_key=" + m.key + "&language=" + m.lang + "&append_to_response=release_dates")
            ok = d.ok
            if d.json <> invalid
                results = invalid
                if type(d.json.release_dates) = "roAssociativeArray" then results = d.json.release_dates.results
                got = { eps: Cal_MovieDates(results, CreateObject("roDeviceInfo").GetUserCountryCode(), Str_Of(d.json.release_date)), name: Str_Of(d.json.title), imdb: Str_Of(d.json.imdb_id) }
                if Str_Of(t.poster) = "" and Str_Of(d.json.poster_path) <> "" then got.poster = "https://image.tmdb.org/t/p/w154" + d.json.poster_path
                return got
            end if
        end if
    end if
    r = Cal_AddonMeta(t, "released")
    if r.meta = invalid
        if ok or r.ok then return { eps: [] }
        return invalid
    end if
    w = Cal_When(Left(Str_Of(r.meta.released), 10))
    got = { eps: [], name: Str_Of(r.meta.name) }
    if w <> invalid then got.eps.Push({ g: "r", a: 0, d: w.d })
    return got
end function
