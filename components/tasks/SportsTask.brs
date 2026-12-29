sub init()
    m.top.functionName = "execute"
end sub

' params: { leagues, day (its start), match }. Sends the scores first and then,
' if asked, the channels for each game.
sub execute()
    p = m.top.params
    clock = CreateObject("roTimespan")
    now = CreateObject("roDateTime").AsSeconds()
    events = []
    seen = {}
    jobs = []
    for each id in Sf_With(p.leagues, p.follow, p.soon, p.day)
        lg = Sp_League(id)
        if lg <> invalid
            for each url in Smore_Urls(lg, p.day)
                jobs.Push({ lg: lg, url: url })
            end for
        end if
    end for
    failed = 0
    waiting = {}
    port = CreateObject("roMessagePort")
    todo = 0
    many = 4
    if App_Lite() then many = 2
    while todo < jobs.Count() or waiting.Count() > 0
        while todo < jobs.Count() and waiting.Count() < many
            job = jobs[todo]
            todo = todo + 1
            t = Http_Transfer(job.url, port)
            if t.AsyncGetToString() then waiting[t.GetIdentity().ToStr()] = { t: t, lg: job.lg } else failed = failed + 1
        end while
        if waiting.Count() = 0 then exit while
        msg = wait(15000, port)
        if type(msg) <> "roUrlEvent"
            for each id in waiting
                waiting[id].t.AsyncCancel()
            end for
            failed = failed + waiting.Count()
            waiting = {}
        else
            id = msg.GetSourceIdentity().ToStr()
            job = waiting[id]
            if job <> invalid
                waiting.Delete(id)
                body = invalid
                if msg.GetResponseCode() = 200 then body = ParseJson(msg.GetString())
                body = Smore_Body(job.lg, body, p.day, now)
                if type(body) = "roAssociativeArray" and type(body.events) = "roArray"
                    for each raw in body.events
                        ev = Sp_Event(job.lg, raw, now)
                        if ev <> invalid and Sf_Keep(ev, raw, p) and not seen.DoesExist(ev.id) and ((ev.a >= p.day and ev.a < p.day + 86400) or (ev.state = "live" and p.day <= now and now < p.day + 86400))
                            seen[ev.id] = true
                            events.Push(ev)
                        end if
                    end for
                else
                    failed = failed + 1
                end if
                body = invalid
            end if
        end if
    end while
    events = Sp_Sort(Smore_Rugby(events, now), p.leagues)
    Dbg_Log("sports scores " + events.Count().ToStr() + " failed=" + failed.ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { kind: "scores", day: p.day, events: events, failed: failed }
    if not Bool_Of(p.match, false) or events.Count() = 0 then return
    clock.Mark()
    rows = Source_SportsRows()
    if rows = ""
        ' The channels are still loading: nothing to look through yet.
        m.top.result = { kind: "waiting", day: p.day }
        return
    end if
    prefs = Iptv_Prefs()
    lang = LCase(Left(Str_Of(CreateObject("roDeviceInfo").GetCurrentLocale()), 2))
    q = { events: events, rows: rows, guideDir: Iptv_EpgDir(), shift: ToInt(prefs.epgShift, 0) * 60, now: now, hidden: Iptv_Store("Hidden"), hiddenGroups: Iptv_Store("HiddenGroups"), locks: Iptv_Store("Locks"), names: Iptv_Store("Names"), region: Sp_Region(), language: lang }
    found = Sfix_Apply(Sp_MatchAll(q), q, Iptv_Store("SportsFix"))
    Dbg_Log("sports channels " + found.Count().ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { kind: "channels", day: p.day, found: found }
end sub
