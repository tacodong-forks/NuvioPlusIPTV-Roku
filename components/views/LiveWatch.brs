sub Watch_Init()
    m.bgRect = m.top.findNode("bg")
    m.watchGrad = m.top.findNode("watchGrad")
    m.bar = m.top.findNode("bar")
    m.watchMsg = m.top.findNode("watchMsg")
    m.barTimer = m.top.findNode("barTimer")
    m.barTimer.observeField("fire", "onBarTimer")
    m.zapTimer = m.top.findNode("zapTimer")
    m.zapTimer.observeField("fire", "onZap")
    m.barTimer.duration = Watch_BarSecs()
    Bar_Init()
    Prof_WatchClockInit()
    m.overlay = m.top.findNode("overlay")
    m.ovList = m.top.findNode("ovList")
    m.ovCount = m.top.findNode("ovCount")
    m.ovGroup = m.top.findNode("ovGroup")
    m.ovHint = m.top.findNode("ovHint")
    m.ovRows = m.top.findNode("ovRows")
    m.ovTimer = m.top.findNode("ovTimer")
    m.ovTimer.observeField("fire", "onOvTimer")
    m.ovHint.text = L("Izquierda: grupos  ·  *: opciones")
    m.ovOpen = false
    m.ovSel = 0
    m.ovTop = 0
    m.ovN = 9
    m.ovNodes = []
    for r = 0 to m.ovN - 1
        g = m.ovRows.createChild("Group")
        g.translation = [0, r * 98]
        ring = g.createChild("Poster")
        ring.uri = "pkg:/images/card.9.png"
        ring.translation = [-4, -4]
        ring.width = 518
        ring.height = 98
        ring.blendColor = m.accent
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        bg.width = 510
        bg.height = 90
        num = Bar_Label(g, 14, 25, 20, false, "dim")
        num.width = 58
        logo = Bar_Poster(g, "", 76, 18, 54, 54)
        name = Bar_Label(g, 146, 6, 23, false, "text")
        name.width = 350
        prog = Bar_Label(g, 146, 38, 19, false, "dim")
        prog.width = 350
        track = g.createChild("Rectangle")
        track.translation = [146, 78]
        track.width = 350
        track.height = 4
        track.color = Mui_Color("track")
        fill = g.createChild("Rectangle")
        fill.translation = [146, 78]
        fill.height = 4
        fill.color = m.accent
        m.ovNodes.Push({ g: g, bg: bg, ring: ring, num: num, logo: logo, name: name, prog: prog, track: track, fill: fill })
    end for
end sub

function Watch_BarSecs() as integer
    v = ToInt(m.prefs.barSecs, 5)
    if v < 2 then v = 5
    return v
end function

sub Overlay_Show()
    if m.mode <> "watch" then return
    if not m.ovOpen
        m.ovOpen = true
        m.ovSel = Watch_PlayingPos()
    end if
    m.overlay.visible = true
    Watch_HideBar()
    Overlay_Render()
    Live_AskGuide()
    m.ovTimer.control = "stop"
    m.ovTimer.control = "start"
end sub

function Watch_PlayingPos() as integer
    if m.playingKey <> "" and Key_Has(m.playingKey)
        idx = Key_At(m.playingKey)
        viewAt = LiveView_Pos(idx)
        if viewAt >= 0 then return viewAt
    end if
    return m.sel
end function

sub Overlay_Hide()
    m.ovOpen = false
    m.overlay.visible = false
    m.ovTimer.control = "stop"
end sub

sub onOvTimer()
    m.global.setField("uiAct", "LiveScreen.onOvTimer")
    if m.zone = "groups" then return
    Overlay_Hide()
end sub

sub Overlay_Render()
    n = m.view.Count()
    if m.ovSel >= n then m.ovSel = n - 1
    if m.ovSel < 0 then m.ovSel = 0
    if m.ovSel < m.ovTop then m.ovTop = m.ovSel
    if m.ovSel > m.ovTop + m.ovN - 1 then m.ovTop = m.ovSel - m.ovN + 1
    if m.ovTop > n - m.ovN then m.ovTop = n - m.ovN
    if m.ovTop < 0 then m.ovTop = 0
    gl = ""
    if m.groups.Count() > m.groupIdx then gl = Str_Group(Str_Of(m.groups[m.groupIdx].label))
    Cjk_Text(m.ovGroup, gl)
    m.ovCount.text = n.ToStr()
    now = Live_Now()
    for r = 0 to m.ovN - 1
        node = m.ovNodes[r]
        vp = m.ovTop + r
        c = Live_Chan(vp)
        if c = invalid
            node.g.visible = false
        else
            node.g.visible = true
            node.num.text = Live_Number(vp)
            node.logo.uri = Str_Of(c.l)
            Cjk_Text(node.name, Live_Name(c))
            pr = Live_At(c, now)
            if pr <> invalid
                Cjk_Text(node.prog, Str_Of(pr.t))
                node.track.visible = true
                node.fill.visible = true
                span = pr.b - pr.a
                if span < 1 then span = 1
                node.fill.width = Int(350 * (now - pr.a) / span)
            else
                Cjk_Text(node.prog, Str_Group(Str_Of(c.g)))
                node.track.visible = false
                node.fill.visible = false
            end if
            here = vp = m.ovSel and m.zone <> "groups"
            node.ring.visible = here
            node.bg.visible = true
            if here
                node.bg.blendColor = Mui_Color("focus")
            else if c.k = m.playingKey
                node.bg.blendColor = Mui_Mix("0x0D0D0DFF", m.accent, 0.2)
            else
                node.bg.visible = false
            end if
        end if
    end for
    Overlay_Card()
