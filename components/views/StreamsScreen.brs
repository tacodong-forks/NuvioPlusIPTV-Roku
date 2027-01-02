sub init()
    m.bg = m.top.findNode("bg")
    m.logo = m.top.findNode("logo")
    m.title = m.top.findNode("title")
    m.code = m.top.findNode("code")
    m.epTitle = m.top.findNode("epTitle")
    m.chipsGroup = m.top.findNode("chips")
    m.chipClip = m.top.findNode("chipClip")
    m.chipClip.clippingRect = [0, -10, 992, 90]
    m.bones = m.top.findNode("bones")
    m.resumeRow = m.top.findNode("resumeRow")
    m.resumeDef = invalid
    m.list = m.top.findNode("list")
    m.listH = 728
    m.status = m.top.findNode("status")
    m.title.font.size = 56
    m.zone = "grid"
    m.filter = ""
    m.chipIndex = 0
    m.chips = []
    m.shown = []
    m.autoFocus = true
    m.repeatTimer = m.top.createChild("Timer")
    m.repeatTimer.observeField("fire", "onRepeat")
    m.held = 0
    m.logo.observeField("loadStatus", "onLogo")
    m.top.observeField("focusedChild", "onFocusChange")
end sub

sub onInfo()
    m.global.setField("uiAct", "StreamsScreen.onInfo")
    info = m.top.info
    if info = invalid then return
    m.filter = ""
    m.chipIndex = 1
    m.zone = "grid"
    m.autoFocus = true
    m.bg.uri = Txt(info.background)
    m.logo.visible = false
    m.title.visible = true
    Cjk_Text(m.title, Txt(info.title))
    m.logo.uri = Txt(info.logo)
    m.code.text = Txt(info.code)
    m.code.color = "0xB3B3B3FF"
    if info.isEpisode = true then m.code.font.size = 44 else m.code.font.size = 32
    Cjk_Text(m.epTitle, Txt(info.episodeTitle))
    m.shown = []
    m.list.visible = false
    buildChips()
    updateStatus()
end sub

function Txt(v as dynamic) as string
    if v = invalid then return ""
    if GetInterface(v, "ifString") <> invalid then return v
    return ""
end function

sub onLogo()
    m.global.setField("uiAct", "StreamsScreen.onLogo")
    if m.logo.loadStatus = "ready" and m.logo.uri <> ""
        m.logo.visible = true
        m.title.visible = false
    end if
end sub

sub onStreams()
    m.global.setField("uiAct", "StreamsScreen.onStreams")
    buildChips()
    buildGrid()
end sub

function streamList() as object
    list = m.top.streams
    if type(list) <> "roArray" then list = []
    return list
end function

sub buildChips()
    m.global.setField("uiAct", "StreamsScreen.buildChips")
    m.resumeRow.removeChildrenIndex(m.resumeRow.getChildCount(), 0)
    m.resumeDef = invalid
    resume = Txt(m.top.resume)
    if resume <> ""
        text = L("Continuar en ") + resume
        if m.top.fromStart then text = L("Desde el inicio")
        m.resumeDef = makeChip(m.resumeRow, { id: "resume", label: text }, 0)
    end if
    ' The button to start over takes a line of its own, above the filters.
    drop = 0
    if resume <> "" then drop = 80
    m.chipClip.translation = [800, 128 + drop]
    m.list.translation = [816, 224 + drop]
    m.bones.translation = [816, 224 + drop]
    m.listH = 728 - drop
    defs = [{ id: "refresh", label: "", icon: "pkg:/images/ic_replay.png" }, { id: "all", label: L("Todos") }]
    order = []
    seen = {}
    for each st in streamList()
        name = Txt(st.addon)
        if name <> "" and not seen.DoesExist(name)
            seen[name] = true
            order.Push(name)
        end if
    end for
    if m.filter <> "" and not seen.DoesExist(m.filter) then m.filter = ""
    was = ""
    if m.chipIndex < m.chips.Count() and m.chipIndex >= 0 then was = Txt(m.chips[m.chipIndex].value)
    ' An add-on that is still looking has a dim name, and loses it if it finds nothing.
    if m.top.loading and type(m.top.waiting) = "roArray"
        for each name in m.top.waiting
            if name <> "" and not seen.DoesExist(name)
                seen[name] = false
                order.Push(name)
            end if
        end for
    end if
    for each name in order
        defs.Push({ id: "addon", value: name, label: name, waiting: not seen[name] })
    end for
    if was <> ""
        m.chipIndex = 1
        for i = 0 to defs.Count() - 1
            if Txt(defs[i].value) = was then m.chipIndex = i
        end for
    end if
    if m.chipIndex >= defs.Count() then m.chipIndex = defs.Count() - 1
    m.chipsGroup.removeChildrenIndex(m.chipsGroup.getChildCount(), 0)
    m.chips = []
    x = 0
    for each d in defs
        c = makeChip(m.chipsGroup, d, x)
        m.chips.Push(c)
        x = x + c.width + 24
    end for
    paintChips()
