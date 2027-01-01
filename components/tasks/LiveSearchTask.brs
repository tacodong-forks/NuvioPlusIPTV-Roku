sub init()
    m.top.functionName = "execute"
end sub

' params: { query, limit }. Sends the channels with that name first, and then the same
' list with what each one shows now, plus the channels showing a program that matches.
sub execute()
    q = m.top.params
    clock = CreateObject("roTimespan")
    prefs = Iptv_Prefs()
    p = { query: Str_Of(q.query), limit: ToInt(q.limit, LiveSearch_Max()), rows: Iptv_RowsText(), guideDir: Iptv_EpgDir(), shift: ToInt(prefs.epgShift, 0) * 60, now: CreateObject("roDateTime").AsSeconds(), hidden: Iptv_Store("Hidden"), hiddenGroups: Iptv_Store("HiddenGroups"), locks: Iptv_Store("Locks"), names: Iptv_Store("Names") }
    p.scoped = true
    p.pin = Str_Of(prefs.pin) <> ""
    p.auto = Bool_Of(prefs.lockAdult, true)
    names = LiveSearch_Names(p)
    m.top.result = { query: p.query, names: names, programs: [], done: false }
    shows = LiveSearch_Guide(p)
    ' Together at most the limit in Live TV; the app's search has a row for each
    if q.limit = invalid then p.limit = p.limit - names.Count()
    programs = LiveSearch_Programs(p, shows, names)
    p.rows = ""
    LiveSearch_Now(names, p)
    Dbg_Log("live search " + names.Count().ToStr() + "+" + programs.Count().ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { query: p.query, names: names, programs: programs, done: true }
end sub

' What the first channels show now
sub LiveSearch_Now(list as object, p as object)
    ids = []
    reqs = []
    for each c in list
        if ids.Count() < 12 and c.e <> ""
            ids.Push(c.e)
            reqs.Push({ id: c.e, key: c.k })
        end if
    end for
    if ids.Count() = 0 then return
    guide = Iptv_Guide(ids, p.shift)
    if App_Lite()
        missing = []
        for each r in reqs
            if not guide.DoesExist(r.id) then missing.Push(r)
        end for
        if missing.Count() > 0 then guide.Append(Iptv_ShortEpg(missing, p.shift).guide)
    end if
    Marks_Guide(guide)
    for each c in list
        progs = guide[c.e]
        if type(progs) = "roArray"
            for each pr in progs
                if pr.a <= p.now and pr.b > p.now then c.show = { a: pr.a, b: pr.b, t: pr.t, live: Bool_Of(pr.live, false), isNew: Bool_Of(pr.isNew, false) }
            end for
        end if
    end for
end sub