end sub

function Overlay_Key(key as string) as boolean
    m.ovTimer.control = "stop"
    m.ovTimer.control = "start"
    n = m.view.Count()
    if key = "up" or key = "down"
        if n = 0 then return true
        if key = "up" then m.ovSel = m.ovSel - 1 else m.ovSel = m.ovSel + 1
        if m.ovSel < 0 then m.ovSel = n - 1
        if m.ovSel >= n then m.ovSel = 0
        Overlay_Render()
        Live_AskGuide()
    else if key = "rewind" or key = "fastforward"
        if key = "rewind" then m.ovSel = m.ovSel - m.ovN else m.ovSel = m.ovSel + m.ovN
        Overlay_Render()
        Live_AskGuide()
    else if key = "OK"
        c = Live_Chan(m.ovSel)
        if c <> invalid
            m.sel = m.ovSel
            Live_ClampTop()
            if c.k <> m.playingKey then Live_PlayChannel(c, false)
            Live_AddRecent(c.k)
            Live_AskGuide()
        end if
        if c <> invalid and Bool_Of(m.prefs.watchKeepLists, false)
            Overlay_Render()
        else
            Overlay_Hide()
            Watch_ShowBar()
        end if
    else if key = "left"
        Groups_Open()
    else if key = "right"
        Overlay_Hide()
        Watch_ShowBar()
    else if key = "back"
        Overlay_Hide()
    else if key = "options" and m.global.passStar
        m.global.passStar = false
        return false
    else if key = "options" or key = "play"
        m.top.event = Live_Options()
    end if
    return true
end function

sub Watch_Start()
    c = Live_Chan(m.sel)
    if c = invalid then return
    Order_Stop()
    m.previewTimer.control = "stop"
    m.mode = "watch"
    m.guideGroup.visible = false
    m.groupPanel.visible = false
    m.caps.visible = false
    m.watch.visible = true
    m.watchMsg.text = ""
    Screen_Apply(m.video, Screen_Mode("live"), false)
    m.barAt = invalid
    ' A preview that failed is tried again here, where backups and the message show.
    failed = Bool_Of(m.hadError, false) or m.previewHint.visible
    if c.k <> m.playingKey or m.video.content = invalid or failed
        Live_PlayChannel(c, false)
    else if m.video.hasField("mute")
        m.video.mute = false
    end if
    Live_AskGuide()
    Watch_ShowBar()
    Live_AddRecent(c.k)
    m.top.event = { action: "watch", on: true }
end sub

sub Watch_Leave()
    if m.mode <> "watch" then return
    Overlay_Hide()
    if m.groupPanel.visible
        m.groupPanel.visible = false
        m.top.event = { action: "panel", on: false }
    end if
    m.mode = "guide"
    m.zapTimer.control = "stop"
    m.barTimer.control = "stop"
    m.watch.visible = false
    m.guideGroup.visible = true
    Live_PlacePreview()
    if not Bool_Of(m.prefs.preview, true) then Live_StopVideo()
    if m.playingKey <> "" and Key_Has(m.playingKey)
        idx = Key_At(m.playingKey)
        viewAt = LiveView_Pos(idx)
        if viewAt >= 0 then m.sel = viewAt
    end if
    m.zone = "grid"
    Tabs_Show()
    Live_ClampTop()
    Live_ResetWindow()
    Live_AskGuide()
    Live_Render()
    m.top.event = { action: "watch", on: false }
end sub

function Watch_BarChan() as dynamic
    c = invalid
    if not Bool_Of(m.zapping, false) then c = Live_PlayingChan()
    if c = invalid then c = Live_Chan(m.sel)
    return c
end function

function Watch_RemindKey() as boolean
    if m.barAt = invalid then return false
    c = Watch_BarChan()
    if c = invalid then return false
    pr = Live_At(c, m.barAt)
    if pr = invalid or pr.a <= Live_Now() then return false
    m.top.event = { action: "remind", key: c.k, channel: Live_Name(c), logo: Str_Of(c.l), title: Str_Of(pr.t), a: pr.a, b: pr.b, set: m.remind.DoesExist(c.k + "|" + pr.a.ToStr()), inWatch: true }
    return true
end function

function Watch_ReplayKey() as boolean
    if m.barAt = invalid then return false
    c = Watch_BarChan()
    if c = invalid then return false
    pr = Live_At(c, m.barAt)
    if pr = invalid or pr.b > Live_Now() then return false
    return Live_Replay(c, pr)
end function

