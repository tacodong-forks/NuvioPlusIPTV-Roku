' When a followed game is worth a reminder or a score alert. No screens or
' network here, so it can be tested.

' Games about to start, or that started a moment ago. Not those whose time isn't
' set yet (tbd).
function Sa_Due(events as object, shown as object, now as integer) as object
    out = []
    for each ev in events
        if Bool_Of(ev.tell, false) and not Bool_Of(ev.tbd, false) and ev.state <> "off" and ev.state <> "post" and not shown.DoesExist(ev.id) and now >= ev.a - 90 and now < ev.a + 600 then out.Push(ev)
    end for
    return out
end function

' Games of followed teams that should be on now.
function Sa_Watch(events as object, now as integer) as object
    out = []
    for each ev in events
        if ev.hits <> invalid and ev.hits.Count() > 0 and ev.state <> "post" and ev.state <> "off" and now >= ev.a and now < ev.a + 21600 then out.Push(ev)
    end for
    return out
end function

' How long to wait between looks: a late start is only checked now and then.
function Sa_Every(games as object) as integer
    for each ev in games
        if ev.state = "live" then return 45
    end for
    return 180
end function

' One address for each league and day: the game's own if it's the only one.
function Sa_Urls(games as object) as object
    groups = {}
    order = []
    for each ev in games
        key = ev.lg + " " + Sp_EasternDay(ev.a)
        if groups[key] = invalid
            groups[key] = []
            order.Push(key)
        end if
        groups[key].Push(ev)
    end for
    out = []
    for each key in order
        first = groups[key][0]
        if groups[key].Count() = 1
            url = Sf_Base(first.lg) + "/scoreboard/" + Mid(first.id, Len(first.lg) + 2)
        else
            url = Sf_Base(first.lg) + "/scoreboard?dates=" + Sp_EasternDay(first.a) + "&limit=1000" + Str_Of(Sp_League(first.lg).query)
        end if
        out.Push({ lg: first.lg, url: url })
    end for
    return out
end function

' In these someone scores every minute, so they are told by quarter or set.
function Sa_ByPeriod(sport as string) as boolean
    return sport = "BASKETBALL" or sport = "VOLLEYBALL" or sport = "AUSSIE_RULES" or sport = "CRICKET"
end function

' What changed between two looks at a game: "" for nothing, "final", "period",
' or "away" / "home" for the followed side that scored.
function Sa_Change(old as object, ev as object, hits as object) as string
    if ev.away = invalid or ev.home = invalid or hits.Count() = 0 then return ""
    if ev.away.score = "" or ev.home.score = "" then return ""
    if ev.state = "post"
        if old.state = "live" then return "final"
        return ""
    end if
    if ev.state <> "live" or old.state <> "live" then return ""
    if Sa_ByPeriod(ev.sport)
        if ToInt(ev.period, 0) > ToInt(old.period, 0) and ToInt(old.period, 0) > 0 then return "period"
        return ""
    end if
    for each k in hits
        if old[k] <> invalid and old[k].score <> "" and Val(ev[k].score) > Val(old[k].score) then return k
    end for
    return ""
end function

function Sa_Line(ev as object) as string
    a = ev.away
    b = ev.home
    if Sp_HomeFirst(ev.sport)
        a = ev.home
        b = ev.away
    end if
    return a.name + " " + a.score + " - " + b.score + " " + b.name
end function