end sub

function makeChip(parent as object, d as object, x as integer) as object
    g = parent.createChild("Group")
    g.translation = [x, 0]
    pill = g.createChild("Poster")
    pill.uri = "pkg:/images/pill64.9.png"
    pill.height = 64
    w = 0
    if Txt(d.icon) <> ""
        icon = g.createChild("Poster")
        icon.uri = d.icon.Replace("/images/", "/images/s/").Replace(".png", "_34.png")
        icon.width = 34
        icon.height = 34
        icon.translation = [21, 15]
        d.icon = icon
        w = 76
    else
        label = g.createChild("Label")
        label.font = "font:SmallBoldSystemFont"
        label.font.size = 28
        Cjk_Text(label, d.label)
        label.height = 64
        label.vertAlign = "center"
        label.translation = [30, 0]
        w = Int(label.boundingRect().width) + 60
        if w < 90 then w = 90
        d.text = label
    end if
    pill.width = w
    d.pill = pill
    d.group = g
    d.width = w
    d.x = x
    return d
end function

sub paintChip(d as object, focused as boolean, selected as boolean)
    if focused
        bg = m.top.accent
        fg = Ui_Ink(bg)
    else if selected
        bg = "0xFFFFFFFF"
        fg = "0x0C0C0FFF"
    else
        bg = "0x26262BE6"
        fg = "0xF2F2F2FF"
    end if
    d.pill.blendColor = bg
    if d.waiting = true then d.group.opacity = 0.5 else d.group.opacity = 1
    if d.text <> invalid then d.text.color = fg
    if type(d.icon) = "roSGNode" then d.icon.blendColor = fg
end sub

sub paintChips()
    m.global.setField("uiAct", "StreamsScreen.paintChips")
    if m.chips = invalid then return
    active = m.top.isInFocusChain()
    if m.resumeDef <> invalid then paintChip(m.resumeDef, active and m.zone = "resume", false)
    for i = 0 to m.chips.Count() - 1
        d = m.chips[i]
        selected = (d.id = "all" and m.filter = "") or (d.id = "addon" and d.value = m.filter)
        paintChip(d, active and m.zone = "chips" and i = m.chipIndex, selected)
    end for
    shift = 0
    if m.chips.Count() > 0
        idx = m.chipIndex
        if idx < 0 then idx = 0
        d = m.chips[idx]
        if d.x + d.width > 984 then shift = d.x + d.width - 984
    end if
    m.chipsGroup.translation = [-shift, 0]
    m.list.active = active and m.zone = "grid"
end sub

sub buildGrid(keep = true as boolean)
    streams = streamList()
    info = m.top.info
    atTop = false
    showLogo = true
    if info <> invalid
        atTop = Txt(info.place) = "top"
        if info.showLogo <> invalid then showLogo = info.showLogo
    end if
    previous = -1
    current = m.list.index
    if keep and current >= 0 and current < m.shown.Count() then previous = m.shown[current]
    m.shown = []
    items = []
    target = 0
    for i = 0 to streams.Count() - 1
        s = streams[i]
        if m.filter = "" or Txt(s.addon) = m.filter
            if i = previous then target = m.shown.Count()
            m.shown.Push(i)
            items.Push(s)
        end if
    end for
    m.list.config = { items: items, w: 960, h: m.listH, index: target, showLogo: showLogo, top: atTop, current: -1, keep: keep }
    m.list.visible = items.Count() > 0
    if m.shown.Count() > 0 and m.autoFocus and m.top.isInFocusChain() then m.zone = "grid"
    updateStatus()
    paintChips()
end sub

sub updateStatus()
    m.global.setField("uiAct", "StreamsScreen.updateStatus")
    total = streamList().Count()
    if m.shown.Count() = 0
        m.status.visible = true
        if m.top.loading
            m.status.visible = false
        else if total > 0
            m.status.text = L("No hay fuentes de este addon.")
        else if Txt(m.top.note) <> ""
            m.status.text = m.top.note
        else
            m.status.text = L("Ninguno de tus addons devolvió fuentes para este título.")
        end if
    else
        m.status.visible = false
    end if
    showBones()
