sub Opt_Open()
    items = []
    values = []
    focus = 0
    if Bool_Of(m.top.info.replay, false)
        items = [{ id: "0", label: L("Reproducir de nuevo") }, { id: "1", label: L("Recargar video") }]
        values = ["replay", "reload"]
    else if m.top.speedAvailable
        for each rate in Opt_Rates()
            checked = rate = m.top.speedRate
            if checked then focus = items.Count()
            items.Push({ id: items.Count().ToStr(), label: rate + "×", checked: checked })
            values.Push(rate)
        end for
    end if
    if items.Count() = 0 then return
    title = L("Velocidad de reproducción")
    if Bool_Of(m.top.info.replay, false) then title = L("Opciones de video")
    openPanel("playOptions", title, items, values, focus)
end sub

sub Opt_Choose(value as string)
    if value = m.top.speedRate then return
    m.userAudio = Str_Of(m.video.currentAudioTrack)
    m.audioFixes = 0
    if m.userAudio <> "" then m.audioApplied = true
    ' Freeze the current caption choice (including Off), not just a preference.
    m.nativeTrack = ""
    if m.video.globalCaptionMode = "On" and Ex_SubActive() = "" then m.nativeTrack = Str_Of(m.video.subtitleTrack)
    m.userSubChosen = true
    m.captionApplied = false
    m.optCaptionRestore = true
    m.optPause = value <> "replay" and m.video.state = "paused"
    at = Opt_RestartAt(value, settledPosition(), m.seekTarget)
    m.seekTarget = -1
    m.seekTimer.control = "stop"
    m.applied = -1
    m.top.event = { type: "playOption", value: value, position: at }
end sub

sub Opt_OnPlaying()
    if not Bool_Of(m.optCaptionRestore, false) then return
    m.optCaptionRestore = false
    if m.userAudio <> "" and m.userAudio <> m.video.currentAudioTrack then m.video.audioTrack = m.userAudio
    if Str_Of(m.nativeTrack) = "" then Ex_CaptionMode("Off")
    if Bool_Of(m.optPause, false) then m.video.control = "pause"
    m.optPause = false
end sub

sub Opt_OnAvailable()
    if m.top.info <> invalid then buildButtons(Bool_Of(m.top.info.isSeries, false))
end sub

sub Opt_EndStyleReset(reset as boolean)
    if reset
        m.subStyleLocal = Opt_StyleLocal({})
        Ex_StyleSubs()
        m.top.event = { type: "subStyleReset" }
    end if
    m.panel.visible = false
    m.panel.setFocus(false)
    openSubs(Str_Of(m.resetStyleLang), 2)
end sub
