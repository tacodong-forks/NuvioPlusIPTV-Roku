sub init()
    m.video = m.top.findNode("video")
    m.top.video = m.video
    m.buffering = m.top.findNode("buffering")
    m.loadScreen = m.top.findNode("loadScreen")
    m.loadBg = m.top.findNode("loadBg")
    m.loadLogo = m.top.findNode("loadLogo")
    m.loadTitle = m.top.findNode("loadTitle")
    m.loadSpin = m.top.findNode("loadSpin")
    m.loadSpin.poster.uri = "pkg:/images/c/spinner56.png"
    m.loadSpin.poster.width = 56
    m.loadSpin.poster.height = 56
    m.loadTitle.font.size = 64
    m.loadLogo.observeField("loadStatus", "onLoadLogo")
    m.loadPct = m.top.findNode("loadPct")
    m.bufTimer = m.top.findNode("bufTimer")
    m.bufTimer.observeField("fire", "onBufTimer")
    m.holdTimer = m.top.findNode("holdTimer")
    m.holdTimer.observeField("fire", "Load_Next")
    m.loadQueue = []
    m.loadShown = ""
    m.holding = false
    m.started = false
    m.pauseScreen = m.top.findNode("pauseScreen")
    m.pauseBg = m.top.findNode("pauseBg")
    m.pauseLogo = m.top.findNode("pauseLogo")
    m.pauseTitle = m.top.findNode("pauseTitle")
    m.pauseMeta = m.top.findNode("pauseMeta")
    m.pauseDesc = m.top.findNode("pauseDesc")
    m.pauseHint = m.top.findNode("pauseHint")
    m.controls = m.top.findNode("controls")
    m.controls.observeField("visible", "onControlsShown")
    m.clock = m.top.findNode("clock")
    m.ends = m.top.findNode("ends")
    m.logo = m.top.findNode("logo")
    m.title = m.top.findNode("title")
    m.meta = m.top.findNode("meta")
    m.playBadges = m.top.findNode("playBadges")
    m.pauseBadges = m.top.findNode("pauseBadges")
    m.track = m.top.findNode("track")
    m.fill = m.top.findNode("fill")
    m.knob = m.top.findNode("knob")
    m.time = m.top.findNode("time")
    m.buttonsGroup = m.top.findNode("buttons")
    m.hint = m.top.findNode("hint")
    m.partyLabel = m.top.findNode("partyLabel")
    m.panel = m.top.findNode("panel")
    m.title.font.size = 54
    m.pauseTitle.font.size = 64
    L_Texts(["buffering", "pauseLabel", "pauseHint"])

    m.zone = "buttons"
    m.index = 0
    m.buttons = []
    m.panelKind = ""
    m.panelValues = []
    m.seekTarget = -1
    m.seekClock = CreateObject("roTimespan")
    m.seekCount = 0
    m.seekDir = 0
    m.seekLast = 0
    m.fallbackDur = 0
    m.applied = -1
    m.appliedClock = CreateObject("roTimespan")
    m.userAudio = ""
    m.audioFixes = 0
    m.resumeAt = 0
    m.resumeDone = true

    m.hideTimer = createTimer(5.0)
    m.hideTimer.observeField("fire", "onHideTimer")
    m.pauseTimer = createTimer(5.0)
    m.pauseTimer.observeField("fire", "onPauseTimer")
    m.seekTimer = createTimer(0.7)
    m.seekTimer.observeField("fire", "applySeek")
    m.clockTimer = createTimer(20.0)
    m.clockTimer.repeat = true
    m.clockTimer.observeField("fire", "updateClock")

    m.video.observeField("state", "onState")
    m.video.observeField("availableAudioTracks", "applyAudioPreference")
    m.video.observeField("bufferingStatus", "onBufferStatus")
    m.video.observeField("currentAudioTrack", "onAudioChanged")
    m.video.observeField("availableSubtitleTracks", "applySubtitlePreference")
    m.audioApplied = false
    m.subsApplied = false
    m.subsMatchedPref = false
    m.subsMatchedPrimary = false
    m.pinnedSubUrl = ""
    m.userSubChosen = false
    m.video.observeField("focusedChild", "onVideoFocus")
    m.video.observeField("position", "onPosition")
    m.panel.observeField("chosen", "onPanelChosen")
    m.panel.observeField("closed", "onPanelClosed")
    m.top.observeField("focusedChild", "onTopFocus")
    m.logo.observeField("loadStatus", "onLogoStatus")
    m.pauseLogo.observeField("loadStatus", "onPauseLogoStatus")
    Ex_Init()
end sub

function createTimer(seconds as float) as object
    t = m.top.createChild("Timer")
    t.duration = seconds
    t.repeat = false
    return t
end function

sub onActive()
    m.global.setField("uiAct", "PlayerScreen.onActive")
    if m.top.active
        m.controls.visible = false
        m.panel.visible = false
        m.pauseScreen.visible = false
        m.seekTarget = -1
        m.applied = -1
        m.clockTimer.control = "start"
        m.panel.setFocus(false)
        m.top.setFocus(true)
        Screen_Apply(m.video, Screen_Mode("player"), false)
    else
        m.hideTimer.control = "stop"
        m.pauseTimer.control = "stop"
        m.clockTimer.control = "stop"
        m.video.control = "stop"
        hideLoadScreen()
        m.exTimer.control = "stop"
        Ex_Reset()
        Ex_CaptionRestore()
    end if
end sub

sub onVideoFocus()
    m.global.setField("uiAct", "PlayerScreen.onVideoFocus")
    if m.top.active and m.video.hasFocus() and not Rails_Open() and not m.panel.visible then m.top.setFocus(true)
end sub

sub onTopFocus()
    m.global.setField("uiAct", "PlayerScreen.onTopFocus")
    if not m.top.hasFocus() then return
    if Rails_Open()
        m.rails.setFocus(true)
    else if m.panel.visible
        m.panel.setFocus(true)
    end if
end sub

sub onInfo()
    m.global.setField("uiAct", "PlayerScreen.onInfo")
    info = m.top.info
    m.exInfo = info
    if info = invalid then return
    m.optCaptionRestore = false
    m.optPause = false
    m.audioApplied = false
    m.subsApplied = false
    m.subsMatchedPref = false
    m.subsMatchedPrimary = false
    m.pinnedSubUrl = ""
    m.subsHeard = ""
    m.userSubChosen = false
    m.userAudio = ""
    m.audioFixes = 0
    m.applied = -1
    m.resumeAt = ToInt(info.resumeAt, 0)
    m.resumeDone = m.resumeAt <= 0
    m.fallbackDur = 0
    if not Bool_Of(info.isSeries, false) then m.fallbackDur = runtimeOf(Str_Of(info.metaLine))
    m.clock.visible = Bool_Of(info.clock, true)
    m.ends.visible = Bool_Of(info.clock, true)
    Cjk_Text(m.title, Str_Of(info.title))
    Cjk_Text(m.pauseTitle, Str_Of(info.title))
    Cjk_Text(m.meta, Str_Of(info.metaLine))
    Cjk_Text(m.pauseMeta, Str_Of(info.metaLine))
    Cjk_Text(m.pauseDesc, Str_Of(info.description))
    m.pauseBg.uri = Img_Sized(Str_Of(info.background), "w1280")
    m.loadBg.uri = Img_Sized(Str_Of(info.background), "w1280")
    Cjk_Text(m.loadTitle, Str_Of(info.title))
    m.loadTitle.visible = true
    m.loadLogo.visible = false
    m.loadLogo.uri = Img_Sized(Str_Of(info.logo), "w500")
    onLoadLogo()
    m.started = false
    m.loadPct.text = ""
    m.bufPct = -1
    m.loadScreen.visible = Bool_Of(info.loadOverlay, true)
    if m.loadScreen.visible then m.loadSpin.control = "start" else m.loadSpin.control = "stop"
    paintLoadText()
    logo = Str_Of(info.logo)
    m.logo.visible = false
    m.pauseLogo.visible = false
    m.title.visible = true
    m.pauseTitle.visible = true
    setLogo(logo)
    buildButtons(Bool_Of(info.isSeries, false))
    Badges_Show()
    if m.srcPanel <> invalid then m.srcPanel.visible = false
    if m.panel <> invalid then m.panel.visible = false
    if m.rails <> invalid then m.rails.visible = false
    Ex_SubSyncClose()
    Ex_SetSubPreview(false)
    Ex_OnInfo()
