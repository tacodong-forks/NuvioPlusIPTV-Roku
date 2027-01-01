' Catch-up goes on with the channel's next program when a past one ends, and
' with the live channel once it has caught up. What was played is in
' m.ctx.catchAt: the channel, the program, and edge, the time it plays up to.

function CatchNext_On() as boolean
    return m.ctx <> invalid and type(m.ctx.catchAt) = "roAssociativeArray"
end function

' How far the archive has been watched when a replay from a to b ends.
' edge is what was expected, length what the player says, 0 if unknown.
function CatchNext_Edge(a as integer, b as integer, edge as integer, length as integer, now as integer) as integer
    out = edge
    if length > 0 and a + length > out then out = a + length
    if out > b then out = b
    if out > now then out = now
    return out
end function

' What comes after edge: { live: true }, a program { a, b, t }, or invalid.
' A program that is still on is played in parts, as far as it has aired.
function CatchNext_Pick(list as dynamic, info as dynamic, edge as integer, now as integer) as dynamic
    if edge >= now - 120 then return { live: true }
    if type(list) <> "roArray" then return invalid
    for each pr in list
        if pr.b > edge + 60 and pr.b > pr.a
            if pr.a - edge > 3600 or not Catch_Can(info, pr.a, now) then return invalid
            a = pr.a
            if a < edge - 60 then a = edge
            return { a: a, b: pr.b, t: pr.t }
        end if
    end for
    return invalid
end function

' From Catch_Play, once m.ctx is set. Returns where to start.
function CatchNext_Begin(chan as object, pr as object, offset as dynamic, id as string, now as integer) as integer
    goesOn = Bool_Of(m.catchGoesOn, false)
    m.catchGoesOn = false
    a = ToInt(pr.a, 0)
    b = ToInt(pr.b, 0)
    edge = b
    if edge > now then edge = now
    m.ctx.catchAt = { chan: chan, a: a, b: b, edge: edge, offset: offset, stopped: false }
    if not goesOn
        m.autoCount = 0
        m.sleepAtEnd = false
    end if
    if m.catchNextTimer = invalid
        m.catchNextTimer = CreateObject("roSGNode", "Timer")
        m.catchNextTimer.duration = 20
        m.catchNextTimer.repeat = false
        m.catchNextTimer.observeField("fire", "onCatchNextTimer")
    end if
    m.catchNextTimer.control = "stop"
    m.catchNextTimer.control = "start"
    if goesOn then return 0
    m.catchNextList = invalid
    return Cloud_Spot(id)
end function

' The list of programs is asked for once the replay is on its way.
sub onCatchNextTimer()
    m.lastAct = "onCatchNextTimer"
    if not CatchNext_On() or not m.player.visible then return
    c = m.ctx.catchAt
    list = m.catchNextList
    if type(list) = "roArray" and list.Count() > 0 and list[list.Count() - 1].a > c.b then return
    m.catchNextTask = CreateObject("roSGNode", "IptvTask")
    m.catchNextTask.mode = "history"
    m.catchNextTask.params = { channelKey: c.chan.key, cu: c.chan.cu, url: c.chan.url, id: c.chan.id, shift: c.chan.shift, after: c.a }
    m.catchNextTask.observeField("result", "onCatchNextList")
    m.catchNextTask.control = "RUN"
end sub

sub onCatchNextList(event as object)
    m.lastAct = "onCatchNextList"
    task = event.getRoSGNode()
    if m.catchNextTask = invalid or not task.isSameNode(m.catchNextTask) then return
    m.catchNextTask = invalid
    r = task.result
    if r = invalid or not CatchNext_On() then return
    m.catchNextList = r.list
    if r.offset <> invalid then m.ctx.catchAt.offset = r.offset
    m.player.nextInfo = CatchNext_Info()
end sub

function CatchNext_Now() as dynamic
    c = m.ctx.catchAt
    if c.stopped or Bool_Of(m.sleepAtEnd, false) then return invalid
    now = CreateObject("roDateTime").AsSeconds()
    length = Int(Play_Dur())
    if length <= 0 then length = Int(Play_Pos())
    return CatchNext_Pick(m.catchNextList, Catch_Unpack(Str_Of(c.chan.cu), Str_Of(c.chan.url)), CatchNext_Edge(c.a, c.b, c.edge, length, now), now)
end function

' The player's "next" card. Empty: nothing follows.
function CatchNext_Info() as object
    nxt = CatchNext_Now()
    if nxt = invalid then return {}
    out = { kicker: L("Siguiente programa"), hint: L("Atrás: parar aquí"), last: 11, waitForEnd: true, thumb: Str_Of(m.ctx.catchAt.chan.logo) }
    if Bool_Of(nxt.live, false)
        out.code = L("EN VIVO")
        out.title = Str_Of(m.ctx.catchAt.chan.name)
    else
        out.code = Live_ClockAt(nxt.a)
        out.title = Str_Of(nxt.t)
    end if
    return out
end function

function CatchNext_Go() as boolean
    nxt = CatchNext_Now()
    if nxt = invalid then return false
    c = m.ctx.catchAt
    if Bool_Of(nxt.live, false)
        CatchNext_Live(c.chan)
        return true
    end if
    saveProgress()
    m.catchGoesOn = true
    Catch_Play(c.chan, nxt, c.offset)
    m.catchGoesOn = false
    return true
end function

sub CatchNext_Live(chan as object)
    closePlayer(true)
    if m.livePage = invalid then return
    if m.page = "sports"
        m.sportsBack = true
        m.area = "page"
        showPage("live")
    end if
    if m.page <> "live" then return
    Toast_Show(L("El programa siguiente está en vivo."))
    m.livePage.command = { action: "play", key: Str_Of(chan.key) }
end sub

' Player events a replay handles itself. True: nothing else to do.
function CatchNext_Event(kind as string, ev as object) as boolean
    if kind = "sleep"
        Sleep_Open(0)
        return true
    end if
    if not CatchNext_On() then return false
    if kind = "nextStop"
        m.ctx.catchAt.stopped = true
        return true
    else if kind = "prefetchNext"
        ' What follows may have changed since the list came in.
        m.player.nextInfo = CatchNext_Info()
        return true
    else if kind = "stillYes"
        m.autoCount = 0
        if not CatchNext_Go() then closePlayer(true)
        return true
    else if kind = "finished"
        c = m.ctx.catchAt
        length = ToInt(ev.duration, 0)
        if length <= 0 then length = c.edge - c.a
        if not playbackEnded(ToInt(ev.position, 0), length) then return false
        if Bool_Of(m.sleepAtEnd, false)
            Sleep_Fire()
        else if CatchNext_Now() <> invalid and Bool_Of(St_Pref("autoNext"), true)
            Next_Auto()
        else
            closePlayer(true)
        end if
        return true
    end if
    return false
end function
