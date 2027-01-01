' The top bar of Live TV (Guide, Channels, search, tools) and the Channels page:
' groups, channels and a card about the channel that is playing.

' Before the guide is laid out.
sub Tabs_Early()
    m.tab = "guide"
    m.topIdx = 0
    m.chans = m.top.findNode("chans")
    ' Rounds the corners of the small video.
    m.caps = m.top.createChild("Group")
    m.capNodes = []
    for each name in ["tl", "tr", "bl", "br"]
        cap = m.caps.createChild("Poster")
        cap.uri = "pkg:/images/cap_" + name + ".png"
        cap.width = 20
        cap.height = 20
        m.capNodes.Push(cap)
    end for
end sub

sub Tabs_Init()
    bar = m.top.findNode("topBar")
    m.topBtns = {
        guide: Mui_Button(bar, "pkg:/images/ic_calendar.png", L("Guía")),
        channels: Mui_Button(bar, "pkg:/images/ic_live.png", L("Canales")),
        playlists: Mui_Button(bar, "pkg:/images/ic_switch.png", ""),
        search: Mui_Button(bar, "pkg:/images/ic_search.png", L("Buscar")),
        tools: Mui_Button(bar, "pkg:/images/ic_tools.png", L("Herramientas"))
    }
    Chans_Build()
    Tabs_Show()
    Top_Paint()
end sub

function Top_List() as object
    list = ["guide", "channels"]
    if m.plChoices.Count() > 1 then list.Push("playlists")
    if m.tab = "guide" then list.Push("search")
    list.Push("tools")
    return list
end function

sub Top_Paint()
    list = Top_List()
    m.topBtns.search.g.visible = m.tab = "guide"
    m.topBtns.playlists.g.visible = m.plChoices.Count() > 1
    Plist_Button(m.topBtns.playlists)
    x = 0
    left = 0
    for i = 0 to list.Count() - 1
        id = list[i]
        b = m.topBtns[id]
        w = Mui_PaintButton(b, id = m.tab, m.zone = "top" and i = m.topIdx, id = "playlists")
        if id = "tools" then left = x
        if id = "tools" and m.tab = "channels"
            m.clock.width = 0
            cw = Int(m.clock.boundingRect().width)
            m.clock.translation = [1880 - cw, 43]
            x = 1732 - cw - 26 - w
        end if
        b.g.translation = [x, 0]
        x = x + w + 14
    end for
    if m.tab = "guide"
        m.clock.width = 0
        cw = Int(m.clock.boundingRect().width)
        m.clock.translation = [148 + x + 12, 43]
        x = 148 + x + 12 + cw + 24
        m.topStatus.translation = [x, 43]
        room = 1377 - x
        if not Bool_Of(m.prefs.preview, true) then room = 1880 - x
    else
        m.topStatus.translation = [148 + left + 24, 43]
        room = 1377 - 148 - left - 24
    end if
    if room < 0 then room = 0
    m.topStatus.width = room
    if m.epgText = "" and not m.epgLoading
        label = ""
        if m.tab = "guide" and m.groups.Count() > m.groupIdx then label = Str_Group(Str_Of(m.groups[m.groupIdx].label))
        Cjk_Text(m.topStatus, label)
    end if
end sub

sub Top_Enter()
    m.zone = "top"
    list = Top_List()
    m.topIdx = 0
    if list[1] = m.tab then m.topIdx = 1
    Live_Render()
end sub

function Top_Key(key as string) as boolean
    list = Top_List()
    if key = "left"
        if m.topIdx = 0
            m.zone = "grid"
            Live_Render()
            m.top.event = { action: "nav" }
        else
            m.topIdx = m.topIdx - 1
            Top_Paint()
        end if
    else if key = "right"
        if m.topIdx < list.Count() - 1 then m.topIdx = m.topIdx + 1
        Top_Paint()
    else if key = "down"
        m.zone = "grid"
        if m.tab = "channels" then Groups_Open() else Live_Render()
    else if key = "back"
        m.zone = "grid"
        Live_Render()
        m.top.event = { action: "nav" }
    else if key = "options"
        m.top.event = { action: "tools" }
    else if key = "OK" or key = "play"
        id = list[m.topIdx]
        if id = "search"
            LiveSearch_Open()
        else if id = "playlists"
            m.top.event = Plist_Ask()
        else if id = "tools"
            m.top.event = { action: "tools" }
        else
            Tabs_Set(id)
        end if
    end if
    return true