end sub

sub onLoadLogo()
    m.global.setField("uiAct", "PlayerScreen.onLoadLogo")
    if m.loadLogo.loadStatus = "ready" and m.loadLogo.uri <> ""
        m.loadLogo.visible = true
        m.loadTitle.visible = false
    end if
end sub

sub hideLoadScreen()
    m.started = true
    m.bufTimer.control = "stop"
    m.loadScreen.visible = false
    m.loadSpin.control = "stop"
    m.loadPct.text = ""
    m.top.loadStatus = ""
end sub

sub onBufTimer()
    m.global.setField("uiAct", "PlayerScreen.onBufTimer")
    if m.video.state <> "buffering" or not m.started or m.postBox.visible or not Bool_Of(Ex_Info("loadOverlay", true), true) then return
    m.bufPct = -1
    paintLoadText()
    m.loadScreen.visible = true
    m.loadSpin.control = "start"
end sub

sub onBufferStatus()
    m.global.setField("uiAct", "PlayerScreen.onBufferStatus")
    st = m.video.bufferingStatus
    if type(st) <> "roAssociativeArray" or not m.loadScreen.visible then return
    m.bufPct = ToInt(st.percentage, -1)
    paintLoadText()
end sub

sub onLoadStatus()
    m.global.setField("uiAct", "PlayerScreen.onLoadStatus")
    Load_Push(Str_Of(m.top.loadStatus), false)
end sub

sub onLoadNote()
    m.global.setField("uiAct", "PlayerScreen.onLoadNote")
    Load_Push(Str_Of(m.top.loadNote), true)
end sub

sub Load_Push(text as string, important as boolean)
    if text = ""
        if important then return
        m.loadQueue = []
        m.loadShown = ""
        m.holding = false
        m.holdTimer.control = "stop"
        paintLoadText()
        return
    end if
    keep = []
    for each q in m.loadQueue
        if q.important then keep.Push(q)
    end for
    if keep.Count() >= 3 then keep.Shift()
    keep.Push({ text: text, important: important })
    m.loadQueue = keep
    if not m.holding then Load_Next()
end sub

sub Load_Next()
    m.global.setField("uiAct", "PlayerScreen.Load_Next")
    if m.loadQueue.Count() = 0
        m.holding = false
        return
    end if
    q = m.loadQueue.Shift()
    m.loadShown = q.text
    m.bufPct = -1
    m.holding = true
    if q.important then m.holdTimer.duration = 3.5 else m.holdTimer.duration = 1.5
    m.holdTimer.control = "stop"
    m.holdTimer.control = "start"
    paintLoadText()
end sub

sub paintLoadText()
    m.global.setField("uiAct", "PlayerScreen.paintLoadText")
    if not m.top.loadDetails
        m.loadPct.text = ""
        return
    end if
    text = m.loadShown
    pct = ToInt(m.bufPct, -1)
    if pct >= 0 and pct < 100
        line = L("Cargando") + "  " + pct.ToStr() + "%"
        if text = "" then text = line else text = text + chr(10) + line
    end if
    m.loadPct.text = text
end sub

sub setLogo(logo as string)
    sized = Img_Sized(logo, "w500")
    m.logo.uri = sized
    m.pauseLogo.uri = sized
    onLogoStatus()
    onPauseLogoStatus()
end sub

sub onMetaPatch()
    m.global.setField("uiAct", "PlayerScreen.onMetaPatch")
    p = m.top.metaPatch
    if type(p) <> "roAssociativeArray" then return
    if Str_Of(p.metaLine) <> "" and m.meta.text = ""
        Cjk_Text(m.meta, Str_Of(p.metaLine))
        Cjk_Text(m.pauseMeta, Str_Of(p.metaLine))
        Badges_Show()
    end if
    if Str_Of(p.description) <> "" and m.pauseDesc.text = "" then Cjk_Text(m.pauseDesc, Str_Of(p.description))
    if Str_Of(p.background) <> "" and m.pauseBg.uri = ""
        m.pauseBg.uri = Img_Sized(Str_Of(p.background), "w1280")
        if not Bool_Of(m.started, false) then m.loadBg.uri = m.pauseBg.uri
    end if
    if m.fallbackDur = 0 and Str_Of(p.metaLine) <> "" and not Bool_Of(p.isSeries, false) then m.fallbackDur = runtimeOf(Str_Of(p.metaLine))
    Badges_Show()
end sub

sub Badges_Show()
    list = []
    info = m.top.info
    if type(info) = "roAssociativeArray" and type(info.badges) = "roArray"
        for each b in info.badges
            if type(b) = "roAssociativeArray" and Str_Of(b.i) <> "" then list.Push(Str_Of(b.i))
        end for
    end if
    has = list.Count() > 0
    if has
        m.top.findNode("logo").translation = [120, 656]
        m.title.translation = [120, 696]
        m.meta.translation = [120, 792]
        m.playBadges.translation = [120, 836]
        m.pauseDesc.translation = [120, 908]
        m.pauseBadges.translation = [120, 860]
        m.pauseHint.translation = [120, 1016]
    else
        m.top.findNode("logo").translation = [120, 700]
        m.title.translation = [120, 740]
        m.meta.translation = [120, 836]
        m.pauseDesc.translation = [120, 862]
        m.pauseHint.translation = [120, 980]
    end if
    Badges_Fill(m.playBadges, list, 30)
    Badges_Fill(m.pauseBadges, list, 32)
end sub

sub Badges_Fill(group as object, list as object, size as integer)
    group.removeChildrenIndex(group.getChildCount(), 0)
    x = 0
    for each uri in list
        if x > 1500 then exit for
        p = group.createChild("Poster")
        p.height = size
        p.width = size * 3
        p.loadHeight = size * 2
        p.loadDisplayMode = "scaleToFit"
        p.uri = uri
        p.translation = [x, 0]
        p.observeField("loadStatus", "onBadgeSized")
        x = x + size * 3 + 8
    end for
end sub

sub onBadgeSized()
    m.global.setField("uiAct", "PlayerScreen.onBadgeSized")
    for each g in [m.playBadges, m.pauseBadges]
        x = 0
        for i = 0 to g.getChildCount() - 1
            p = g.getChild(i)
            w = p.width
            if p.loadStatus = "ready" and p.bitmapHeight > 0 then w = Int(p.height * p.bitmapWidth / p.bitmapHeight)
            if p.loadStatus = "failed" then w = 0
            p.width = w
            p.translation = [x, 0]
            if w > 0 then x = x + w + 8
        end for
    end for
end sub

sub onLogo()
    m.global.setField("uiAct", "PlayerScreen.onLogo")
    logo = m.top.logo
    sized = Img_Sized(logo, "w500")
    if logo = "" or sized = m.logo.uri then return
    if not m.started
        m.loadLogo.uri = sized
        onLoadLogo()
    end if
    m.logo.visible = false
    m.pauseLogo.visible = false
    setLogo(logo)
