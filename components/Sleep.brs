' Sleep timer: stops what is playing and leaves the player. Kept in memory
' only, so it is off again when the app starts.

function Sleep_Minutes() as object
    return [15, 30, 45, 60, 90, 120]
end function

' ends: when the current program ends, or 0 if the guide doesn't know.
sub Sleep_Open(ends as integer)
    cur = ""
    if m.sleep <> invalid then cur = m.sleep.id
    if Bool_Of(m.sleepAtEnd, false) then cur = "end"
    line = L("Detener la reproducción después de")
    if m.sleep <> invalid then line = L("Quedan {n} min").Replace("{n}", Int((Sleep_Left() + 59) / 60).ToStr())
    items = [{ id: "off", label: L("Desactivado"), checked: cur = "" }]
    focus = 0
    if ends > CreateObject("roDateTime").AsSeconds()
        items.Push({ id: "end", label: L("Al terminar este programa"), badge: Live_ClockAt(ends), checked: cur = "end" })
    else if m.player.visible and CatchNext_On()
        items.Push({ id: "end", label: L("Al terminar este programa"), checked: cur = "end" })
    end if
    for each n in Sleep_Minutes()
        items.Push({ id: n.ToStr(), label: L("{n} minutos").Replace("{n}", n.ToStr()), checked: cur = n.ToStr() })
    end for
    for i = 0 to items.Count() - 1
        if items[i].checked then focus = i
    end for
    Sheet_Open({ title: L("Temporizador de apagado"), subtitle: line, items: items, focus: focus }, "sleep", { ends: ends })
end sub

function Sleep_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler = "liveOpts" and choice = "sleep"
        Sleep_Open(ToInt(data.ends, 0))
        return true
    end if
    if handler <> "sleep" then return false
    Live_FocusBack()
    if choice = "" then return true
    was = m.sleep <> invalid or Bool_Of(m.sleepAtEnd, false)
    Sleep_Clear()
    if choice = "off"
        if was then Toast_Show(L("Temporizador de apagado desactivado."))
    else if choice = "end"
        if ToInt(data.ends, 0) > 0
            Sleep_Set("end", data.ends - CreateObject("roDateTime").AsSeconds())
        else if m.player.visible and CatchNext_On()
            m.sleepAtEnd = true
        end if
        Toast_Show(L("Temporizador de apagado: {n}").Replace("{n}", L("Al terminar este programa")))
    else
        Sleep_Set(choice, choice.ToInt() * 60)
        Toast_Show(L("Temporizador de apagado: {n}").Replace("{n}", L("{n} minutos").Replace("{n}", choice)))
    end if
    if m.player.visible and CatchNext_On() then m.player.nextInfo = CatchNext_Info()
    return true
end function

sub Sleep_Set(id as string, secs as integer)
    if m.sleepTimer = invalid
        m.sleepTimer = CreateObject("roSGNode", "Timer")
        m.sleepTimer.repeat = false
        m.sleepTimer.observeField("fire", "onSleepTick")
    end if
    m.sleep = { id: id, secs: secs, clock: CreateObject("roTimespan"), hidden: false }
    Sleep_Wait()
end sub

function Sleep_Left() as integer
    if m.sleep = invalid then return 0
    return m.sleep.secs - m.sleep.clock.TotalSeconds()
end function

' Sleeps until the last minute, then counts every second.
sub Sleep_Wait()
    wait0 = Sleep_Left() - 60
    if wait0 < 1 then wait0 = 1
    m.sleepTimer.control = "stop"
    m.sleepTimer.duration = wait0
    m.sleepTimer.control = "start"
end sub

sub Sleep_Clear()
    m.sleep = invalid
    m.sleepAtEnd = false
    if m.sleepTimer <> invalid then m.sleepTimer.control = "stop"
    if m.sleepCard <> invalid then m.sleepCard.visible = false
end sub

sub onSleepTick()
    m.lastAct = "onSleepTick"
    if m.sleep = invalid then return
    left = Sleep_Left()
    if left <= 0
        Sleep_Fire()
        return
    end if
    if left <= 60 then Sleep_Warn(left)
    Sleep_Wait()
end sub

sub Sleep_Warn(left as integer)
    playing = m.player.visible or Bool_Of(m.liveWatchOn, false)
    if m.sleep.hidden or not playing
        if m.sleepCard <> invalid then m.sleepCard.visible = false
        return
    end if
    if m.sleepCard = invalid
        m.sleepCard = m.top.createChild("SleepCard")
        m.sleepCard.observeField("chosen", "onSleepChosen")
    end if
    m.sleepCard.left = left
    m.sleepCard.visible = true
    if m.sheet.visible or m.top.dialog <> invalid or m.pinPad.visible or m.partyPanel.visible then return
    if not m.sleepCard.hasFocus() then m.sleepCard.setFocus(true)
end sub

sub onSleepChosen()
    m.lastAct = "onSleepChosen"
    if m.sleep = invalid then return
    if m.sleepCard.chosen = "keep"
        Sleep_Clear()
        Toast_Show(L("Temporizador de apagado desactivado."))
    else
        m.sleep.hidden = true
        m.sleepCard.visible = false
    end if
    Live_FocusBack()
end sub

sub Sleep_Fire()
    playing = m.player.visible or Bool_Of(m.liveWatchOn, false)
    Sleep_Clear()
    if m.sheet.visible then Sheet_Close()
    if m.player.visible
        if Bool_Of(m.busy, false) then cancelBusy()
        if m.player.visible then closePlayer(true)
    end if
    if m.livePage <> invalid and m.page = "live"
        m.livePage.command = { action: "stop" }
        if not overlayOpen() then focusCurrent()
    end if
    if playing then Toast_Show(L("El temporizador detuvo la reproducción."))
end sub