function Watch_Browse(forward as boolean) as boolean
    c = Watch_BarChan()
    if c = invalid then return false
    progs = Live_Progs(c)
    if type(progs) <> "roArray" or progs.Count() = 0 then return false
    now = Live_Now()
    at = now
    if m.barAt <> invalid then at = m.barAt
    cur = Live_At(c, at)
    target = invalid
    if forward
        edge = at
        if cur <> invalid then edge = cur.b
        target = Live_After(c, edge)
    else
        edge = at
        if cur <> invalid then edge = cur.a
        for each pr in progs
            if pr.b <= edge then target = pr
        end for
    end if
    if target <> invalid
        if target.a <= now and target.b > now then m.barAt = invalid else m.barAt = target.a
    end if
    Watch_ShowBar()
    return true
end function

sub Watch_Error(text as string)
    m.watchMsg.text = text
    Watch_ShowBar()
end sub

sub onZap()
    m.global.setField("uiAct", "LiveScreen.onZap")
    m.zapping = false
    if m.mode <> "watch" then return
    c = Live_Chan(m.sel)
    if c = invalid then return
    if c.k <> m.playingKey then Live_PlayChannel(c, false)
    Live_AddRecent(c.k)
    Live_AskGuide()
end sub

function Watch_Key(key as string) as boolean
    if m.ovOpen then return Overlay_Key(key)
    if m.full and m.bar.visible then return Bar_Key(key)
    if key = "up" or key = "down"
        n = m.view.Count()
        if n = 0 then return true
        ' As on Android TV, Up is the next channel in the list.
        goUp = key = "down"
        if Bool_Of(m.prefs.reverseZap, false) then goUp = not goUp
        if goUp then m.sel = m.sel - 1 else m.sel = m.sel + 1
        if m.sel < 0 then m.sel = n - 1
        if m.sel >= n then m.sel = 0
        m.zapping = true
        m.barAt = invalid
        m.watchMsg.text = ""
        Watch_ShowBar()
        m.zapTimer.control = "stop"
        m.zapTimer.control = "start"
        return true
    else if key = "OK"
        Watch_OpenBar()
        return true
    else if key = "left" or key = "right"
        if key = "left" then Overlay_Show() else Watch_ShowBar()
        return true
    else if key = "rewind" or key = "fastforward"
        c = Live_Chan(m.sel)
        alts = []
        if c <> invalid then alts = Live_Alts(c)
        if alts.Count() > 1
            idx = ToInt(m.altIdx, 0)
            if c.k <> m.playingKey then idx = 0
            if key = "fastforward" then idx = idx + 1 else idx = idx - 1
            if idx < 0 then idx = alts.Count() - 1
            if idx >= alts.Count() then idx = 0
            m.zapTimer.control = "stop"
            m.altFails = 0
            m.reconnects = 0
            m.watchMsg.text = ""
            m.barAt = invalid
            Live_PlayAlt(c, idx)
        end if
        Watch_ShowBar()
        return true
    else if key = "replay"
        Watch_Previous()
        return true
    else if key = "options" and m.global.passStar
        m.global.passStar = false
        return false
    else if key = "options" or key = "play"
        m.top.event = Live_Options()
        return true
    else if key = "back"
        if m.bar.visible
            Watch_HideBar()
        else
            Watch_Leave()
        end if
        return true
    end if
    return true
end function

sub Watch_Previous()
    if m.prevKey = "" or not Key_Has(m.prevKey)
        Watch_ShowBar()
        return
    end if
    target = Key_At(m.prevKey)
    vp = LiveView_Pos(target)
    if vp < 0 and (m.viewBuild <> invalid or m.groupIdx <> Groups_Find("all"))
        if m.groupIdx <> Groups_Find("all")
            m.groupIdx = Groups_Find("all")
            Live_ApplyGroup(false)
        end if
        if m.viewBuild <> invalid then m.liveViewRequest = { kind: "previous" }
        return
    end if
    if vp < 0 then return
    m.sel = vp
    Live_ClampTop()
    c = Live_Chan(vp)
    Live_PlayChannel(c, false)
    Live_AddRecent(c.k)
    Live_AskGuide()
    Watch_ShowBar()
end sub

function Watch_Format(raw as string) as string
    v = LCase(raw)
    if v = "" or v = "none" then return ""
    map = { "mpeg4_10b": "H.264", "h264": "H.264", "avc": "H.264", "hevc": "HEVC", "h265": "HEVC", "mpeg4_15": "HEVC", "vp9": "VP9", "av1": "AV1", "mpeg2": "MPEG-2", "mpeg4_2": "MPEG-4", "aac_adts": "AAC", "aac_latm": "AAC", "aac": "AAC", "ac3": "Dolby Digital", "eac3": "Dolby Digital Plus", "mp3": "MP3", "mpg123": "MP3", "mpeg": "MP3", "mp1": "MP3", "mp2": "MP2", "opus": "Opus", "dts": "DTS", "lpcm": "PCM" }
    if map.DoesExist(v) then return map[v]
    us = Instr(1, v, "_")
    if us > 1 and map.DoesExist(Left(v, us - 1)) then return map[Left(v, us - 1)]
    return UCase(raw)
end function