end sub

sub onLogoStatus()
    m.global.setField("uiAct", "PlayerScreen.onLogoStatus")
    if m.logo.loadStatus = "ready" and m.logo.uri <> ""
        m.logo.visible = true
        m.title.visible = false
    end if
end sub

sub onPauseLogoStatus()
    m.global.setField("uiAct", "PlayerScreen.onPauseLogoStatus")
    if m.pauseLogo.loadStatus = "ready" and m.pauseLogo.uri <> ""
        m.pauseLogo.visible = true
        m.pauseTitle.visible = false
    end if
end sub

sub buildButtons(isSeries as boolean)
    m.buttonsGroup.removeChildrenIndex(m.buttonsGroup.getChildCount(), 0)
    defs = [
        { id: "play", icon: "pkg:/images/ic_pause.png", hint: L("Pausa") }
        { id: "subs", icon: "pkg:/images/ic_subs.png", hint: L("Subtítulos") }
        { id: "audio", icon: "pkg:/images/ic_audio.png", hint: "Audio" }
        { id: "sources", icon: "pkg:/images/ic_sources.png", hint: L("Fuentes") }
        { id: "screen", icon: "pkg:/images/ic_aspect.png", hint: L("Pantalla") }
        { id: "switch", icon: "pkg:/images/ic_switch.png", hint: L("Cambiar forma de abrir") }
    ]
    if isSeries
        defs.Push({ id: "next", icon: "pkg:/images/ic_next.png", hint: L("Siguiente episodio") })
        defs.Push({ id: "episodes", icon: "pkg:/images/ic_episodes.png", hint: L("Episodios") })
    end if
    if m.top.speedAvailable or Bool_Of(m.top.info.replay, false)
        hint = L("Velocidad de reproducción")
        if Bool_Of(m.top.info.replay, false) then hint = L("Opciones de video")
        defs.Push({ id: "playOptions", icon: "pkg:/images/ic_settings.png", hint: hint })
    end if
    defs.Push({ id: "sleep", icon: "pkg:/images/ic_sleep.png", hint: L("Temporizador de apagado") })
    if m.top.partyEnabled then defs.Push({ id: "party", icon: "pkg:/images/ic_party.png", hint: "Watch Party" })
    m.buttons = []
    x = 0
    for each d in defs
        g = m.buttonsGroup.createChild("Group")
        g.translation = [x, 0]
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/c/d72.png"
        bg.width = 72
        bg.height = 72
        icon = g.createChild("Poster")
        icon.uri = d.icon.Replace("/images/", "/images/s/").Replace(".png", "_36.png")
        icon.width = 36
        icon.height = 36
        icon.translation = [18, 18]
        m.buttons.Push({ id: d.id, hint: d.hint, bg: bg, icon: icon })
        x = x + 92
    end for
    m.index = 0
    paintButtons()
end sub

sub paintButtons()
    playing = m.video.state = "playing" or m.video.state = "buffering"
    for i = 0 to m.buttons.Count() - 1
        b = m.buttons[i]
        if b.id = "play"
            if playing
                b.icon.uri = "pkg:/images/s/ic_pause_36.png"
                b.hint = L("Pausa")
            else
                b.icon.uri = "pkg:/images/s/ic_play_36.png"
                b.hint = L("Continuar")
            end if
        end if
        if m.zone = "buttons" and i = m.index
            b.bg.blendColor = m.top.accent
            b.icon.blendColor = Ui_Ink(m.top.accent)
            m.hint.text = b.hint
        else
            b.bg.blendColor = "0xFFFFFF2E"
            b.icon.blendColor = "0xFFFFFFFF"
        end if
    end for
    m.knob.visible = m.zone = "bar"
    if m.zone = "bar" then m.hint.text = L("Izquierda o derecha para adelantar o regresar")
    m.fill.color = m.top.accent
end sub

sub showControls(zone as string)
    if Bool_Of(m.subBarOn, false) then Ex_SubSyncClose()
    m.zone = zone
    m.pauseScreen.visible = false
    m.controls.visible = true
    updateClock()
    updateBar()
    paintButtons()
    restartHide()
    Ex_OnControls(true)
end sub

' The Roku draws the file's own subtitles where the bar is and can't move them.
sub onControlsShown()
    if m.video <> invalid and m.video.hasField("suppressCaptions") then m.video.suppressCaptions = m.controls.visible
end sub

sub hideControls()
    m.controls.visible = false
    Ex_OnControls(false)
    m.hideTimer.control = "stop"
    if m.video.state = "paused" then restartPauseTimer()
end sub

sub restartHide()
    m.hideTimer.control = "stop"
    if m.video.state = "playing" then m.hideTimer.control = "start"
end sub

sub restartPauseTimer()
    m.pauseTimer.control = "stop"
    m.pauseTimer.control = "start"
end sub

sub onHideTimer()
    m.global.setField("uiAct", "PlayerScreen.onHideTimer")
    if not m.panel.visible and not Rails_Open() and m.video.state = "playing" then hideControls()
end sub

sub applyAudioPreference()
    m.global.setField("uiAct", "PlayerScreen.applyAudioPreference")
    if m.audioApplied then return
    info = m.top.info
    if info = invalid then return
    tracks = m.video.availableAudioTracks
    if type(tracks) <> "roArray" or tracks.Count() = 0 then return
    m.audioApplied = true
    memo = Memo_Of("audio")
    if memo <> invalid
        kept = Tracks_FindAudio(tracks, memo)
        if kept <> invalid
            if Audio_Playable(kept)
                Audio_Pick(kept)
                return
            end if
        end if
    end if
    original = Str_Of(info.originalLang)
    for each code in [Str_Of(info.audioLang), Str_Of(info.audioLang2)]
        wanted = Lang_Resolve(code, original)
        if wanted <> ""
            for each t in tracks
                if Lang_Matches(Str_Of(t.Language), wanted) and Audio_Playable(t)
                    Audio_Pick(t)
                    return
                end if
            end for
        end if
    end for
    current = invalid
    for each t in tracks
        if Str_Of(t.Track) = m.video.currentAudioTrack then current = t
    end for
    if current = invalid then current = tracks[0]
    if Audio_Playable(current) then return
    for each t in tracks
        if Audio_Playable(t)
            Audio_Pick(t)
            return
        end if
    end for
end sub

sub Audio_Pick(t as object)
    if Str_Of(t.Track) <> m.video.currentAudioTrack then m.video.audioTrack = Str_Of(t.Track)
    m.userAudio = Str_Of(t.Track)
end sub

function Audio_Codec(t as object) as string
    text = LCase(Str_Of(t.Format) + " " + Str_Of(t.Name) + " " + Str_Of(t.Description))
    if Instr(1, text, "truehd") > 0 or Instr(1, text, "mlp") > 0 then return "truehd"
    if Instr(1, text, "dts") > 0 then return "dts"
    if Instr(1, text, "eac3") > 0 or Instr(1, text, "e-ac-3") > 0 or Instr(1, text, "dd+") > 0 or Instr(1, text, "ddp") > 0 or Instr(1, text, "atmos") > 0 then return "eac3"
    if Instr(1, text, "ac3") > 0 or Instr(1, text, "ac-3") > 0 or Instr(1, text, "dolby digital") > 0 then return "ac3"
    if Instr(1, text, "flac") > 0 then return "flac"
    if Instr(1, text, "opus") > 0 then return "opus"
    if Instr(1, text, "vorbis") > 0 then return "vorbis"
    if Instr(1, text, "pcm") > 0 then return "pcm"
    return ""
