sub init()
    m.heading = m.top.findNode("heading")
    m.closePill = m.top.findNode("closePill")
    m.closeLabel = m.top.findNode("closeLabel")
    m.info = m.top.findNode("info")
    m.chipsGroup = m.top.findNode("chips")
    m.list = m.top.findNode("list")
    m.empty = m.top.findNode("empty")
    m.heading.text = L("Fuentes")
    m.closeLabel.text = L("Cerrar")
    m.reloadPill = m.top.findNode("reloadPill")
    m.reloadLabel = m.top.findNode("reloadLabel")
    m.topAt = 0
    m.busy = false
    m.empty.text = L("No hay fuentes de este complemento.")
    m.repeatTimer = m.top.createChild("Timer")
    m.repeatTimer.observeField("fire", "onRepeat")
    m.held = 0
    m.current = -1
    m.streams = []
    m.filtered = []
    m.chips = []
    m.chipIndex = 0
    m.index = 0
    m.zone = "list"
end sub

function accent() as string
    if m.global.hasField("accent") and Str_Of(m.global.accent) <> "" then return m.global.accent
    return "0xF5F5F5FF"
end function

sub onData()
    m.global.setField("uiAct", "SourcesPanel.onData")
    d = m.top.data
    if type(d) <> "roAssociativeArray" then return
    m.busy = false
    keep = Bool_Of(d.keep, false) and m.chips.Count() > 0
    zone = m.zone
    chip = ""
    was = ""
    if keep
        chip = m.chips[m.chipIndex].id
        if m.index < m.filtered.Count() then was = FormatJson(m.streams[m.filtered[m.index]].desc) + Str_Of(m.streams[m.filtered[m.index]].name)
    end if
    m.streams = []
    if type(d.streams) = "roArray" then m.streams = d.streams
    m.current = ToInt(d.current, -1)
    Cjk_Text(m.info, Str_Of(d.info))
    names = []
    seen = {}
    for each s in m.streams
        a = Str_Of(s.addon)
        if a <> "" and not seen.DoesExist(a)
            seen[a] = true
            names.Push(a)
        end if
    end for
    m.chips = [{ id: "", label: L("Todas") }]
    for each a in names
        m.chips.Push({ id: a, label: a })
    end for
    Chips_Build()
    m.chipIndex = 0
    for i = 0 to m.chips.Count() - 1
        if chip <> "" and m.chips[i].id = chip then m.chipIndex = i
    end for
    Apply_Filter()
    m.zone = "list"
    if keep and zone <> "list" then m.zone = zone
    m.index = 0
    for i = 0 to m.filtered.Count() - 1
        if m.filtered[i] = m.current then m.index = i
    end for
    if was <> ""
        for i = 0 to m.filtered.Count() - 1
            s = m.streams[m.filtered[i]]
            if FormatJson(s.desc) + Str_Of(s.name) = was then m.index = i
        end for
    end if
    List_Show()
    paint()
end sub

sub Chips_Build()
    m.chipsGroup.removeChildrenIndex(m.chipsGroup.getChildCount(), 0)
    m.chipNodes = []
    x = 0
    for each c in m.chips
        g = m.chipsGroup.createChild("Group")
        g.translation = [x, 0]
        pill = g.createChild("Poster")
        pill.loadSync = true
        pill.uri = "pkg:/images/pill.9.png"
        pill.height = 58
        label = g.createChild("Label")
        label.font = "font:SmallestBoldSystemFont"
        Cjk_Text(label, Left(c.label, 28))
        label.height = 58
        label.vertAlign = "center"
        label.translation = [24, 0]
        w = Int(label.boundingRect().width) + 48
        pill.width = w
        m.chipNodes.Push({ g: g, pill: pill, label: label, x: x, w: w })
        x = x + w + 12
    end for
end sub

sub Apply_Filter()
    want = m.chips[m.chipIndex].id
    m.filtered = []
    for i = 0 to m.streams.Count() - 1
        if want = "" or Str_Of(m.streams[i].addon) = want then m.filtered.Push(i)
    end for
    m.empty.visible = m.filtered.Count() = 0
