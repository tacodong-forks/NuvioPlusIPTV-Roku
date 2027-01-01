' Adding a Stalker portal in the settings, and replays from one, in the main scene.

sub Stalker_AddRow(rows as object)
    rows.Push(Set_Row("liveAdd:stalker", L("Portal Stalker"), L("Dirección del portal y dirección MAC de tu proveedor. La guía se carga sola."), ""))
end sub

' ---- Replays ----

' True if the program is a portal's: a task makes its link, then it plays.
function Stalker_ReplayOpen(chan as object, pr as object) as boolean
    info = Catch_Unpack(Str_Of(chan.cu), Str_Of(chan.url))
    if info = invalid or info.kind <> "stalker" then return false
    Toast_Show(L("Abriendo el video..."))
    if m.stalkerReplay <> invalid then m.stalkerReplay.unobserveField("result")
    m.stalkerReplayFor = { chan: chan, pr: pr, days: info.days, page: m.page }
    m.stalkerReplay = CreateObject("roSGNode", "IptvTask")
    m.stalkerReplay.mode = "stalker"
    m.stalkerReplay.params = { what: "replay", url: info.url, a: ToInt(pr.a, 0), replay: Str_Of(pr.r), shift: ToInt(chan.shift, 0) }
    m.stalkerReplay.observeField("result", "onStalkerReplay")
    m.stalkerReplay.control = "RUN"
    return true
end function

sub onStalkerReplay(event as object)
    m.lastAct = "onStalkerReplay"
    task = event.getRoSGNode()
    if m.stalkerReplay = invalid or not task.isSameNode(m.stalkerReplay) then return
    m.stalkerReplay = invalid
    r = task.result
    f = m.stalkerReplayFor
    if r = invalid or m.page <> f.page or overlayOpen() or m.player.visible then return
    if not Bool_Of(r.ok, false)
        Toast_Show(Str_Of(r.text))
        return
    end if
    chan = {}
    chan.Append(f.chan)
    chan.cu = Catch_Pack("stalkerlink", f.days, r.url, 0, r.url)
    Catch_Play(chan, f.pr, invalid)
end sub