end function

sub Tabs_Set(id as string)
    if m.tab = id then return
    m.tab = id
    m.nRows = m.gridRows
    if id = "channels" then m.nRows = 11
    Tabs_Show()
    Live_ClampTop()
    Live_AskGuide()
    Live_Render()
end sub

' What belongs to the chosen tab. Nothing of it while watching.
sub Tabs_Show()
    if m.topBtns = invalid or m.mode = "watch" then return
    chans = m.tab = "channels"
    m.guideBody.visible = not chans
    m.chans.visible = chans
    m.groupPanel.visible = chans or m.zone = "groups"
    Live_PlacePreview()
    if chans
        m.status.translation = [599, 520]
        m.status.width = 636
        if m.groups.Count() = 0 then Live_BuildGroups()
        Groups_Place("channels")
        if m.zone <> "groups" then m.gpSel = m.groupIdx
        Groups_Render()
    else
        m.status.translation = [300, 700]
        m.status.width = 1320
    end if
end sub

sub Live_PlacePreview()
    if m.mode = "watch" then return
    on = Bool_Of(m.prefs.preview, true)
    x = 1397
    y = 69
    w = 483
    h = 272
    under = "0x0D0D0DFF"
    if m.tab = "channels"
        x = 1307
        y = 167
        w = 556
        h = 313
        under = Mui_Color("card")
    end if
    m.video.translation = [x, y]
    m.video.width = w
    m.video.height = h
    m.previewFrame.translation = [x, y]
    m.previewFrame.width = w
    m.previewFrame.height = h
    m.previewFrame.visible = on or m.tab = "channels"
    m.previewHint.translation = [x + 30, y]
    m.previewHint.width = w - 60
    m.previewHint.height = h
    m.previewHint.visible = on and m.playingKey = "" and m.tab = "guide"
    spots = [[x, y], [x + w - 20, y], [x, y + h - 20], [x + w - 20, y + h - 20]]
    for i = 0 to 3
        m.capNodes[i].translation = spots[i]
        m.capNodes[i].blendColor = under
    end for
    m.caps.visible = m.previewFrame.visible and m.guideGroup.visible and m.zone <> "search"
end sub

' OK plays a channel in the small window, and once more opens it full screen.
sub Live_Tune(c as object)
    if not Bool_Of(m.prefs.preview, true) or c.k = m.playingKey
        Watch_Start()
        return
    end if
    m.previewTimer.control = "stop"
    Live_PlayChannel(c, true)
    Live_Render()
end sub

