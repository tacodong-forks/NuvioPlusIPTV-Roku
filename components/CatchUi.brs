' Catch-up menus and playback, in the main scene.

function Catch_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler = "liveOpts" and choice = "restart"
        Live_FocusBack()
        Catch_Start(data.catchup, data.prog)
        return true
    else if handler = "liveOpts" and choice = "past"
        Live_FocusBack()
        Toast_Show(L("Buscando programas anteriores..."))
        Catch_Ask(data.catchup, invalid)
        return true
    else if handler = "catchDays"
        if Left(choice, 2) = "d:" then Catch_ProgramSheet(Mid(choice, 3)) else Live_FocusBack()
        return true
    else if handler = "catchPrograms"
        if choice = "days" or choice = "__back__"
            Catch_DaySheet()
        else if Left(choice, 2) = "p:" and m.catchList <> invalid
            pr = m.catchList[Mid(choice, 3).ToInt()]
            Live_FocusBack()
            if pr <> invalid then Catch_Play(m.catchFor, pr, m.catchOffset)
        else
            Live_FocusBack()
        end if
        return true
    end if
    return false
end function

' Xtream replays are asked for in the provider's own time, so that comes first.
sub Catch_Start(chan as dynamic, pr as dynamic)
    if type(chan) <> "roAssociativeArray" or type(pr) <> "roAssociativeArray" then return
    info = Catch_Unpack(Str_Of(chan.cu), Str_Of(chan.url))
    if info = invalid then return
    if Catch_Xtream(info.url) = invalid
        Catch_Play(chan, pr, invalid)
        return
    end if
    Toast_Show(L("Abriendo el video..."))
    Catch_Ask(chan, pr)
end sub

sub Catch_Ask(chan as dynamic, pr as dynamic)
    if type(chan) <> "roAssociativeArray" then return
    if m.catchTask <> invalid then m.catchTask.unobserveField("result")
    m.catchFor = chan
    m.catchProg = pr
    m.catchTask = CreateObject("roSGNode", "IptvTask")
    m.catchTask.mode = "history"
    m.catchTask.params = { channelKey: chan.key, cu: chan.cu, url: chan.url, id: chan.id, shift: chan.shift, offsetOnly: pr <> invalid }
    m.catchTask.observeField("result", "onCatchHistory")
    m.catchTask.control = "RUN"
end sub

sub onCatchHistory(event as object)
    m.lastAct = "onCatchHistory"
    task = event.getRoSGNode()
    if m.catchTask = invalid or not task.isSameNode(m.catchTask) then return
    m.catchTask = invalid
    r = task.result
    if r = invalid or (m.page <> "live" and m.page <> "sports") or overlayOpen() or m.player.visible then return
    m.catchOffset = r.offset
    if m.catchProg <> invalid
        Catch_Play(m.catchFor, m.catchProg, r.offset)
        return
    end if
    m.catchList = r.list
    if type(m.catchList) <> "roArray" or m.catchList.Count() = 0
        Toast_Show(L("No hay programas anteriores para este canal."))
        return
    end if
    Catch_DaySheet()
end sub

function Catch_DayKey(t as integer) as string
    return Catch_Time("Y-m-d", t, invalid)
end function

function Catch_DayName(day as string) as string
    now = CreateObject("roDateTime").AsSeconds()
    if day = Catch_DayKey(now) then return L("Hoy")
    if day = Catch_DayKey(now - 86400) then return L("Ayer")
    return Fmt_Date(day)
end function

sub Catch_DaySheet()
    items = []
    last = ""
    for i = m.catchList.Count() - 1 to 0 step -1
        day = Catch_DayKey(m.catchList[i].a)
        if day <> last then items.Push({ id: "d:" + day, label: Catch_DayName(day) })
        last = day
    end for
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: Str_Of(m.catchFor.name), subtitle: L("Programas anteriores"), items: items }, "catchDays", {})
end sub

sub Catch_ProgramSheet(day as string)
    items = []
    for i = m.catchList.Count() - 1 to 0 step -1
        pr = m.catchList[i]
        if Catch_DayKey(pr.a) = day then items.Push({ id: "p:" + i.ToStr(), label: Live_ClockAt(pr.a) + "   " + Str_Of(pr.t) })
    end for
    items.Push({ id: "days", label: L("Volver") })
    Sheet_Open({ title: Str_Of(m.catchFor.name), subtitle: Catch_DayName(day), items: items, leftAction: "back" }, "catchPrograms", {})
end sub

' Plays like a cloud file: with pause and seeking, its own resume point, and
' kept out of Continue Watching, Trakt and Simkl.
sub Catch_Play(chan as object, pr as object, offset as dynamic)
    if Stalker_ReplayOpen(chan, pr) then return
    now = CreateObject("roDateTime").AsSeconds()
    info = Catch_Unpack(Str_Of(chan.cu), Str_Of(chan.url))
    if info = invalid then return
    cut = Instr(1, Str_Of(chan.key), ":")
    lst = invalid
    if cut > 1 then lst = Source_Get(Left(chan.key, cut - 1))
    mode = ""
    ua = "VLC/3.0.20 LibVLC/3.0.20"
    if lst <> invalid
        info.fix = info.fix + ToInt(lst.catchShift, 0) * 60
        if lst.catchOffset <> invalid then offset = ToInt(lst.catchOffset, 0) * 60
        mode = Str_Of(lst.replayFormat)
        if Str_Of(lst.userAgent) <> "" then ua = lst.userAgent
    end if
    attempts = Source_Attempts(Catch_ReplayFormat(Catch_Attempts(info, ToInt(pr.a, 0), ToInt(pr.b, 0), now, offset, Bool_Of(Iptv_Prefs().watchCatchHls, true)), mode))
    if attempts.Count() = 0
        Toast_Show(L("No se pudo reproducir"))
        return
    end if
    m.livePage.command = { action: "stop" }
    title = Str_Of(pr.t)
    if title = "" then title = Str_Of(chan.name)
    day = Catch_DayName(Catch_DayKey(ToInt(pr.a, 0)))
    line = Str_Of(chan.name) + "  ·  " + day + "  ·  " + Live_ClockAt(ToInt(pr.a, 0))
    id = "catchup:" + Str_Of(chan.key) + ":" + ToInt(pr.a, 0).ToStr()
    if m.personStack.Count() > 0 then closeDetails(false)
    m.ctx = {
        kind: "movie"
        metaId: id
        videoId: id
        videoIds: []
        title: title
        poster: ""
        background: ""
        logo: ""
        description: ""
        rating: ""
        metaLine: line
        episodeLabel: ""
        fromStart: false
        imdb: ""
        meta: invalid
        metaReady: true
        seasons: []
        subs: []
        pool: []
        bingePrefer: ""
        originalLang: ""
        nextAuto: false
        cloud: true
        direct: true
        streams: [{ url: attempts[0].url, attempts: attempts, name: Str_Of(chan.name), desc: title, addon: Str_Of(chan.name), filename: "", headers: ["User-Agent: " + ua] }]
    }
    playStream(0, CatchNext_Begin(chan, pr, offset, id, now))
end sub
