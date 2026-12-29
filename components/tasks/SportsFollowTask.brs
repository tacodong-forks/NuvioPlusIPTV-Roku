sub init()
    m.top.functionName = "execute"
end sub

' params.kind: teams { lg }, people { text }, soon { follow }, scores { games }.
' The feeds are big, so only the few values needed leave this task.
sub execute()
    p = m.top.params
    clock = CreateObject("roTimespan")
    out = invalid
    try
        if p.kind = "teams"
            out = { lg: p.lg, list: Sf_Teams(p.lg) }
        else if p.kind = "people"
            out = Sf_People(p.text)
        else if p.kind = "soon"
            out = Sf_Soon(p.follow)
        else if p.kind = "scores"
            out = { events: Sf_Scores(p.games) }
        end if
    catch e
        Dbg_Log("sports follow failed " + p.kind + " " + Str_Of(e.message))
    end try
    Dbg_Log("sports follow " + p.kind + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    if out = invalid then out = { failed: true }
    out.kind = p.kind
    m.top.result = out
end sub

' A league's teams, kept for a week. Invalid if they can't be reached.
function Sf_Teams(lg as string) as dynamic
    if not Sf_AtEspn(lg) then return []
    now = CreateObject("roDateTime").AsSeconds()
    path = "cachefs:/sf_teams_" + lg.Replace("/", "_") + ".json"
    old = invalid
    if CreateObject("roFileSystem").Exists(path) then old = ParseJson(ReadAsciiFile(path))
    if type(old) <> "roAssociativeArray" or old.lg <> lg or type(old.list) <> "roArray" then old = invalid
    if old <> invalid and now - ToInt(old.at, 0) < 604800 then return old.list
    root = Http_FetchJson(Sf_Base(lg) + "/teams?limit=1000", 20000)
    if type(root) = "roAssociativeArray"
        list = Sf_ParseTeams(lg, root)
        root = invalid
        if list.Count() > 0 then WriteAsciiFile(path, FormatJson({ lg: lg, at: now, list: list }))
        return list
    end if
    if old <> invalid then return old.list
    return invalid
end function

function Sf_People(text as string) as object
    root = Http_FetchJson("https://site.web.api.espn.com/apis/search/v2?type=player&limit=20&query=" + CreateObject("roUrlTransfer").Escape(text), 15000)
    if type(root) <> "roAssociativeArray" then return { text: text, list: [], failed: true }
    return { text: text, list: Sf_ParsePeople(root) }
end function

' The next game of each followed team, and the next race or fight card of the
' followed series. Golf and tennis are left out: their feeds are very big and a
' tournament has no single start.
function Sf_Soon(f as object) as object
    now = CreateObject("roDateTime").AsSeconds()
    teams = []
    series = {}
    seen = {}
    for each t in f.teams
        if Sf_AtEspn(t.lg) and not seen.DoesExist(Sf_TeamKey(t.lg, t.id))
            seen[Sf_TeamKey(t.lg, t.id)] = true
            teams.Push({ lg: t.lg, id: t.id })
        end if
    end for
    for each id in f.leagues
        if Sf_IsEvent(id) then series[id] = true
    end for
    for each n in f.names
        lg = Str_Of(n.lg)
        if Str_Of(n.t) <> ""
            list = Sf_Teams(lg)
            if list = invalid then list = []
            for each t in list
                if t.full = n.t and not seen.DoesExist(Sf_TeamKey(lg, t.id))
                    seen[Sf_TeamKey(lg, t.id)] = true
                    teams.Push({ lg: lg, id: t.id })
                end if
            end for
        else if lg <> ""
            series[lg] = true
        end if
    end for
    out = []
    past = []
    known = {}
    whole = 0
    for each t in teams
        done = false
        ' A whole season is big: not on small Rokus, nor for very many teams.
        if not App_Lite() and not Perf_Light() and whole < 12
            whole = whole + 1
            done = Sf_Season(t, now, f, out, past, known)
        end if
        if not done
            root = Http_FetchJson(Sf_Base(t.lg) + "/teams/" + t.id, 15000)
            if type(root) = "roAssociativeArray" then Sf_Put(out, known, Sf_ParseNext(t, root, now), invalid, f)
        end if
    end for
    for each lg in series
        if Left(lg, 7) = "racing/" or Left(lg, 4) = "mma/"
            root = Http_FetchJson(Sf_Base(lg) + "/scoreboard", 20000)
            if type(root) = "roAssociativeArray" and type(root.events) = "roArray"
                for each raw in root.events
                    Sf_Put(out, known, Sp_Event(Sp_League(lg), raw, now), raw, f)
                end for
            end if
        end if
    end for
    return { events: out, past: past }
end function

' A team's last result and its next games, with the teams' colors.
function Sf_Season(t as object, now as integer, f as object, out as object, past as object, known as object) as boolean
    url = Sf_Base(t.lg) + "/teams/" + t.id + "/schedule"
    roots = [Http_FetchJson(url, 15000)]
    if Left(t.lg, 7) = "soccer/" then roots.Push(Http_FetchJson(url + "?fixture=true", 15000))
    colors = {}
    list = Sf_Teams(t.lg)
    if type(list) = "roArray"
        for each one in list
            colors[one.id] = one.color
        end for
    end if
    before = []
    after = []
    for each root in roots
        if type(root) = "roAssociativeArray" and type(root.events) = "roArray"
            for each raw in root.events
                at = Sp_IsoTime(Str_Of(raw.date))
                if at > now - 1814400 and at < now + 5184000
                    ev = Sf_ParseNext(t, { team: { nextEvent: [raw] } }, now)
                    if ev <> invalid and ev.state <> "off"
                        for each side in [ev.away, ev.home]
                            if side <> invalid and Str_Of(side.color) = "" then side.color = Str_Of(colors[Str_Of(side.id)])
                        end for
                        ev.sort = Right("0000000000" + ev.a.ToStr(), 10)
                        if ev.state = "post" then before.Push(ev) else after.Push(ev)
                    end if
                end if
            end for
        end if
    end for
    before.SortBy("sort", "r")
    after.SortBy("sort")
    for i = 0 to 2
        if i < before.Count() and not known.DoesExist(before[i].id)
            Sf_Mark(before[i], invalid, f)
            if before[i].mine
                known[before[i].id] = true
                past.Push(before[i])
            end if
        end if
    end for
    for i = 0 to 7
        if i < after.Count() then Sf_Put(out, known, after[i], invalid, f)
    end for
    return after.Count() > 0
end function

sub Sf_Put(out as object, known as object, ev as dynamic, raw as dynamic, f as object)
    if ev = invalid or ev.state = "post" or ev.state = "off" or known.DoesExist(ev.id) then return
    Sf_Mark(ev, raw, f)
    if not ev.mine then return
    known[ev.id] = true
    out.Push(ev)
end sub

' The scores of a few games, with one request for each league.
function Sf_Scores(games as object) as object
    now = CreateObject("roDateTime").AsSeconds()
    wanted = {}
    for each ev in games
        wanted[ev.id] = true
    end for
    out = []
    for each job in Sa_Urls(games)
        root = Http_FetchJson(job.url, 15000)
        if type(root) = "roAssociativeArray"
            list = root.events
            if type(list) <> "roArray" then list = [root]
            for each raw in list
                ev = invalid
                if wanted.DoesExist(job.lg + ":" + Str_Any(raw.id)) then ev = Sp_Event(Sp_League(job.lg), raw, now)
                if ev <> invalid
                    st = raw.status
                    if type(st) <> "roAssociativeArray" then st = Sf_First(raw.competitions).status
                    ev.period = 0
                    if type(st) = "roAssociativeArray" then ev.period = ToInt(st.period, 0)
                    out.Push(ev)
                end if
            end for
        end if
    end for
    return out
end function