sub Chans_Build()
    for each pane in [[148, 396], [568, 698], [1290, 590]]
        p = m.chans.createChild("Poster")
        p.uri = "pkg:/images/sheet.9.png"
        p.blendColor = Mui_Color("card")
        p.translation = [pane[0], 150]
        p.width = pane[1]
        p.height = 890
    end for
    m.chRows = []
    for r = 0 to 10
        b = Mui_Box(m.chans, "pkg:/images/card.9.png")
        Mui_SizeBox(b, 676, 74)
        b.g.translation = [579, 159 + r * 78]
        b.num = Chans_Label(b.g, 14, 0, 70, 74, 22, "dim")
        b.logo = b.g.createChild("Poster")
        b.logo.width = 59
        b.logo.height = 59
        b.logo.loadWidth = 118
        b.logo.loadHeight = 118
        b.logo.loadDisplayMode = "scaleToFit"
        b.name = Chans_Label(b.g, 0, 6, 400, 34, 24, "text")
        b.show = Chans_Label(b.g, 0, 40, 400, 28, 20, "dim")
        b.icons = []
        for each pic in ["ic_play", "ic_star", "ic_replay"]
            ic = b.g.createChild("Poster")
            ic.uri = "pkg:/images/" + pic + ".png"
            ic.width = 22
            ic.height = 22
            b.icons.Push(ic)
        end for
        b.icons[0].blendColor = m.accent
        b.icons[1].blendColor = Mui_Color("star")
        b.icons[2].blendColor = Mui_Color("dim")
        m.chRows.Push(b)
    end for
    c = { g: m.chans.createChild("Group") }
    c.time = Chans_Label(c.g, 1307, 502, 104, 34, 21, "text")
    c.live = Chans_Label(c.g, 1307, 540, 104, 28, 16, "live")
    c.live.text = L("EN VIVO")
    c.title = Chans_Label(c.g, 1413, 502, 450, 34, 24, "text")
    c.kind = Chans_Label(c.g, 1413, 540, 450, 28, 20, "dim")
    c.track = c.g.createChild("Rectangle")
    c.track.translation = [1413, 580]
    c.track.width = 290
    c.track.height = 6
    c.track.color = Mui_Color("track")
    c.fill = c.g.createChild("Rectangle")
    c.fill.translation = [1413, 580]
    c.fill.height = 6
    c.fill.color = m.accent
    c.left = Chans_Label(c.g, 1717, 568, 146, 30, 20, "dim")
    c.next = c.g.createChild("Group")
    ln = c.next.createChild("Rectangle")
    ln.translation = [1413, 620]
    ln.width = 450
    ln.height = 2
    ln.color = Mui_Color("track")
    c.nextTime = Chans_Label(c.next, 1307, 642, 104, 34, 21, "dim")
    c.nextTag = Chans_Label(c.next, 1307, 680, 104, 28, 16, "dim")
    c.nextTag.text = L("Sigue")
    c.nextTitle = Chans_Label(c.next, 1413, 642, 450, 34, 24, "dim")
    c.nextKind = Chans_Label(c.next, 1413, 680, 450, 28, 20, "dim")
    c.btn = Mui_Box(c.g, "pkg:/images/pill60.9.png")
    c.btnLabel = Chans_Label(c.btn.g, 28, 0, 0, 60, 23, "text")
    c.btnLabel.text = L("Opciones")
    c.btnW = Int(c.btnLabel.boundingRect().width) + 56
    if c.btnW < 100 then c.btnW = 180
    Mui_SizeBox(c.btn, c.btnW, 60)
    c.btn.g.translation = [1863 - c.btnW, 963]
    m.card = c
    m.cardEmpty = m.chans.createChild("Group")
    big = Chans_Label(m.cardEmpty, 1327, 520, 516, 40, 26, "text")
    big.text = L("Elige un canal para verlo")
    small = Chans_Label(m.cardEmpty, 1327, 566, 516, 90, 21, "dim")
    small.wrap = true
    small.maxLines = 3
    small.vertAlign = "top"
    small.text = L("OK reproduce el canal aquí. Otra vez OK lo abre en pantalla completa.")
end sub

function Chans_Label(parent as object, x as integer, y as integer, w as integer, h as integer, size as integer, color as string) as object
    lb = parent.createChild("Label")
    lb.translation = [x, y]
    lb.width = w
    lb.height = h
    lb.vertAlign = "center"
    lb.maxLines = 1
    Iptv_SetFont(lb, size, false)
    lb.color = Mui_Color(color)
    return lb
end function

