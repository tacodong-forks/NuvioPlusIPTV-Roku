sub init()
    m.panel = m.top.findNode("panel")
    m.float = m.top.findNode("float")
    m.pill = m.top.findNode("pill")
    m.pillBg = m.top.findNode("pillBg")
    m.pillIcon = m.top.findNode("pillIcon")
    m.pillText = m.top.findNode("pillText")
    m.pillTimer = m.top.findNode("pillTimer")
    m.pillTimer.observeField("fire", "onPillTimer")
    m.pillShort = false
    m.pillFor = ""
    m.entries = m.top.findNode("entries")
    m.rows = m.top.findNode("rows")
    m.line = m.top.findNode("line")
    m.scrim = m.top.findNode("scrim")
    Nav_Build()
    m.index = 1
    m.top.observeField("focusedChild", "onFocusChanged")
    paint()
end sub

sub Nav_Build()
    m.put = {}
    m.rows.removeChildrenIndex(m.rows.getChildCount(), 0)
    m.defs = [{ id: "profile", label: L("Perfil"), icon: "", y: 94, my: 52 }]
    items = [{ id: "home", label: L("Inicio"), icon: "pkg:/images/ic_home.png" }]
    ' The order of our Android TV app, not upstream's (which has Live TV second).
    if m.top.discover then items.Push({ id: "discover", label: L("Descubrir"), icon: "pkg:/images/ic_discover.png" })
    items.Push({ id: "search", label: L("Buscar"), icon: "pkg:/images/ic_search.png" })
    items.Push({ id: "library", label: L("Biblioteca"), icon: "pkg:/images/ic_library.png" })
    if m.top.calendar then items.Push({ id: "calendar", label: L("Calendario"), icon: "pkg:/images/ic_calendar.png" })
    family = items.Count()
    if m.top.live then items.Push({ id: "live", label: L("TV en vivo"), icon: "pkg:/images/ic_live.png" })
    if m.top.sports then items.Push({ id: "sports", label: L("Deportes"), icon: "pkg:/images/ic_sports.png" })
    if m.top.vod then items.Push({ id: "vod", label: L("Bajo demanda"), icon: "pkg:/images/ic_play.png" })
    line = m.top.live or m.top.sports or m.top.vod
    if m.top.nutube then items.Push({ id: "nutube", label: "NuTube", icon: "pkg:/images/ic_nutube.png" })
    if m.top.music then items.Push({ id: "music", label: L("Música"), icon: "pkg:/images/ic_music.png" })
    cfg = m.top.menuConfig
    if type(cfg) = "roAssociativeArray"
        byId = {}
        for each item in items
            byId[item.id] = item
        end for
        items = []
        hidden = cfg.hidden
        if type(hidden) <> "roAssociativeArray" then hidden = {}
        family = -1
        for each id in Prof_MenuSorted(cfg.order)
            if byId.DoesExist(id) and (id = "home" or hidden[id] <> true)
                if family < 0 and (id = "live" or id = "vod" or id = "sports") then family = items.Count()
                items.Push(byId[id])
            end if
        end for
        line = cfg.line <> false and family > 0
    end if
    items.Push({ id: "settings", label: L("Ajustes"), icon: "pkg:/images/ic_settings.png" })
    ' Android TV's rows: the first at 258, 92 apart, a line above Live TV, and
    ' Settings always at the bottom. The icons are further left than Android TV's
    ' (82, not 96), because the pages here start further left. Many TVs cut off a little at
    ' each edge, so nothing is closer than 32. Closer together when they don't all fit.
    last = items.Count() - 1
    gap = 92
    if last > 1 and 258 + 22 + last * gap > 998 then gap = Int((998 - 258 - 22) / last)
    myGap = 104
    if items.Count() > 8 then myGap = 98
    if last > 0 and last * myGap + 76 > 850 then myGap = Int((850 - 76) / last)
    my = 180 + Int((872 - (last * myGap + 76)) / 2)
    y = 258 - 42
    for i = 0 to last
        it = items[i]
        if line and i = family
            m.line.translation = [60, y - 4 + 11 - 1]
            y = y + 22
        end if
        it.y = y
        if i = last then it.y = 998 - 42
        it.my = my
        m.defs.Push(it)
        y = y + gap
        my = my + myGap
    end for
    m.hasLine = line
    m.nodes = []
    for each d in m.defs
        g = m.rows.createChild("Group")
        g.translation = [40, d.y]
        pill = g.createChild("Poster")
        pill.visible = false
        icon = invalid
        initial = invalid
        mask = invalid
        if d.id = "profile"
            icon = g.createChild("Poster")
            icon.uri = "pkg:/images/c/d60.png"
            icon.width = 60
            icon.height = 60
            icon.translation = [8, 8]
            mask = g.createChild("MaskGroup")
            mask.maskUri = "pkg:/images/c/d60.png"
            Mask_Apply(mask, 60, 60)
            mask.translation = [8, 8]
            m.avatar = mask.createChild("Poster")
            m.avatar.width = 60
            m.avatar.height = 60
            m.avatar.loadWidth = 120
            m.avatar.loadHeight = 120
            m.avatar.loadDisplayMode = "scaleToZoom"
            m.avatar.observeField("loadStatus", "paint")
            initial = g.createChild("Label")
            initial.width = 60
            initial.height = 60
            initial.translation = [8, 8]
            initial.horizAlign = "center"
            initial.vertAlign = "center"
            initial.font = "font:MediumBoldSystemFont"
            initial.color = "0xFFFFFFFF"
        else
            icon = g.createChild("Poster")
            icon.uri = d.icon.Replace("/images/", "/images/s/").Replace(".png", "_40.png")
            icon.width = 40
            icon.height = 40
            icon.translation = [18, 18]
        end if
        label = g.createChild("Label")
        label.translation = [104, 0]
        label.height = 76
        label.width = 300
        label.vertAlign = "center"
        label.font = "font:MediumBoldSystemFont"
        label.text = d.label
        label.visible = false
        m.nodes.Push({ group: g, pill: pill, icon: icon, initial: initial, label: label, mask: mask })
    end for
    Nav_FitLabels()
    if m.index <> invalid and m.index >= m.defs.Count() then m.index = m.defs.Count() - 1
    paint()
