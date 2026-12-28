' Stream checks on a game's page, in the main scene, and the channels to go on
' with when one fails. The rules are in SportsProbe.brs.

function Sprobe_Known() as object
    if m.sprobeKnown = invalid then m.sprobeKnown = {}
    return m.sprobeKnown
end function

' The account of what is playing, "*" if it can't be told, or "" for nothing.
function Sprobe_Playing() as string
    if m.player.visible or m.trailerOpen then return "*"
    if m.livePage = invalid then return ""
    video = m.livePage.findNode("video")
    if video = invalid or video.content = invalid then return ""
    if video.state = "stopped" or video.state = "none" then return ""
    return Sprobe_Account(video.content.url)
end function

' Called whenever the page is drawn; does nothing if there is nothing to check.
sub Sprobe_Start()
    if m.gamePage = invalid or m.game = invalid or m.sprobeTask <> invalid then return
    if not Bool_Of(Iptv_Store("Sports").probe, false) then return
    now = CreateObject("roDateTime").AsSeconds()
    if now < ToInt(m.sprobeWait, 0) then return
    if m.game.state <> "live" and not (m.game.state = "pre" and m.game.a - now < 900) then return
    busy = Sprobe_Playing()
    if busy = "*" then return
    due = Sprobe_Due(Sports_GameList(), Sprobe_Known(), busy, now)
    if due.Count() = 0 then return
    m.sprobeTask = CreateObject("roSGNode", "SportsProbeTask")
    m.sprobeTask.params = { items: due }
    m.sprobeTask.observeField("result", "onSprobe")
    m.sprobeTask.control = "RUN"
end sub

' Lets go of the provider before something plays, and for some seconds after.
sub Sprobe_Stop(seconds as integer)
    if seconds > 0 then m.sprobeWait = CreateObject("roDateTime").AsSeconds() + seconds
    if m.sprobeTask = invalid then return
    m.sprobeTask.unobserveField("result")
    m.sprobeTask.control = "STOP"
    m.sprobeTask = invalid
end sub

sub onSprobe(event as object)
    m.lastAct = "onSprobe"
    if m.sprobeTask = invalid or not event.getRoSGNode().isSameNode(m.sprobeTask) then return
    r = event.getData()
    if Bool_Of(r.done, false)
        m.sprobeTask = invalid
        return
    end if
    known = Sprobe_Known()
    known[r.k] = { s: r.s, at: CreateObject("roDateTime").AsSeconds() }
    Sports_GameView()
end sub

' Says next to each channel what its check found. The ones that didn't answer go last.
function Sprobe_Mark(items as object, list as object) as object
    if not Bool_Of(Iptv_Store("Sports").probe, false) or m.game.state = "post" then return items
    known = Sprobe_Known()
    now = CreateObject("roDateTime").AsSeconds()
    first = []
    last = []
    for each it in items
        hit = invalid
        if Left(it.id, 2) = "c:" then hit = known[list[Mid(it.id, 3).ToInt()].k]
        if hit <> invalid and now - hit.at > 900 then hit = invalid
        if hit <> invalid and hit.s <> ""
            word = L("Funciona")
            if hit.s = "bad" then word = L("No responde")
            if it.note <> "" then it.note = it.note + "  ·  "
            it.note = it.note + word
        end if
        if hit <> invalid and hit.s = "bad" then last.Push(it) else first.Push(it)
    end for
    first.Append(last)
    return first
end function

' For a live game: the other channels, in case this one fails.
function Sprobe_Backups(game as object, list as object, key as string) as object
    if game.state <> "live" then return []
    out = []
    for each c in Sprobe_Rest(list, key, Sprobe_Known())
        out.Push({ key: c.k, row: Source_Row(c) })
    end for
    return out
end function