end function

function Audio_Playable(t as object) as boolean
    codec = Audio_Codec(t)
    if codec = "" then return true
    if m.audioCan = invalid then m.audioCan = {}
    if not m.audioCan.DoesExist(codec)
        ok = true
        r = CreateObject("roDeviceInfo").CanDecodeAudio({ Codec: codec })
        if type(r) = "roAssociativeArray" and r.result <> invalid then ok = r.result = true
        m.audioCan[codec] = ok
    end if
    return m.audioCan[codec]
end function

sub onAudioChanged()
    m.global.setField("uiAct", "PlayerScreen.onAudioChanged")
    Subs_Again()
    if m.userAudio = "" or m.audioFixes >= 3 then return
    current = m.video.currentAudioTrack
    if current = "" or current = m.userAudio then return
    m.audioFixes = m.audioFixes + 1
    m.video.audioTrack = m.userAudio
end sub

function isForcedTrack(t as object) as boolean
    text = LCase(Str_Of(t.Description) + " " + Str_Of(t.TrackName))
    return Instr(1, text, "forced") > 0 or Instr(1, text, "forzad") > 0
end function

function currentAudioLang() as string
    tracks = m.video.availableAudioTracks
    if type(tracks) <> "roArray" then return ""
    for each t in tracks
        if Str_Of(t.Track) = m.video.currentAudioTrack then return Str_Of(t.Language)
    end for
    if tracks.Count() > 0 then return Str_Of(tracks[0].Language)
    return ""
end function

sub onResumeOverride()
    m.global.setField("uiAct", "PlayerScreen.onResumeOverride")
    ov = m.top.resumeOverride
    if type(ov) <> "roAssociativeArray" then return
    if ov.resumeAt <> invalid
        m.resumeAt = ToInt(ov.resumeAt, 0)
        m.resumeDone = m.resumeAt <= 0
    end if
    if Str_Of(ov.subUrl) <> ""
        m.pinnedSubUrl = Str_Of(ov.subUrl)
        m.subsApplied = false
    end if
end sub

sub selectSubtitle(track as string)
    Ex_SubSelect(track)
end sub

function currentActiveSubUrl() as string
    ext = Ex_SubActive()
    if ext <> "" then return ext
    if m.video <> invalid and m.video.globalCaptionMode = "On" then return Str_Of(m.video.subtitleTrack)
    return ""
end function

function Player_CollectSubs(internalTracks as dynamic, extraSubs as dynamic, info as dynamic, activeUrl as string) as object
    if type(info) <> "roAssociativeArray" then info = {}
    out = []
    byUrl = {}
    if type(extraSubs) = "roArray"
        for each entry in extraSubs
            if type(entry) = "roAssociativeArray" and Str_Of(entry.url) <> ""
                copy = invalid
                if Str_Of(entry.langKey) <> ""
                    copy = {}
                    for each ek in entry
                        copy[ek] = entry[ek]
                    end for
                    if Str_Of(copy.sourceType) = "" then copy.sourceType = "addon"
                    if Str_Of(copy.provider) = "" then copy.provider = L("Complemento")
                    if Str_Of(copy.langLabel) = "" then copy.langLabel = Lang_Name(copy.langKey)
                    if Str_Of(copy.label) = "" then copy.label = Sub_FormatLabel(copy)
                else
                    stype = Str_Of(entry.sourceType)
                    if stype = "" then stype = "addon"
                    prov = Str_Of(entry.provider)
                    if prov = "" then prov = L("Complemento")
                    copy = Sub_NormalizeTrack(entry, prov, stype)
                end if
                if copy <> invalid
                    key = Sub_UrlKey(copy.url)
                    if byUrl.DoesExist(key)
                        Sub_MergeInto(byUrl[key], copy)
                    else
                        byUrl[key] = copy
                        out.Push(copy)
                    end if
                end if
            end if
        end for
    end if
    byLabel = {}
    byLabel.SetModeCaseSensitive()
    for each item in out
        name = Str_Of(item.label).Trim()
        if type(byLabel[name]) <> "roArray" then byLabel[name] = []
        byLabel[name].Push(Sub_UrlKey(item.url))
    end for
    builtIn = []
    if type(internalTracks) = "roArray"
        for each t in internalTracks
            trackName = Str_Of(t.TrackName)
            if trackName <> ""
                key = Sub_UrlKey(trackName)
                if not byUrl.DoesExist(key)
                    ' The Roku lists the add-ons' subtitles among the file's own, under
                    ' a name of its own; the text we gave each one still matches.
                    same = byLabel[Str_Of(t.Description).Trim()]
                    if type(same) = "roArray" and same.Count() > 0 then key = same.Shift()
                end if
                if byUrl.DoesExist(key)
                    existing = byUrl[key]
                    existing.trackName = trackName
                    if isForcedTrack(t) then existing.forced = true
                    if Sub_DetectSdh(Str_Of(t.Description) + " " + Str_Of(t.Name)) then existing.sdh = true
                    existing.label = Sub_FormatLabel(existing)
                else
                    norm = Sub_NormalizeTrack(t, L("Integrado"), "internal")
                    if norm <> invalid
                        norm.trackName = trackName
                        if isForcedTrack(t) then norm.forced = true
                        byUrl[key] = norm
                        builtIn.Push(norm)
                    end if
                end if
            end if
        end for
    end if
    combined = []
    for each it in builtIn
        combined.Push(it)
    end for
    for each it in out
        combined.Push(it)
    end for
    stripSdh = Bool_Of(info.stripSdh, false)
    onlyPref = Bool_Of(info.onlyPreferred, false)
    original = Str_Of(info.originalLang)
    pref1 = Lang_Resolve(Str_Of(info.subLang), original)
    pref2 = Lang_Resolve(Str_Of(info.subLang2), original)
    filtered = []
    for each item in combined
        isActive = (activeUrl <> "" and (item.url = activeUrl or Str_Of(item.trackName) = activeUrl))
        allow = true
        if not isActive
            if stripSdh and Bool_Of(item.sdh, false) then allow = false
            if allow and onlyPref
                isUnknownInternal = (item.sourceType = "internal" and item.langKey = "und")
                if not isUnknownInternal
                    ok = false
                    if pref1 <> "" and Lang_Matches(item.langKey, pref1) then ok = true
                    if pref2 <> "" and Lang_Matches(item.langKey, pref2) then ok = true
                    if not ok then allow = false
                end if
            end if
        end if
        if allow then filtered.Push(item)
    end for
    return filtered
end function