sub Chans_Render()
    now = Live_Now()
    nums = Bool_Of(m.prefs.nums, true)
    logos = Bool_Of(m.prefs.logos, true)
    for r = 0 to m.chRows.Count() - 1
        b = m.chRows[r]
        vp = m.top0 + r
        c = Live_Chan(vp)
        b.g.visible = c <> invalid
        if c <> invalid
            here = vp = m.sel
            playing = c.k = m.playingKey
            x = 20
            b.num.visible = nums
            if nums
                b.num.text = Live_Number(vp)
                x = 92
            end if
            b.logo.visible = logos
            if logos
                b.logo.translation = [x, 8]
                b.logo.uri = Str_Of(c.l)
                x = x + 80
            end if
            right = 656
            on = [playing, m.favs.DoesExist(c.k), Str_Of(c.cu) <> ""]
            for i = 0 to 2
                b.icons[i].visible = on[i]
                if on[i]
                    right = right - 22
                    b.icons[i].translation = [right, 26]
                    right = right - 10
                end if
            end for
            pr = Live_At(c, now)
            Cjk_Text(b.name, Live_Name(c))
            b.name.width = right - x - 10
            b.show.width = right - x - 10
            b.show.visible = pr <> invalid
            if pr <> invalid
                Cjk_Text(b.show, Str_Of(pr.t))
                b.name.translation = [x, 6]
                b.show.translation = [x, 40]
            else
                b.name.translation = [x, 20]
            end if
            focused = here and m.zone = "grid"
            fill = Mui_Color("card")
            if playing then fill = Mui_Mix(fill, m.accent, 0.14)
            if focused then fill = Mui_Color("focus")
            Mui_PaintBox(b, fill, focused)
            if m.order <> invalid and m.order.kind <> "group" and here then b.ring.blendColor = Mui_Color("star")
        end if
    end for
    if m.zone <> "groups" then m.gpSel = m.groupIdx
    Groups_Render()
    Chans_Card(now)
end sub

sub Chans_Card(now as integer)
    c = Live_PlayingChan()
    m.card.g.visible = c <> invalid
    m.cardEmpty.visible = c = invalid
    if c = invalid then return
    k = m.card
    pr = Live_At(c, now)
    has = pr <> invalid
    k.time.visible = has
    k.live.visible = has
    k.track.visible = has
    k.fill.visible = has
    k.left.visible = has
    if has
        k.time.text = Live_Clock(pr.a)
        Cjk_Text(k.title, Str_Of(pr.t))
        Cjk_Text(k.kind, Live_Name(c))
        if Str_Of(pr.c) <> "" then Cjk_Text(k.kind, Str_Of(pr.c) + "  ·  " + Live_Name(c))
        k.fill.width = Int(290 * (now - pr.a) / (pr.b - pr.a))
        k.left.text = Live_Left(pr.b, now)
        nxt = Live_After(c, pr.b)
    else
        Cjk_Text(k.title, Live_Name(c))
        Cjk_Text(k.kind, L("Este canal no tiene guía."))
        nxt = Live_After(c, now)
    end if
    k.next.visible = nxt <> invalid
    if nxt <> invalid
        k.nextTime.text = Live_Clock(nxt.a)
        Cjk_Text(k.nextTitle, Str_Of(nxt.t))
        Cjk_Text(k.nextKind, Str_Of(nxt.c))
    end if
    focused = m.zone = "card"
    fill = Mui_Color("raised")
    if focused then fill = Mui_Color("focus")
    Mui_PaintBox(k.btn, fill, focused)
end sub

function Chans_Key(key as string) as boolean
    if m.zone = "card"
        if key = "left" or key = "back"
            m.zone = "grid"
            Live_Render()
        else if key = "up"
            Top_Enter()
        else if key = "OK"
            m.top.event = Live_Options()
        else if key = "play"
            Chans_WatchPlaying()
        end if
        return true
    end if
    c = Live_Chan(m.sel)
    if key = "right"
        if m.playingKey <> ""
            m.zone = "card"
            Live_Render()
        end if
        return true
    else if key = "left" or key = "back"
        Groups_Open()
        return true
    else if c = invalid
        if key = "up" then Top_Enter()
        return true
    end if
    ' The rest works as in the guide.
    return Live_GridKey(key)
end function

sub Chans_WatchPlaying()
    if not Key_Has(m.playingKey) then return
    idx = Key_At(m.playingKey)
    for i = 0 to m.view.Count() - 1
        if m.view[i] = idx
            m.sel = i
            Watch_Start()
            return
        end if
    end for
    Live_PlayKey(m.playingKey)
end sub