end sub

sub onWaiting()
    if m.top.loading then buildChips()
end sub

' Empty cards while nothing has been found yet.
sub showBones()
    m.bones.visible = m.top.loading and m.shown.Count() = 0
    if not m.bones.visible or m.bones.getChildCount() > 0 then return
    for i = 0 to 2
        for each r in [[0, 0, 960, 200, "0x1E1E1EFF"], [32, 36, 420, 28, "0x333333FF"], [32, 84, 640, 20, "0x2B2B2BFF"], [32, 120, 160, 40, "0x2B2B2BFF"], [864, 52, 64, 64, "0x2B2B2BFF"]]
            p = m.bones.createChild("Poster")
            p.uri = "pkg:/images/chip12.9.png"
            p.width = r[2]
            p.height = r[3]
            p.translation = [r[0], r[1] + i * 240]
            p.blendColor = r[4]
        end for
    end for
end sub

sub onFocusChange()
    m.global.setField("uiAct", "StreamsScreen.onFocusChange")
    m.repeatTimer.control = "stop"
    if m.top.hasFocus() and m.zone = "grid" and m.shown.Count() = 0 then m.zone = "chips"
    paintChips()
end sub

' Left and Right change the add-on from anywhere in the list, as on Android TV.
sub Filter_Step(d as integer)
    n = m.chipIndex + d
    if n < 0 or n >= m.chips.Count() then return
    m.chipIndex = n
    c = m.chips[n]
    if c.id <> "refresh"
        want = ""
        if c.id = "addon" then want = c.value
        if want <> m.filter
            m.filter = want
            buildGrid(false)
        end if
    end if
    paintChips()
end sub

sub Chip_ToFilter()
    for i = 0 to m.chips.Count() - 1
        c = m.chips[i]
        if (c.id = "all" and m.filter = "") or (c.id = "addon" and c.value = m.filter) then m.chipIndex = i
    end for
end sub

function List_Move(d as integer) as boolean
    n = m.list.index + d
    if n < 0 or n >= m.shown.Count() then return false
    m.list.index = n
    return true
end function

sub onRepeat()
    if m.held = 0 or m.zone <> "grid" or not m.top.hasFocus() then return
    if not List_Move(m.held) then return
    m.repeatTimer.duration = 0.13
    m.repeatTimer.control = "start"
end sub

sub playIndex(index as integer)
    if index < 0 or index >= m.shown.Count() then return
    m.top.event = { type: "play", index: m.shown[index] }
end sub

sub focusZone(zone as string)
    m.zone = zone
    if zone <> "grid" then m.autoFocus = false
    paintChips()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "StreamsScreen.onKeyEvent")
    m.repeatTimer.control = "stop"
    m.held = 0
    if not press then return false
    if key = "back"
        m.top.event = { type: "back" }
        return true
    end if
    if m.zone = "grid" and m.shown.Count() = 0 then focusZone("chips")
    if m.zone = "grid"
        if key = "up" or key = "down"
            d = 1
            if key = "up" then d = -1
            if List_Move(d)
                m.held = d
                m.repeatTimer.duration = 0.45
                m.repeatTimer.control = "start"
            else if d = -1
                Chip_ToFilter()
                focusZone("chips")
            end if
        else if key = "left" or key = "right"
            Chip_ToFilter()
            d = 1
            if key = "left" then d = -1
            if m.chipIndex + d >= 1 then Filter_Step(d)
        else if key = "OK"
            playIndex(m.list.index)
        else
            return false
        end if
        return true
    end if
    m.autoFocus = false
    if m.zone = "resume"
        if key = "down"
            focusZone("chips")
        else if key = "OK"
            m.top.event = { type: "toggleStart" }
        end if
        return true
    end if
    if key = "left"
        Filter_Step(-1)
    else if key = "right"
        Filter_Step(1)
    else if key = "up"
        if m.resumeDef <> invalid then focusZone("resume")
    else if key = "down"
        if m.shown.Count() > 0 then focusZone("grid")
    else if key = "OK"
        if m.chips[m.chipIndex].id = "refresh"
            m.top.event = { type: "refresh" }
        else if m.shown.Count() > 0
            focusZone("grid")
        end if
    end if
    return true
end function