end sub

sub onDiscover()
    m.global.setField("uiAct", "NavRail.onDiscover")
    ' Keep the visible order stable while someone is navigating the rail.
    if m.top.hasFocus()
        m.rebuild = true
    else
        Nav_Build()
    end if
end sub

sub onFocusChanged()
    m.global.setField("uiAct", "NavRail.onFocusChanged")
    if m.top.hasFocus()
        for i = 0 to m.defs.Count() - 1
            if m.defs[i].id = m.top.active then m.index = i
        end for
    else if m.rebuild = true
        m.rebuild = false
        Nav_Build()
        return
    end if
    paint()
end sub

sub onPillTimer()
    m.global.setField("uiAct", "NavRail.onPillTimer")
    m.pillShort = true
    paint()
end sub

sub Nav_Pill(expanded as boolean)
    show = m.top.modern and not m.top.collapsed and not expanded
    m.pill.visible = show
    if not show then return
    active = m.top.active
    if active <> m.pillFor
        m.pillFor = active
        m.pillShort = false
        m.pillTimer.control = "stop"
        m.pillTimer.control = "start"
    end if
    def = invalid
    for each d in m.defs
        if d.id = active then def = d
    end for
    if def = invalid then return
    m.pillIcon.uri = def.icon.Replace("/images/", "/images/s/").Replace(".png", "_40.png")
    m.pillText.text = def.label
    m.pillText.visible = not m.pillShort
    width = 64
    if not m.pillShort
        textW = m.pillText.boundingRect().width
        if textW <= 0 then textW = Len(def.label) * 16
        width = 62 + textW + 26
    end if
    m.pillBg.width = width
    if m.top.blur then m.pillBg.blendColor = "0x2A2A33D9" else m.pillBg.blendColor = "0x1E1E24FF"