function Player_GroupSubs(items as object, info as dynamic, activeUrl as string, audioLang as string) as object
    if type(info) <> "roAssociativeArray" then info = {}
    original = Str_Of(info.originalLang)
    pref1 = Lang_Resolve(Str_Of(info.subLang), original)
    pref2 = Lang_Resolve(Str_Of(info.subLang2), original)
    uiLang = Str_Of(info.uiLang)
    if uiLang = "" then uiLang = Lang_UiCode()
    audNorm = Lang_Norm(audioLang)
    origNorm = Lang_Norm(original)
    byLang = {}
    groups = []
    for each item in items
        lk = Str_Of(item.langKey)
        if lk = "" then lk = "und"
        if not byLang.DoesExist(lk)
            grp = {
                langKey: lk
                langLabel: Lang_Name(lk)
                tracks: []
                active: false
            }
            byLang[lk] = grp
            groups.Push(grp)
        end if
        grp = byLang[lk]
        isActive = (activeUrl <> "" and (item.url = activeUrl or Str_Of(item.trackName) = activeUrl))
        if isActive then grp.active = true
        grp.tracks.Push(item)
    end for
    for each grp in groups
        lk = grp.langKey
        rank = 500
        if lk = "und"
            rank = 900
        else
            s1 = Lang_MatchScore(lk, pref1)
            s2 = Lang_MatchScore(lk, pref2)
            if s1 >= 2
                rank = 10 + (3 - s1)
            else if grp.active
                rank = 20
            else if s1 = 1
                rank = 30
            else if s2 >= 2
                rank = 40 + (3 - s2)
            else if s2 = 1
                rank = 50
            else if (audNorm <> "" and audNorm <> "und" and Lang_Matches(lk, audNorm)) or (origNorm <> "" and origNorm <> "und" and Lang_Matches(lk, origNorm)) or (uiLang <> "" and uiLang <> "und" and Lang_Matches(lk, uiLang))
                rank = 60
            end if
        end if
        grp.rank = rank
        padRank = rank.ToStr()
        if rank < 10
            padRank = "00" + padRank
        else if rank < 100
            padRank = "0" + padRank
        end if
        grp.sortKey = padRank + "|" + LCase(grp.langLabel)
        Player_SortTracksInGroup(grp.tracks)
    end for
    for i = 1 to groups.Count() - 1
        cur = groups[i]
        j = i - 1
        while j >= 0 and groups[j].sortKey > cur.sortKey
            groups[j + 1] = groups[j]
            j = j - 1
        end while
        groups[j + 1] = cur
    end for
    return groups
end function

sub Player_SortTracksInGroup(tracks as object)
    if tracks.Count() < 2 then return
    srcOrder = { internal: 0, server: 1, stream: 2, addon: 3 }
    for i = 1 to tracks.Count() - 1
        cur = tracks[i]
        curScore = ToInt(srcOrder[Str_Of(cur.sourceType)], 3) * 10
        if Bool_Of(cur.forced, false) then curScore = curScore + 4 else if Bool_Of(cur.sdh, false) then curScore = curScore + 2
        j = i - 1
        while j >= 0
            prev = tracks[j]
            prevScore = ToInt(srcOrder[Str_Of(prev.sourceType)], 3) * 10
            if Bool_Of(prev.forced, false) then prevScore = prevScore + 4 else if Bool_Of(prev.sdh, false) then prevScore = prevScore + 2
            if prevScore > curScore
                tracks[j + 1] = prev
                j = j - 1
            else
                exit while
            end if
        end while
        tracks[j + 1] = cur
    end for
end sub

sub onExtraSubs()
    m.global.setField("uiAct", "PlayerScreen.onExtraSubs")
    if not m.top.active then return
    if not Bool_Of(m.userSubChosen, false) and not Bool_Of(m.subsMatchedPrimary, false)
        m.subsApplied = false
        applySubtitlePreference()
    end if
    if Rails_Open() and m.railsKind = "subs" then openSubs("", -1, true)
end sub

' What the viewer hears. Some files don't name it, so once the video plays the
' title's own language stands in.
function Subs_AudioLang() as string
    lang = ""
    pipes = m.top.pipeTracks
    if m.top.pipe and type(pipes) = "roArray" and m.top.pipeAudio >= 0 and m.top.pipeAudio < pipes.Count()
        lang = Str_Of(pipes[m.top.pipeAudio].lang)
    end if
    if lang = "" then lang = currentAudioLang()
    if lang <> "" and Lang_Norm(lang) <> "und" then return lang
    if m.video.state <> "playing" then return ""
    lang = Lang_Resolve(Str_Of(m.top.info.originalLang), "")
    if lang = "" then lang = "zxx"
    return lang
end function

' The audio changed or became known: forced or full subtitles may now fit.
sub Subs_Again()
    if not m.top.active or Bool_Of(m.userSubChosen, false) or Str_Of(m.pinnedSubUrl) <> "" then return
    lang = Subs_AudioLang()
    if lang = "" or (lang = Str_Of(m.subsHeard) and m.subsApplied) then return
    m.subsHeard = lang
    m.subsApplied = false
    applySubtitlePreference()
end sub

sub applySubtitlePreference()
    pt = CreateObject("roTimespan")
    applySubtitlePreference_Run()
    Perf_Log("PlayerScreen.applySubtitlePreference", pt)
end sub

sub applySubtitlePreference_Run()
    m.global.setField("uiAct", "PlayerScreen.applySubtitlePreference")
    if m.subsApplied or Bool_Of(m.userSubChosen, false) then return
    info = m.top.info
    if info = invalid then return
    allInternal = m.video.availableSubtitleTracks
    allExtra = m.top.extraSubs
    hasAny = (type(allInternal) = "roArray" and allInternal.Count() > 0) or (type(allExtra) = "roArray" and allExtra.Count() > 0)
    if not hasAny then return
    m.subsApplied = true
    items = Player_CollectSubs(allInternal, allExtra, info, currentActiveSubUrl())
    pinnedUrl = Str_Of(m.pinnedSubUrl)
    if pinnedUrl = "" and Left(Str_Of(info.subLang), 4) = "url:" then pinnedUrl = Mid(Str_Of(info.subLang), 5)
    if pinnedUrl <> ""
        for each t in items
            if t.url = pinnedUrl or Str_Of(t.trackName) = pinnedUrl
                m.subsMatchedPref = true
                m.subsMatchedPrimary = true
                selectSubtitle(t.url)
                return
            end if
        end for
    end if
    memo = Memo_Of("sub")
    if memo <> invalid
        if memo.kind = "off"
            m.userSubChosen = true
            if currentActiveSubUrl() <> "" or m.video.globalCaptionMode <> "Off" then Ex_SubSelect("")
            return
        end if
        kept = Tracks_FindSub(items, memo)
        inFile = false
        if kept <> invalid then inFile = Str_Of(kept.sourceType) = "internal"
        if memo.kind = "file" and not inFile and m.video.state <> "playing"
            ' The file's own subtitles are only known once it opens.
            m.subsApplied = false
            return
        end if
        if kept <> invalid
            m.userSubChosen = true
            if kept.url <> currentActiveSubUrl() then selectSubtitle(kept.url)
            return
        end if
    end if
    pick = Tracks_PickSub(items, info, Subs_AudioLang())
    if pick.act = "wait"
        m.subsApplied = false
        return
    end if
    m.subsMatchedPrimary = pick.primary
    m.subsMatchedPref = pick.act = "track"
    if pick.act = "off"
        if currentActiveSubUrl() <> "" or m.video.globalCaptionMode <> "Off" then Ex_SubSelect("")
    else if pick.item.url <> currentActiveSubUrl()
        selectSubtitle(pick.item.url)
    end if
end sub

' What was picked by hand before for this show or movie: "sub" or "audio".
function Memo_Of(what as string) as dynamic
    info = m.top.info
    if type(info) <> "roAssociativeArray" then return invalid
    if type(info.trackMemo) <> "roAssociativeArray" then return invalid
    if type(info.trackMemo[what]) <> "roAssociativeArray" then return invalid
    return info.trackMemo[what]
end function

sub Memo_KeepSub(url as string)
    if url = ""
        m.top.event = { type: "trackPick", what: "sub", memo: { kind: "off" } }
        return
    end if
    for each t in Player_CollectSubs(m.video.availableSubtitleTracks, m.top.extraSubs, m.top.info, url)
        if t.url = url
            m.top.event = { type: "trackPick", what: "sub", memo: Tracks_SubMemo(t) }
            return
        end if
    end for
end sub

