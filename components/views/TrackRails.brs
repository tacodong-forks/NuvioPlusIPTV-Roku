' Audio and subtitle menus over the picture, laid out like Android TV's:
' languages, subtitles and their style side by side; audio tracks in one column.
' Moving through the languages shows their subtitles; only OK selects one.

sub init()
    m.heading = m.top.findNode("heading")
    m.group = m.top.findNode("rails")
    m.empty = m.top.findNode("empty")
    Iptv_SetFont(m.heading, 46, true)
    Iptv_SetFont(m.empty, 27, false)
    m.empty.text = L("No se encontraron subtítulos")
    m.repeatTimer = m.top.findNode("repeatTimer")
    m.repeatTimer.observeField("fire", "onRepeat")
    m.zone = ""
    m.kind = ""
end sub

sub onData()
    m.global.setField("uiAct", "TrackRails.onData")
    d = m.top.data
    if type(d) <> "roAssociativeArray" then return
    keepZone = ""
    keepKey = ""
    keepValue = ""
    if Bool_Of(d.refresh, false) and m.kind = Str_Of(d.kind)
        ' More subtitles arrived: stay where the viewer is.
        keepZone = m.zone
        if m.kind = "subs"
            keepKey = Str_Of(m.langs[m.langIdx].key)
            rows = Opt_Rows()
            if rows.Count() > 0 then keepValue = Str_Of(rows[m.optIdx].value)
        end if
    end if
    m.kind = Str_Of(d.kind)
    m.heading.text = Str_Of(d.title)
    m.group.removeChildrenIndex(m.group.getChildCount(), 0)
    m.empty.visible = false
    if m.kind = "audio"
        m.audio = d.audio
        m.optIdx = Checked_Index(m.audio)
        n = m.audio.Count()
        if n > 7 then n = 7
        top = 940 - n * 104
        m.heading.translation = [104, top - 84]
        m.optRail = Rail_Make(104, top, 888, 96, 8, 7, "")
        m.zone = "audio"
    else
        m.heading.translation = [104, 44]
        m.langs = d.langs
        m.tracks = d.tracks
        m.style = d.style
        m.delay = Str_Of(d.delay)
        m.langIdx = Checked_Index(m.langs)
        want = Str_Of(d.lang)
        if keepKey <> "" then want = keepKey
        for i = 0 to m.langs.Count() - 1
            if want <> "" and m.langs[i].key = want then m.langIdx = i
        end for
        m.optIdx = Checked_Index(Opt_Rows())
        rows = Opt_Rows()
        for i = 0 to rows.Count() - 1
            if keepValue <> "" and rows[i].value = keepValue then m.optIdx = i
        end for
        m.langRail = Rail_Make(104, 176, 400, 76, 8, 7, L("Idiomas"))
        m.optRail = Rail_Make(532, 176, 600, 100, 8, 5, L("Subtítulos"))
        m.empty.translation = [552, 196]
        Style_Make(1160, 176)
        m.zone = "lang"
        if Any_Checked(rows) then m.zone = "opt"
        if keepZone <> "" then m.zone = keepZone
        if Str_Of(d.zone) = "style" then m.zone = "style"
    end if
    Paint()
end sub

function Checked_Index(rows as object) as integer
    for i = 0 to rows.Count() - 1
        if Bool_Of(rows[i].checked, false) then return i
    end for
    return 0
end function

function Any_Checked(rows as object) as boolean
    for each r in rows
        if Bool_Of(r.checked, false) then return true
    end for
    return false
end function

function Opt_Rows() as object
    if m.kind = "audio" then return m.audio
    list = m.tracks[m.langs[m.langIdx].key]
    if type(list) <> "roArray" then return []
    return list
end function

' ---- Columns