end sub

sub Nav_Put(node as object, key as string, field as string, value as dynamic)
    if m.put = invalid then m.put = {}
    tag = key + "." + field
    mark = value
    if type(value) = "roArray" then mark = FormatJson(value)
    if type(mark) = "roInt" or type(mark) = "Integer" or type(mark) = "roFloat" or type(mark) = "Float" then mark = Str(mark)
    if type(mark) = "roBoolean" or type(mark) = "Boolean"
        if mark then mark = "T" else mark = "F"
    end if
    old = m.put[tag]
    if old <> invalid and old = mark then return
    m.put[tag] = mark
    if field = "visible"
        node.visible = value
    else if field = "blendColor"
        node.blendColor = value
    else if field = "color"
        node.color = value
    else if field = "width"
        node.width = value
    else if field = "height"
        node.height = value
    else if field = "translation"
        node.translation = value
    else if field = "text"
        node.text = value
    else if field = "uri"
        node.uri = value
    end if
end sub

' The largest size at which every page's name fits, the same for all of them.
sub Nav_FitLabels()
    size = 32
    while size > 22
        widest = 0
        for i = 1 to m.nodes.Count() - 1
            lb = m.nodes[i].label
            lb.width = 0
            lb.font.size = size
            w = lb.boundingRect().width
            if w > widest then widest = w
        end for
        if widest <= 172 then exit while
        size = size - 2
    end while
    for i = 0 to m.nodes.Count() - 1
        m.nodes[i].label.font.size = size
        m.nodes[i].label.width = 172
    end for
end sub

sub paint()
    if m.global.hasField("uiAct") then m.global.setField("uiAct", "NavRail.paint")
    if m.nodes = invalid then return
    expanded = m.top.isInFocusChain()
    modern = m.top.modern
    Nav_Pill(expanded)
    Nav_Put(m.entries, "entries", "visible", expanded or not (m.top.collapsed or modern))
    Nav_Put(m.float, "float", "visible", expanded and modern)
    if modern
        Nav_Put(m.float, "float", "height", 1024.0)
        if m.top.blur then Nav_Put(m.float, "float", "blendColor", "0x1F1F27E0") else Nav_Put(m.float, "float", "blendColor", "0x141418FF")
    end if
    Nav_Put(m.scrim, "scrim", "visible", expanded)
    Nav_Put(m.panel, "panel", "visible", expanded and not modern)
    Nav_Put(m.line, "line", "visible", m.hasLine and not modern)
    if expanded then Nav_Put(m.line, "line", "width", 244.0) else Nav_Put(m.line, "line", "width", 44.0)
    for i = 0 to m.nodes.Count() - 1
        n = m.nodes[i]
        d = m.defs[i]
        k = "n" + i.ToStr()
        if modern then Nav_Put(n.group, k, "translation", [44.0, d.my + 0.0]) else Nav_Put(n.group, k, "translation", [40.0, d.y + 0.0])
        ' As on Android TV, the profile shows only while the menu is open.
        Nav_Put(n.group, k, "visible", expanded or d.id <> "profile")
        Nav_Put(n.label, k + "l", "visible", expanded)
        if modern
            Nav_Put(n.pill, k + "p", "uri", "pkg:/images/pill.9.png")
            Nav_Put(n.icon, k + "i", "translation", Nav_IconAt(d, 18.0, 8.0))
            Nav_Put(n.label, k + "l", "translation", [104.0, 0.0])
            Nav_Put(n.label, k + "l", "height", 76.0)
        else
            Nav_Put(n.pill, k + "p", "uri", "pkg:/images/pill84.9.png")
            Nav_Put(n.icon, k + "i", "translation", Nav_IconAt(d, 22.0, 12.0))
            if d.id = "profile" then Nav_Put(n.label, k + "l", "translation", [114.0, 0.0]) else Nav_Put(n.label, k + "l", "translation", [102.0, 0.0])
            Nav_Put(n.label, k + "l", "height", 84.0)
        end if
        if d.id = "profile"
            at = Nav_IconAt(d, 22.0, 12.0)
            if modern then at = Nav_IconAt(d, 18.0, 8.0)
            Nav_Put(n.mask, k + "m", "translation", at)
            Nav_Put(n.initial, k + "t", "translation", at)
            name = m.top.profileName
            Nav_Put(n.label, k + "l", "text", name)
            if name <> "" then Nav_Put(n.initial, k + "t", "text", UCase(Left(name, 1)))
            avatar = Mask_Circle(m.top.profileAvatar, 120)
            if m.avatar.uri <> avatar then m.avatar.uri = avatar
            ready = avatar <> "" and m.avatar.loadStatus = "ready"
            Nav_Put(m.avatar, "avatar", "visible", ready)
            Nav_Put(n.initial, k + "t", "visible", not ready)
        end if
        Nav_PaintRow(i, expanded)
    end for