sub onPauseTimer()
    m.global.setField("uiAct", "PlayerScreen.onPauseTimer")
    info = m.top.info
    if info <> invalid and not Bool_Of(info.pauseOverlay, true) then return
    if m.video.state = "paused" and not m.panel.visible and not Rails_Open() and not Bool_Of(m.subBarOn, false)
        m.controls.visible = false
        m.pauseScreen.visible = true
    end if
end sub

sub updateClock()
    m.global.setField("uiAct", "PlayerScreen.updateClock")
    now = CreateObject("roDateTime")
    now.ToLocalTime()
    m.clock.text = Fmt_Clock(now)
    remaining = Int(totalTime() - settledPosition())
    if totalTime() > 0 and remaining > 0
        now.FromSeconds(now.AsSeconds() + remaining)
        m.ends.text = L("Termina a las ") + Fmt_Clock(now)
    else
        m.ends.text = ""
    end if
end sub

function totalTime() as float
    if m.top.pipe and m.top.pipeDur > 0 then return m.top.pipeDur
    if m.video.duration > 0 then return m.video.duration
    if m.fallbackDur <> invalid and m.fallbackDur > 0 then return m.fallbackDur
    return 0
end function

function runtimeOf(text as string) as integer
    re = CreateObject("roRegex", "(\d+)\s*h(?:\s*(\d+)\s*m)?|(\d+)\s*(?:m\b|min)", "i")
    found = re.Match(text)
    if found.Count() = 0 then return 0
    if found.Count() > 1 and found[1] <> ""
        mins = found[1].ToInt() * 60
        if found.Count() > 2 and found[2] <> "" then mins = mins + found[2].ToInt()
        return mins * 60
    end if
    if found.Count() > 3 and found[3] <> "" then return found[3].ToInt() * 60
    return 0
end function

sub updateBar()
    duration = totalTime()
    current = settledPosition()
    if m.seekTarget >= 0 then current = m.seekTarget
    if duration > 0
        ratio = current / duration
        if ratio > 1 then ratio = 1
        if ratio < 0 then ratio = 0
        m.fill.width = Int(m.track.width * ratio)
        m.knob.translation = [120 + m.fill.width - 10, 883]
        m.time.text = Fmt_Time(Int(current)) + "  /  " + Fmt_Time(Int(duration))
    else
        m.fill.width = 0
        m.time.text = Fmt_Time(Int(current))
    end if
end sub

sub onPosition_Run()
    if m.controls.visible then updateBar()
    Ex_Tick(vPos())
end sub

sub Seek_Guard(target as integer)
    if m.seekGuard = invalid
        m.seekGuard = CreateObject("roSGNode", "Timer")
        m.seekGuard.repeat = false
        m.seekGuard.duration = 22
        m.seekGuard.observeField("fire", "onSeekGuard")
    end if
    m.seekGuardAt = target
    m.seekGuardTries = 0
    m.seekGuard.control = "stop"
    m.seekGuard.control = "start"
end sub

sub onSeekGuard()
    m.global.setField("uiAct", "PlayerScreen.onSeekGuard")
    if not m.top.visible or m.seekGuardAt = invalid then return
    state = m.video.state
    if state = "playing" or state = "paused" or state = "finished" then return
    if m.video.position >= m.seekGuardAt + 2 then return
    m.top.event = { type: "reseek", position: m.seekGuardAt }
    m.seekGuardAt = invalid
end sub

sub onState_Run()
    state = m.video.state
    if state = "playing" and not Bool_Of(m.captionApplied, false)
        m.captionApplied = true
        Ex_NativeCaptionApply()
    end if
    if state = "buffering" then m.captionApplied = false
    if (state = "playing" or state = "paused") and m.seekGuard <> invalid then m.seekGuard.control = "stop"
    m.buffering.visible = false
    if state = "buffering" and m.started and not m.loadScreen.visible then m.bufTimer.control = "start"
    if state = "playing" or state = "paused" or state = "error" or state = "finished" then hideLoadScreen()
    if state = "playing" and not m.resumeDone
        m.resumeDone = true
        if not m.top.pipe and m.video.position < m.resumeAt - 8
            m.video.seek = m.resumeAt
            m.applied = m.resumeAt
            m.appliedClock.Mark()
        end if
    end if
    if state = "playing"
        Opt_OnPlaying()
        Subs_Again()
        m.pauseScreen.visible = false
        m.pauseTimer.control = "stop"
        restartHide()
    else if state = "paused"
        restartPauseTimer()
    else if state = "finished"
        if m.postShown and m.postBox.visible
            m.top.postActive = true
        else
            m.top.event = { type: "finished", position: Int(vPos()), duration: Int(totalTime()) }
        end if
    else if state = "error"
        detail = ""
        info = m.video.errorInfo
        if type(info) = "roAssociativeArray" then detail = Str_Of(info.category) + " " + Str_Of(info.dbgmsg)
        Dbg_Log("player error " + Str_Any(m.video.errorCode) + " " + Str_Of(m.video.errorMsg) + " " + detail.Trim())
        m.top.event = { type: "error", message: m.video.errorMsg }
    end if
    if m.controls.visible then paintButtons()
    Ex_OnState(state)
end sub

sub togglePlay()
    if m.video.state = "paused"
        m.video.control = "resume"
        m.top.event = { type: "control", paused: false, position: settledPosition() }
    else if m.video.state = "playing" or m.video.state = "buffering"
        m.video.control = "pause"
        m.top.event = { type: "control", paused: true, position: settledPosition() }
    end if
end sub

function seekStep(direction as integer) as integer
    now = m.seekClock.TotalMilliseconds()
    if direction = m.seekDir and now - m.seekLast < 1200
        m.seekCount = m.seekCount + 1
    else
        m.seekCount = 0
    end if
    m.seekDir = direction
    m.seekLast = now
    stepSize = 10
    if m.seekCount >= 3 then stepSize = 30
    if m.seekCount >= 7 then stepSize = 60
    if m.seekCount >= 12 then stepSize = 120
    return stepSize * direction
end function

function vPos() as float
    if m.top.pipe then return m.video.position + m.top.pipeBase
    return m.video.position
end function

function settledPosition() as float
    here = vPos()
    if m.applied >= 0
        if Abs(here - m.applied) < 4 or m.appliedClock.TotalMilliseconds() > 20000
            m.applied = -1
        else
            return m.applied
        end if
    end if
    return here
end function

sub seekBy(delta as integer)
    base = settledPosition()
    if m.seekTarget >= 0 then base = m.seekTarget
    target = base + delta
    if target < 0 then target = 0
    total = totalTime()
    if total > 0 and target > total - 5 then target = total - 5
    m.seekTarget = target
    updateBar()
    m.seekTimer.control = "stop"
    m.seekTimer.control = "start"
end sub

sub applySeek()
    m.global.setField("uiAct", "PlayerScreen.applySeek")
    if m.seekTarget >= 0 and m.top.pipe
        target = m.seekTarget
        m.applied = target
        m.appliedClock.Mark()
        m.seekTarget = -1
        m.top.event = { type: "pipeSeek", position: Int(target) }
        return
    end if
    if m.seekTarget >= 0
        target = m.seekTarget
        m.video.seek = target
        m.applied = target
        m.appliedClock.Mark()
        m.seekTarget = -1
        if not m.top.tsSource then Seek_Guard(target)
        m.top.event = { type: "control", paused: m.video.state = "paused", position: target }
    end if
end sub