function Rail_Make(x as integer, y as integer, w as integer, h as integer, gap as integer, count as integer, title as string) as object
    r = { x: x, y: y, w: w, h: h, gap: gap, count: count, first: 0, slots: [] }
    r.g = m.group.createChild("Group")
    if title <> ""
        t = r.g.createChild("Label")
        Iptv_SetFont(t, 26, true)
        t.text = title
        t.color = "0xB3B3B3FF"
        t.translation = [x + 4, y - 46]
    end if
    for i = 0 to count - 1
        b = Mui_Box(r.g, "pkg:/images/card.9.png")
        Mui_SizeBox(b, w, h)
        b.gap = b.g.createChild("Poster")
        b.gap.uri = "pkg:/images/card.9.png"
        b.gap.blendColor = "0x000000FF"
        b.gap.translation = [-4, -4]
        b.gap.width = w + 8
        b.gap.height = h + 8
        b.g.removeChild(b.gap)
        b.g.insertChild(b.gap, 1)
        b.title = b.g.createChild("Label")
        Iptv_SetFont(b.title, 28, false)
        b.meta = b.g.createChild("Label")
        Iptv_SetFont(b.meta, 22, false)
        b.side = b.g.createChild("Label")
        Iptv_SetFont(b.side, 22, false)
        b.side.horizAlign = "right"
        b.side.height = h
        b.side.vertAlign = "center"
        b.tick = b.g.createChild("Poster")
        b.tick.uri = "pkg:/images/s/ic_check_32.png"
        b.tick.width = 32
        b.tick.height = 32
        b.tick.translation = [w - 54, Int((h - 32) / 2)]
        b.g.translation = [x, y + i * (h + gap)]
        r.slots.Push(b)
    end for
    return r
end function

sub Rail_Paint(r as object, rows as object, index as integer, active as boolean, browsed as boolean)
    if index < r.first then r.first = index
    if index > r.first + r.count - 1 then r.first = index - r.count + 1
    if r.first > rows.Count() - r.count then r.first = rows.Count() - r.count
    if r.first < 0 then r.first = 0
    for i = 0 to r.count - 1
        b = r.slots[i]
        row = r.first + i
        b.g.visible = row < rows.Count()
        if b.g.visible
            d = rows[row]
            on = Bool_Of(d.checked, false)
            focused = active and row = index
            fill = "0x00000000"
            ink = "0xFFFFFFFF"
            soft = "0xB3B3B3FF"
            if on
                fill = Mui_Color("accent")
                ink = Ui_Ink(fill)
                soft = Left(ink, 8) + "C8"
            else if focused
                fill = "0x1A1A1AFF"
            else if browsed and row = index
                fill = "0xFFFFFF24"
            end if
            Mui_PaintBox(b, fill, focused)
            ' A dark gap, or the outline would not show around the selected one.
            b.gap.visible = on and focused
            b.ring.translation = [-4, -4]
            b.ring.width = r.w + 8
            b.ring.height = r.h + 8
            if on and focused
                b.ring.translation = [-8, -8]
                b.ring.width = r.w + 16
                b.ring.height = r.h + 16
            end if
            meta = Str_Of(d.meta)
            side = Str_Of(d.badge)
            sideW = 0
            if side <> "" then sideW = 90
            tickW = 0
            if on then tickW = 48
            textW = r.w - 40 - sideW - tickW
            b.title.text = Str_Of(d.title)
            b.title.width = textW
            b.title.color = ink
            b.meta.visible = meta <> ""
            if meta <> ""
                b.title.height = 0
                b.title.vertAlign = "top"
                b.title.translation = [20, Int(r.h / 2) - 37]
                b.meta.text = meta
                b.meta.width = textW
                b.meta.color = soft
                b.meta.translation = [20, Int(r.h / 2) + 5]
            else
                b.title.height = r.h
                b.title.vertAlign = "center"
                b.title.translation = [20, 0]
            end if
            b.side.text = side
            b.side.color = soft
            b.side.width = 84
            b.side.translation = [r.w - 20 - 84 - tickW, 0]
            b.tick.visible = on
            b.tick.blendColor = ink
        end if
    end for
end sub

' ---- Style column