end sub

function Nav_IconAt(d as object, iconY as float, faceY as float) as object
    if d.id = "profile"
        if m.top.modern then return [8.0, faceY]
        return [34.0, faceY]
    end if
    if m.top.modern then return [18.0, iconY]
    return [22.0, iconY]
end function

' Android TV's colors: a grey pill marks the focus, the accent marks the page
' you are on (its icon while the menu is closed).
sub Nav_PaintRow(i as integer, expanded as boolean)
    n = m.nodes[i]
    d = m.defs[i]
    k = "n" + i.ToStr()
    accent = m.top.accent
    isActive = d.id = m.top.active
    isFocused = expanded and i = m.index
    filled = expanded and isActive and not isFocused and d.id <> "profile"
    Nav_Put(n.pill, k + "p", "visible", isFocused or filled)
    if m.top.modern
        Nav_Put(n.pill, k + "p", "width", 380.0)
        Nav_Put(n.pill, k + "p", "height", 76.0)
        Nav_Put(n.pill, k + "p", "translation", [0.0, 0.0])
    else if isFocused
        Nav_Put(n.pill, k + "p", "width", 300.0)
        Nav_Put(n.pill, k + "p", "height", 92.0)
        Nav_Put(n.pill, k + "p", "translation", [-8.0, -4.0])
    else
        Nav_Put(n.pill, k + "p", "width", 284.0)
        Nav_Put(n.pill, k + "p", "height", 84.0)
        Nav_Put(n.pill, k + "p", "translation", [0.0, 0.0])
    end if
    ink = "0xB3B3B3FF"
    if isFocused
        ink = "0xFFFFFFFF"
        Nav_Put(n.pill, k + "p", "blendColor", "0x303030FF")
    else if filled
        ink = Ui_Ink(accent)
        Nav_Put(n.pill, k + "p", "blendColor", accent)
    end if
    Nav_Put(n.label, k + "l", "color", ink)
    if d.id = "profile"
        color = m.top.profileColor
        if color <> "" then Nav_Put(n.icon, k + "i", "blendColor", "0x" + color + "FF")
        return
    end if
    if not expanded
        if isActive then ink = accent else ink = "0x808080FF"
    end if
    Nav_Put(n.icon, k + "i", "blendColor", ink)
end sub

sub Nav_Move(previous as integer)
    Nav_PaintRow(previous, true)
    Nav_PaintRow(m.index, true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NavRail.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "up"
        if m.index > 0
            m.index = m.index - 1
            Nav_Move(m.index + 1)
        end if
        return true
    else if key = "down"
        if m.index < m.defs.Count() - 1
            m.index = m.index + 1
            Nav_Move(m.index - 1)
        end if
        return true
    else if key = "OK"
        m.top.chosen = m.defs[m.index].id
        return true
    else if key = "right"
        m.top.leave = true
        return true
    else if key = "left"
        return true
    end if
    return false
end function