sub activate(id as string)
    if id = "play"
        togglePlay()
    else if id = "subs"
        openSubs()
    else if id = "audio"
        openAudio()
    else if id = "sources"
        openSources()
    else if id = "screen"
        openScreen()
    else if id = "playOptions"
        Opt_Open()
    else if id = "next"
        m.top.event = { type: "next" }
    else if id = "episodes"
        m.top.event = { type: "episodes", inPlayer: true }
    else if id = "sleep"
        m.top.event = { type: "sleep" }
    else if id = "party"
        m.top.event = { type: "party" }
    else if id = "switch"
        m.top.event = { type: "switch", position: Int(vPos()) }
    end if
end sub

sub openPanel(kind as string, title as string, items as object, values as object, focus as integer, subtitle = "" as string, leftAction = "close" as string, panelY = -1 as integer, compact = false as boolean)
    m.panelKind = kind
    m.panelValues = values
    if focus < 0 then focus = 0
    width = 1040
    if kind = "sources" then width = 1400
    if kind = "subSyncCue" then width = 1280
    cfg = { title: title, subtitle: subtitle, items: items, focus: focus, style: "cards", width: width, leftAction: leftAction, compact: compact, previewBottom: compact }
    if kind = "playOptions" or kind = "subStyleReset"
        cfg.side = true
        cfg.style = ""
        cfg.width = 720
    end if
    if panelY >= 0 then cfg.y = panelY
    m.panel.config = cfg
    m.panel.visible = true
    m.hideTimer.control = "stop"
    m.controls.visible = false
    m.panel.setFocus(true)
end sub

sub closePanel()
    Ex_SetSubPreview(false)
    m.panel.visible = false
    m.panel.setFocus(false)
    m.top.setFocus(true)
    showControls("buttons")
end sub

sub onPanelClosed()
    m.global.setField("uiAct", "PlayerScreen.onPanelClosed")
    if m.panel.visible and m.panelKind = "subStyleReset"
        Opt_EndStyleReset(false)
    else if m.panel.visible
        closePanel()
    end if
end sub

sub onPanelChosen()
    m.global.setField("uiAct", "PlayerScreen.onPanelChosen")
    choiceStr = Str_Of(m.panel.chosen)
    if choiceStr = "__back__"
        if m.panelKind = "subStyleReset"
            Opt_EndStyleReset(false)
        else if m.panelKind = "subSyncCue"
            m.panel.visible = false
            m.panel.setFocus(false)
            m.top.setFocus(true)
            Ex_SubSyncOpen()
        else
            closePanel()
        end if
        return
    end if
    choosePanel(ToInt(choiceStr, -1))
end sub

' The menus over the picture: TrackRails draws them, this fills them.
function Rails_Open() as boolean
    return m.rails <> invalid and m.rails.visible
end function

sub Rails_Show(data as object)
    if m.rails = invalid
        m.rails = m.top.createChild("TrackRails")
        m.rails.observeField("event", "onRails")
    end if
    m.railsKind = data.kind
    m.hideTimer.control = "stop"
    m.controls.visible = false
    m.rails.data = data
    m.rails.visible = true
    m.rails.setFocus(true)
end sub

sub Rails_Close(controls as boolean)
    if m.rails = invalid then return
    m.rails.visible = false
    m.rails.setFocus(false)
    m.top.setFocus(true)
    if controls then showControls("buttons")
end sub

sub onRails()
    m.global.setField("uiAct", "PlayerScreen.onRails")
    ev = m.rails.event
    if ev = invalid or not Rails_Open() then return
    if ev.type = "close"
        Rails_Close(true)
    else if ev.type = "play"
        togglePlay()
    else if ev.type = "timing"
        Rails_Close(false)
        Ex_SubSyncOpen()
    else if ev.type = "styleReset"
        m.resetStyleLang = Str_Of(ev.lang)
        Rails_Close(false)
        openPanel("subStyleReset", L("Restablecer el estilo de subtítulos"), [{ id: "0", label: L("Cancelar") }, { id: "1", label: L("Restablecer") }], ["cancel", "reset"], 0)
    else if ev.type = "style"
        Ex_SetSubStyleProp(ev.key, ev.value)
    else if ev.type = "off"
        m.userSubChosen = true
        Memo_KeepSub("")
        Ex_SubSelect("")
    else if ev.type = "track" and m.railsKind = "audio"
        pickAudio(Str_Of(ev.value))
        Rails_Close(true)
    else if ev.type = "track"
        m.userSubChosen = true
        value = Str_Of(ev.value)
        if Left(value, 7) = "reload:"
            url = Mid(value, 8)
            Memo_KeepSub(url)
            if Ex_UseCustom(url)
                Ex_SubSelect(url)
            else
                Rails_Close(false)
                m.top.event = { type: "subsReload", url: url, position: Int(settledPosition()) }
            end if
        else
            Memo_KeepSub(Mid(value, 7))
            Ex_SubSelect(Mid(value, 7))
        end if
    end if
end sub

sub openSubs(focusLang = "" as string, fallbackFocus = -1 as integer, refresh = false as boolean)
    activeUrl = currentActiveSubUrl()
    collected = Player_CollectSubs(m.video.availableSubtitleTracks, m.top.extraSubs, m.top.info, activeUrl)
    groups = Player_GroupSubs(collected, m.top.info, activeUrl, currentAudioLang())
    langs = [{ key: "off", title: L("Ninguno"), checked: activeUrl = "" }]
    tracks = {}
    for each grp in groups
        langs.Push({ key: grp.langKey, title: grp.langLabel, badge: grp.tracks.Count().ToStr(), checked: grp.active })
        rows = []
        seen = {}
        for each t in grp.tracks
            card = Tracks_SubCard(t, seen)
            card.checked = activeUrl <> "" and (t.url = activeUrl or Str_Of(t.trackName) = activeUrl)
            if t.sourceType = "internal" then card.value = "track:" + t.url else card.value = "reload:" + t.url
            rows.Push(card)
        end for
        tracks[grp.langKey] = rows
    end for
    style = {}
    if type(m.subStyleLocal) = "roAssociativeArray" then style.Append(m.subStyleLocal)
    zone = ""
    if fallbackFocus = 2 then zone = "style"
    Rails_Show({ kind: "subs", title: L("Subtítulos"), langs: langs, tracks: tracks, style: style, delay: Ex_DelayBadge(), lang: focusLang, zone: zone, refresh: refresh })
end sub

sub openSyncLinePicker(capturedMs as integer)
    win = Ex_SyncLineWindow(m.cues, capturedMs, ToInt(m.subDelayMs, 0))
    if win.entries.Count() = 0
        Ex_SubSyncOpen()
        return
    end if
    items = []
    values = []
    for each entry in win.entries
        items.Push({ id: values.Count().ToStr(), label: entry.label })
        values.Push("cue:" + entry.cueIdx.ToStr())
    end for
    secLabel = Fmt_Time(Int(capturedMs / 1000))
    subText = L("Capturado en {t}  ·  Elige la línea que acabas de escuchar").Replace("{t}", secLabel)
    openPanel("subSyncCue", L("Sincronizar línea"), items, values, win.focus, subText, "back")
end sub