sub Style_Make(x as integer, y as integer)
    m.styleGroup = m.group.createChild("Group")
    t = m.styleGroup.createChild("Label")
    clip = m.styleGroup.createChild("Group")
    clip.translation = [x - 12, y - 8]
    clip.clippingRect = [-1, 0, 590, 872]
    m.styleRows = clip.createChild("Group")
    Iptv_SetFont(t, 26, true)
    t.text = L("Estilo de subtítulos")
    t.color = "0xB3B3B3FF"
    t.translation = [x + 4, y - 46]
    m.secs = [
        { id: "timing", kind: "button", name: L("Retraso") }
        { id: "subSize", field: "size", kind: "step", name: L("Tamaño"), values: ["small", "normal", "large", "xlarge"], names: [L("Pequeño"), "Normal", L("Grande"), L("Muy grande")], base: "normal" }
        { id: "subBold", field: "bold", kind: "toggle", name: L("Negritas") }
        { id: "subColor", field: "color", kind: "color", name: L("Color del texto"), values: ["white", "yellow", "cyan", "green", "gray"], inks: ["0xFFFFFFFF", "0xFFE14DFF", "0x6FE3FFFF", "0x7CFF8AFF", "0xCFCFCFFF"], base: "white" }
        { id: "subTextOpacity", field: "textOpacity", kind: "step", name: L("Opacidad del texto"), values: Opt_PercentValues(10), names: Opt_PercentNames(10), base: 100 }
        { id: "subBg", field: "bg", kind: "step", name: L("Fondo"), values: ["none", "soft", "solid"], names: [L("Sin fondo"), L("Semitransparente"), L("Negro")], base: "none" }
        { id: "subBgOpacity", field: "bgOpacity", kind: "step", name: L("Opacidad del fondo"), values: Opt_PercentValues(10), names: Opt_PercentNames(10), base: 0 }
        { id: "subEdge", field: "edge", kind: "step", name: L("Borde"), values: ["none", "shadow", "outline"], names: [L("Ninguno"), L("Sombra"), L("Contorno")], base: "shadow" }
        { id: "subOffset", field: "offset", kind: "step", name: L("Altura"), values: [0, 1, 2, 3, 4, 5, 6, 8, 10], names: ["0", "1", "2", "3", "4", "5", "6", "8", "10"], base: 0 }
        { id: "reset", kind: "button", name: L("Restablecer") }
    ]
    if m.secIdx = invalid then m.secIdx = 0
    m.colIdx = 0
    top = 8
    for each s in m.secs
        s.cells = []
        s.g = m.styleRows.createChild("Group")
        s.g.translation = [12, top]
        if s.kind = "button" or s.kind = "toggle"
            c = Cell_Make(s.g, 0, 0, 560, 62, "pkg:/images/card.9.png")
            c.text.horizAlign = "left"
            c.text.translation = [20, 0]
            c.side = c.g.createChild("Label")
            Iptv_SetFont(c.side, 26, false)
            c.side.width = 300
            c.side.height = 62
            c.side.horizAlign = "right"
            c.side.vertAlign = "center"
            c.side.translation = [240, 0]
            c.text.text = s.name
            s.cells.Push(c)
            top = top + 62 + 14
        else
            n = s.g.createChild("Label")
            Iptv_SetFont(n, 24, false)
            n.text = s.name
            n.color = "0xFFFFFFFF"
            n.translation = [4, 0]
            if s.kind = "color"
                for i = 0 to s.values.Count() - 1
                    s.cells.Push(Cell_Make(s.g, 4 + i * 72, 38, 56, 56, "pkg:/images/c/d60.png"))
                end for
            else
                a = Cell_Make(s.g, 0, 38, 72, 56, "pkg:/images/card.9.png")
                a.text.text = "−"
                b = Cell_Make(s.g, 488, 38, 72, 56, "pkg:/images/card.9.png")
                b.text.text = "+"
                s.cells = [a, b]
                s.value = s.g.createChild("Label")
                Iptv_SetFont(s.value, 26, false)
                s.value.width = 400
                s.value.height = 56
                s.value.horizAlign = "center"
                s.value.vertAlign = "center"
                s.value.color = "0xFFFFFFFF"
                s.value.translation = [80, 38]
            end if
            top = top + 94 + 14
        end if
        s.bottom = top
    end for
end sub