end sub

sub List_Show()
    items = []
    now = -1
    for each i in m.filtered
        if i = m.current then now = items.Count()
        items.Push(m.streams[i])
    end for
    showLogo = true
    if m.top.data.showLogo <> invalid then showLogo = m.top.data.showLogo
    m.list.config = { items: items, w: 984, h: 804, index: m.index, showLogo: showLogo, top: Bool_Of(m.top.data.top, false), current: now }
    m.list.visible = items.Count() > 0
end sub

sub Filter_Step(d as integer)
    n = m.chipIndex + d
    if n < 0 or n >= m.chips.Count() then return
    m.chipIndex = n
    Apply_Filter()
    m.index = 0
    List_Show()
end sub

function List_Move(d as integer) as boolean
    n = m.index + d
    if n < 0 or n >= m.filtered.Count() then return false
    m.index = n
    m.list.index = n
    return true
end function

sub onRepeat()
    if m.held = 0 or m.zone <> "list" or not m.top.isInFocusChain() then return
    if not List_Move(m.held) then return
    m.repeatTimer.duration = 0.13
    m.repeatTimer.control = "start"
end sub

sub paint()
    ac = accent()
    m.list.active = m.zone = "list"
    for i = 0 to m.chipNodes.Count() - 1
        n = m.chipNodes[i]
        active = i = m.chipIndex
        if m.zone = "chips" and active
            n.pill.blendColor = "0xFFFFFFFF"
            n.label.color = "0x0C0C0FFF"
        else if active
            n.pill.blendColor = ac
            n.label.color = Ui_Ink(ac)
        else
            n.pill.blendColor = "0xFFFFFF22"
            n.label.color = "0xFFFFFFFF"
        end if
    end for
    if m.chipNodes.Count() > 0
        c = m.chipNodes[m.chipIndex]
        shift = 0
        if c.x + c.w > 940 then shift = c.x + c.w - 940
        m.chipsGroup.translation = [-shift, 0]
    end if
    m.reloadLabel.text = L("Recargar")
    if m.busy then m.reloadLabel.text = L("Cargando...")
    pills = [[m.reloadPill, m.reloadLabel], [m.closePill, m.closeLabel]]
    for i = 0 to 1
        on = m.zone = "close" and m.topAt = i
        pills[i][0].blendColor = "0xFFFFFF22"
        pills[i][1].color = "0xFFFFFFFF"
        if on
            pills[i][0].blendColor = "0xFFFFFFFF"
            pills[i][1].color = "0x0C0C0FFF"
        end if
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "SourcesPanel.onKeyEvent")
    m.repeatTimer.control = "stop"
    m.held = 0
    if not press then return false
    if key = "back"
        m.top.result = { action: "close" }
        return true
    end if
    if m.zone = "close"
        if key = "down"
            m.zone = "chips"
        else if key = "left"
            m.topAt = 0
        else if key = "right"
            m.topAt = 1
        else if key = "OK" and m.topAt = 1
            m.top.result = { action: "close" }
        else if key = "OK" and not m.busy
            m.busy = true
            m.top.result = { action: "reload" }
        end if
    else if key = "left"
        Filter_Step(-1)
    else if key = "right"
        Filter_Step(1)
    else if m.zone = "chips"
        if key = "up"
            m.zone = "close"
        else if key = "down" or key = "OK"
            if m.filtered.Count() > 0 then m.zone = "list"
        end if
    else if key = "up" or key = "down"
        d = 1
        if key = "up" then d = -1
        if List_Move(d)
            m.held = d
            m.repeatTimer.duration = 0.45
            m.repeatTimer.control = "start"
        else if d = -1
            m.zone = "chips"
        end if
    else if key = "OK"
        if m.filtered.Count() > 0 then m.top.result = { action: "pick", index: m.filtered[m.index] }
    end if
    paint()
    return true
end function