sub openAudio()
    rows = []
    tracks = m.video.availableAudioTracks
    pipeTracks = m.top.pipeTracks
    if m.top.pipe and type(pipeTracks) = "roArray" and pipeTracks.Count() > 1
        for i = 0 to pipeTracks.Count() - 1
            card = Tracks_AudioCard({ Language: Str_Of(pipeTracks[i].lang) }, i + 1)
            card.checked = i = m.top.pipeAudio
            card.value = "pipe:" + i.ToStr()
            rows.Push(card)
        end for
    else if type(tracks) = "roArray"
        for i = 0 to tracks.Count() - 1
            t = tracks[i]
            card = Tracks_AudioCard(t, i + 1)
            card.checked = Str_Of(t.Track) = m.video.currentAudioTrack
            card.value = Str_Of(t.Track)
            rows.Push(card)
        end for
    end if
    if rows.Count() = 0 then rows.Push({ title: L("Esta fuente tiene un solo audio"), checked: true, value: "" })
    if m.top.altAudio and rows.Count() <= 1 then rows.Push({ title: L("Cargar todos los audios del enlace original"), value: "alt:" })
    Rails_Show({ kind: "audio", title: "Audio", audio: rows })
end sub

sub pickAudio(value as string)
    if Left(value, 5) = "pipe:"
        idx = Int(Val(Mid(value, 6)))
        if idx <> m.top.pipeAudio then m.top.event = { type: "pipeAudio", index: idx, position: Int(settledPosition()) }
    else if value = "alt:"
        m.top.event = { type: "altAudio", position: Int(settledPosition()) }
    else if value <> ""
        m.userAudio = value
        m.audioFixes = 0
        m.audioApplied = true
        m.video.audioTrack = value
        for each t in m.video.availableAudioTracks
            if Str_Of(t.Track) = value then m.top.event = { type: "trackPick", what: "audio", memo: Tracks_AudioMemo(t) }
        end for
    end if
end sub

sub openScreen()
    openPanel("screen", L("Pantalla"), [{ id: "0", label: L("Entendido") }], [""], 0, Screen_Hint(false))
end sub

sub onSrcPanel()
    m.global.setField("uiAct", "PlayerScreen.onSrcPanel")
    r = m.srcPanel.result
    if type(r) = "roAssociativeArray" and r.action = "reload"
        m.top.event = { type: "reloadSources" }
        return
    end if
    m.srcPanel.visible = false
    m.srcPanel.setFocus(false)
    m.top.setFocus(true)
    if type(r) = "roAssociativeArray" and r.action = "pick" and ToInt(r.index, -1) <> m.top.sourceIndex
        m.top.event = { type: "source", index: ToInt(r.index, -1), position: Int(settledPosition()) }
        return
    end if
    showControls("buttons")
end sub

sub onSourceCards()
    if m.srcPanel = invalid or not m.srcPanel.visible then return
    m.srcPanel.data = Src_Data(true)
end sub

function Src_Data(keep as boolean) as object
    info = Str_Of(m.top.info.title)
    if m.meta.text <> "" then info = m.meta.text
    return { streams: m.top.sourceCards, current: m.top.sourceIndex, info: info, showLogo: Ex_Info("addonLogo", true), top: Ex_Info("badgeTop", false), keep: keep }
end function

sub openSources()
    cards = m.top.sourceCards
    if type(cards) = "roArray" and cards.Count() > 0
        if m.srcPanel = invalid
            m.srcPanel = m.top.createChild("SourcesPanel")
            m.srcPanel.observeField("result", "onSrcPanel")
        end if
        m.controls.visible = false
        m.srcPanel.data = Src_Data(false)
        m.srcPanel.visible = true
        m.srcPanel.setFocus(true)
        return
    end if
    labels = m.top.sources
    if labels = invalid then labels = []
    items = []
    values = []
    for i = 0 to labels.Count() - 1
        items.Push({ id: i.ToStr(), label: labels[i], checked: i = m.top.sourceIndex })
        values.Push(i.ToStr())
    end for
    if items.Count() = 0
        items.Push({ id: "0", label: L("Buscando enlaces..."), checked: false })
        values.Push("")
    end if
    openPanel("sources", L("Fuentes"), items, values, m.top.sourceIndex)
end sub

sub choosePanel(index as integer)
    if not m.panel.visible then return
    if index < 0 or index >= m.panelValues.Count() then return
    value = m.panelValues[index]
    if m.panelKind = "subStyleReset"
        Opt_EndStyleReset(value = "reset")
        return
    else if m.panelKind = "playOptions"
        closePanel()
        Opt_Choose(value)
        return
    else if m.panelKind = "subSyncCue"
        if Left(value, 4) = "cue:"
            cueIdx = ToInt(Mid(value, 5), -1)
            if cueIdx >= 0 and cueIdx < m.cues.Count()
                newDelay = Ex_CalcSyncDelay(ToInt(m.syncCapturedMs, 0), m.cues[cueIdx].s)
                Ex_SetSubDelay(newDelay, true)
                m.panel.visible = false
                m.panel.setFocus(false)
                m.top.setFocus(true)
                Ex_SubSyncOpen()
                return
            end if
        end if
    else if m.panelKind = "sources"
        if value <> "" and index <> m.top.sourceIndex
            m.panel.visible = false
            m.panel.setFocus(false)
            m.top.setFocus(true)
            m.top.event = { type: "source", index: index, position: Int(settledPosition()) }
            return
        end if
    end if
    closePanel()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "PlayerScreen.onKeyEvent")
    if not press then return false
    if m.panel.visible or Rails_Open() then return true
    if m.epPanel.visible then return EpP_Key(key)
    if Ex_OverlayKey(key) then return true
    if m.pauseScreen.visible
        m.pauseScreen.visible = false
        if key = "OK" or key = "play"
            togglePlay()
            hideControls()
        else
            ' Back too: it closes this screen, not the movie.
            showControls("buttons")
            restartPauseTimer()
        end if
        return true
    end if
    if m.video.state = "paused" then restartPauseTimer()
    if key = "options" then return false
    if key = "play"
        togglePlay()
        showControls("buttons")
        return true
    else if key = "fastforward"
        seekBy(seekStep(1) * 3)
        showControls("bar")
        return true
    else if key = "rewind"
        seekBy(seekStep(-1) * 3)
        showControls("bar")
        return true
    end if
    if not m.controls.visible
        if key = "back"
            m.top.event = { type: "close" }
        else if key = "left"
            seekBy(seekStep(-1))
            showControls("bar")
        else if key = "right"
            seekBy(seekStep(1))
            showControls("bar")
        else if key = "OK"
            togglePlay()
            m.index = 0
            showControls("buttons")
        else
            m.index = 0
            showControls("buttons")
        end if
        return true
    end if
    restartHide()
    if key = "back"
        hideControls()
    else if m.zone = "bar"
        if key = "left"
            seekBy(seekStep(-1))
        else if key = "right"
            seekBy(seekStep(1))
        else if key = "down"
            m.zone = "buttons"
            paintButtons()
        else if key = "OK"
            togglePlay()
        end if
    else
        if key = "left"
            if m.index > 0 then m.index = m.index - 1
            paintButtons()
        else if key = "right"
            if m.index < m.buttons.Count() - 1 then m.index = m.index + 1
            paintButtons()
        else if key = "up"
            m.zone = "bar"
            paintButtons()
        else if key = "OK"
            activate(m.buttons[m.index].id)
            paintButtons()
        end if
    end if
    return true
end function

sub onPartyText()
    m.global.setField("uiAct", "PlayerScreen.onPartyText")
    m.partyLabel.text = m.top.partyText
    m.partyLabel.visible = m.top.partyText <> ""
end sub

sub onState()
    m.global.setField("uiAct", "PlayerScreen.onState")
    pt = CreateObject("roTimespan")
    try
        onState_Run()
    catch e
        Ex_Crash(e)
    end try
    Perf_Log("PlayerScreen.onState", pt)
end sub

sub onPosition()
    m.global.setField("uiAct", "PlayerScreen.onPosition")
    try
        onPosition_Run()
    catch e
        Ex_Crash(e)
    end try
end sub