function Cell_Make(parent as object, x as integer, y as integer, w as integer, h as integer, image as string) as object
    c = Mui_Box(parent, image)
    Mui_SizeBox(c, w, h)
    c.g.translation = [x, y]
    c.text = c.g.createChild("Label")
    Iptv_SetFont(c.text, 28, false)
    c.text.width = w
    c.text.height = h
    c.text.horizAlign = "center"
    c.text.vertAlign = "center"
    return c
end function

function Style_At(s as object) as integer
    v = m.style[s.field]
    if s.id = "subBgOpacity" then v = Int((Opt_BackOpacity(m.style) + 5) / 10) * 10
    if s.id = "subTextOpacity" then v = Int((Opt_Opacity(v, 100) + 5) / 10) * 10
    if v = invalid or Str_Of(v) = "" and type(s.base) = "roString" then v = s.base
    for i = 0 to s.values.Count() - 1
        if Same_Value(s.values[i], v) then return i
    end for
    for i = 0 to s.values.Count() - 1
        if Same_Value(s.values[i], s.base) then return i
    end for
    return 0
end function

function Same_Value(a as dynamic, b as dynamic) as boolean
    if GetInterface(a, "ifString") <> invalid then return Str_Of(a) = Str_Of(b)
    return ToInt(a, -1) = ToInt(b, -2)
end function

function Style_On(s as object) as boolean
    return Bool_Of(m.style.bold, false)
end function

sub Style_Paint()
    row = m.secs[m.secIdx]
    offset = row.bottom - 856
    if offset < 0 then offset = 0
    m.styleRows.translation = [0, -offset]
    for i = 0 to m.secs.Count() - 1
        s = m.secs[i]
        here = m.zone = "style" and i = m.secIdx
        if s.kind = "button" or s.kind = "toggle"
            c = s.cells[0]
            on = s.kind = "toggle" and Style_On(s)
            fill = "0x1C1C1CFF"
            ink = "0xFFFFFFFF"
            if on
                fill = "0x4F4F4FFF"
                c.side.text = L("Activado")
            else if s.kind = "toggle"
                c.side.text = L("Desactivado")
            else if s.id = "timing"
                c.side.text = m.delay
            end if
            Mui_PaintBox(c, fill, here)
            c.text.color = ink
            c.side.color = "0xB3B3B3FF"
            if on then c.side.color = ink
        else
            at = Style_At(s)
            if s.value <> invalid then s.value.text = s.names[at]
            for j = 0 to s.cells.Count() - 1
                c = s.cells[j]
                focused = here and j = m.colIdx
                if s.kind = "color"
                    c.bg.blendColor = s.inks[j]
                    c.ring.visible = focused or j = at
                    c.ring.blendColor = "0x808080FF"
                    if focused then c.ring.blendColor = "0xFFFFFFFF"
                    d = 5
                    if focused then d = 9
                    c.ring.translation = [-d, -d]
                    c.ring.width = 56 + d * 2
                    c.ring.height = 56 + d * 2
                    c.bg.opacity = 1
                    if j <> at and not focused then c.bg.opacity = 0.7
                else
                    dead = (j = 0 and at = 0) or (j = 1 and at = s.values.Count() - 1)
                    fill = "0x1C1C1CFF"
                    if focused then fill = "0x2D2D2DFF"
                    Mui_PaintBox(c, fill, focused)
                    c.text.color = "0xFFFFFFFF"
                    if dead then c.text.color = "0x6A6A6AFF"
                end if
            end for
        end if
    end for
end sub

sub Style_Set(s as object, value as dynamic)
    m.style[s.field] = value
    if s.id = "subBg" then m.style.bgOpacity = -1
    m.top.event = { type: "style", key: s.id, value: value }
end sub

sub Style_Press()
    s = m.secs[m.secIdx]
    if s.id = "timing"
        m.top.event = { type: "timing" }
    else if s.id = "reset"
        m.top.event = { type: "styleReset", lang: m.langs[m.langIdx].key }
    else if s.id = "subBold"
        Style_Set(s, not Style_On(s))
    else if s.kind = "color"
        Style_Set(s, s.values[m.colIdx])
    else
        at = Style_At(s)
        if m.colIdx = 0 then at = at - 1 else at = at + 1
        if at >= 0 and at < s.values.Count() then Style_Set(s, s.values[at])
    end if
