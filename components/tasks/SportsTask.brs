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
    failed = 0
    waiting = {}
    port = CreateObject("roMessagePort")
    todo = 0
    many = 4
    if App_Lite() then many = 2
    while todo < p.leagues.Count() or waiting.Count() > 0
        while todo < p.leagues.Count() and waiting.Count() < many
            lg = Sp_League(p.leagues[todo])
            todo = todo + 1
            if lg <> invalid
                t = Http_Transfer(Sp_Url(lg, p.day), port)
                if t.AsyncGetToString() then waiting[t.GetIdentity().ToStr()] = { t: t, lg: lg } else failed = failed + 1
            end if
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
                if type(body) = "roAssociativeArray" and type(body.events) = "roArray"
                    for each raw in body.events
                        ev = Sp_Event(job.lg, raw, now)
                        if ev <> invalid and ((ev.a >= p.day and ev.a < p.day + 86400) or (ev.state = "live" and p.day <= now and now < p.day + 86400)) then events.Push(ev)
                    end for
                else
                    failed = failed + 1
                end if
                body = invalid
            end if
        end if
    end while
    events = Sp_Sort(events, p.leagues)
    Dbg_Log("sports scores " + events.Count().ToStr() + " failed=" + failed.ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { kind: "scores", day: p.day, events: events, failed: failed }
    if not Bool_Of(p.match, false) or events.Count() = 0 then return
    clock.Mark()
    prefs = Iptv_Prefs()
    lang = LCase(Left(Str_Of(CreateObject("roDeviceInfo").GetCurrentLocale()), 2))
    found = Sp_MatchAll({ events: events, rows: ReadAsciiFile("cachefs:/iptv_rows_" + Iptv_Pid() + ".txt"), guideDir: Iptv_EpgDir(), shift: ToInt(prefs.epgShift, 0) * 60, now: now, hidden: Iptv_Store("Hidden"), hiddenGroups: Iptv_Store("HiddenGroups"), locks: Iptv_Store("Locks"), names: Iptv_Store("Names"), region: Sp_Region(), language: lang })
    Dbg_Log("sports channels " + found.Count().ToStr() + " " + clock.TotalMilliseconds().ToStr() + "ms" + Dbg_Mem())
    m.top.result = { kind: "channels", day: p.day, found: found }
end sub