end sub

' ---- Remote

sub Paint()
    rows = Opt_Rows()
    if m.optIdx > rows.Count() - 1 then m.optIdx = rows.Count() - 1
    if m.optIdx < 0 then m.optIdx = 0
    if m.kind = "audio"
        Rail_Paint(m.optRail, rows, m.optIdx, true, false)
        return
    end if
    off = Str_Of(m.langs[m.langIdx].key) = "off"
    Rail_Paint(m.langRail, m.langs, m.langIdx, m.zone = "lang", true)
    m.optRail.g.visible = not off
    Rail_Paint(m.optRail, rows, m.optIdx, m.zone = "opt", false)
    m.empty.visible = off and m.langs.Count() = 1
    m.styleGroup.visible = not off
    m.styleGroup.opacity = 1
    if m.zone <> "style" then m.styleGroup.opacity = 0.6
    Style_Paint()
end sub

sub Move(d as integer)
    if m.zone = "lang"
        n = m.langIdx + d
        if n >= 0 and n < m.langs.Count()
            m.langIdx = n
            m.optRail.first = 0
            m.optIdx = Checked_Index(Opt_Rows())
        end if
    else if m.zone = "style"
        n = m.secIdx + d
        if n >= 0 and n < m.secs.Count()
            m.secIdx = n
            last = m.secs[n].cells.Count() - 1
            if m.colIdx > last then m.colIdx = last
        end if
    else
        n = m.optIdx + d
        if n >= 0 and n < Opt_Rows().Count() then m.optIdx = n
    end if
    Paint()
end sub

sub Go_Side(d as integer)
    if m.zone = "lang"
        if d > 0 and Opt_Rows().Count() > 0 then m.zone = "opt"
    else if m.zone = "opt"
        if d < 0
            m.zone = "lang"
        else
            m.zone = "style"
            m.colIdx = 0
        end if
    else if m.zone = "style"
        n = m.colIdx + d
        if n < 0
            m.zone = "opt"
        else if n < m.secs[m.secIdx].cells.Count()
            m.colIdx = n
        end if
    end if
    Paint()
end sub

sub Choose()
    if m.zone = "lang"
        if Str_Of(m.langs[m.langIdx].key) = "off"
            Mark("", "off")
            Paint()
            m.top.event = { type: "off" }
        else
            Go_Side(1)
        end if
    else if m.zone = "style"
        Style_Press()
        Paint()
    else
        rows = Opt_Rows()
        if rows.Count() = 0 then return
        value = Str_Of(rows[m.optIdx].value)
        if m.kind = "subs"
            Mark(value, Str_Of(m.langs[m.langIdx].key))
            Paint()
        end if
        m.top.event = { type: "track", value: value }
    end if
end sub

sub Mark(value as string, langKey as string)
    for each g in m.langs
        g.checked = g.key = langKey
    end for
    for each k in m.tracks
        for each t in m.tracks[k]
            t.checked = value <> "" and t.value = value
        end for
    end for
end sub

sub onRepeat()
    if m.held = invalid or m.held = 0 or not m.top.isInFocusChain() then return
    Move(m.held)
    m.repeatTimer.duration = 0.11
    m.repeatTimer.control = "start"
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "TrackRails.onKeyEvent")
    m.repeatTimer.control = "stop"
    m.held = 0
    if not press then return true
    if key = "back"
        m.top.event = { type: "close" }
    else if key = "up" or key = "down"
        m.held = 1
        if key = "up" then m.held = -1
        Move(m.held)
        m.repeatTimer.duration = 0.45
        m.repeatTimer.control = "start"
    else if key = "left"
        Go_Side(-1)
    else if key = "right"
        Go_Side(1)
    else if key = "OK"
        Choose()
    else if key = "play"
        m.top.event = { type: "play" }
    end if
    return true
end function
