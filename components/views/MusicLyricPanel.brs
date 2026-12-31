sub init()
    for each id in ["clip", "lines", "notice", "credit", "hint", "readMark", "slide", "move"]
        m[id] = m.top.findNode(id)
    end for
    Iptv_SetFont(m.notice, 26, false)
    Iptv_SetFont(m.credit, 18, false)
    Iptv_SetFont(m.hint, 18, true)
    Cjk_Text(m.hint, L("Arriba / Abajo para leer"))
    m.pool = []
    m.rows = []
    m.current = -2
    m.readAt = 0
    m.readOffset = 0
    m.ready = false
    onLyricsLayout()
    onLyricsData()
end sub

' The heights fit whole lines around the one that's sung.
sub onLyricsLayout()
    m.w = 880
    m.h = 236
    m.bodySize = 25
    m.activeSize = 33
    m.anchor = 42
    if m.top.expanded
        m.w = 1260
        m.h = 744
        m.bodySize = 36
        m.activeSize = 54
        m.anchor = 290
    end if
    m.clip.clippingRect = [0, 0, m.w, m.h]
    m.notice.width = m.w - 40
    m.notice.translation = [0, 12]
    m.hint.width = m.w
    m.hint.translation = [0, m.h + 12]
    m.credit.translation = [0, m.h + 12]
    m.readMark.translation = [-12, 0]
    m.readMark.height = m.h
    if m.ready
        m.readOffset = 0
        MuLP_Window(m.current, false)
    end if
end sub

sub onLyricsData()
    m.slide.control = "stop"
    m.lines.visible = false
    m.credit.visible = false
    m.top.canScroll = false
    m.rows = []
    m.ready = false
    m.current = -2
    m.readAt = 0
    m.readOffset = 0
    result = m.top.result
    status = "idle"
    if result <> invalid then status = result.status
    lines = []
    if status = "ready"
        lines = MuL_Shown(result.lines, result.timed)
        if lines.Count() = 0 then status = "unreadable"
    end if
    m.notice.visible = status <> "ready"
    if status = "ready"
        m.timed = result.timed
        if m.timed
            m.rows = lines
        else
            m.rows = [{ ms: 0, text: L("Estas letras no están sincronizadas."), note: true }]
            m.rows.Append(lines)
        end if
        m.ready = true
        Cjk_Text(m.credit, Str_Of(result.source))
        m.credit.visible = m.credit.text <> ""
        m.lines.visible = true
        if m.timed then onLyricsPosition() else MuLP_Window(-1, false)
    else
        text = L("Reproduce una canción para ver su letra.")
        if status = "loading" then text = L("Cargando letras…")
        if status = "empty" then text = L("No se encontraron letras para esta canción.")
        if status = "unreadable" then text = L("Esta letra tiene caracteres que este Roku no puede mostrar.")
        if status = "failed" then text = L("No se pudieron cargar las letras.")
        Cjk_Text(m.notice, text)
    end if
    onLyricsFocus()
end sub

sub onLyricsPosition()
    if not m.ready or not m.timed then return
    current = MuL_Line(m.rows, m.top.positionMs)
    if current = m.current then return
    animate = m.current >= -1 and Abs(current - m.current) = 1
    MuLP_Window(current, animate)
end sub

sub onLyricsFocus()
    m.readMark.visible = m.top.reading and m.top.canScroll
    m.hint.visible = m.top.canScroll
    m.hint.color = "0x9A9AA6FF"
    if m.top.reading then m.hint.color = "0xFFFFFFFF"
end sub

' Labels are recycled only on a cue change or a reader key press. The viewport
' holds at most 22 rows, including the overlap needed by the slide animation.
function MuLP_Row(idx as integer, slot as integer, current as integer) as integer
    if slot >= m.pool.Count()
        label = m.lines.createChild("Label")
        label.wrap = true
        m.pool.Push({ label: label })
    end if
    cell = m.pool[slot]
    label = cell.label
    row = m.rows[idx]
    active = idx = current and row.text <> ""
    note = row.note = true
    size = m.bodySize
    if active then size = m.activeSize
    if note then size = 20
    if cell.size <> size or cell.active <> active or cell.text <> row.text or cell.w <> m.w
        Iptv_SetFont(label, size, active)
        label.width = m.w
        Cjk_Text(label, row.text)
        cell.size = size
        cell.active = active
        cell.text = row.text
        cell.w = m.w
        cell.h = Int(label.boundingRect().height + 0.99) + 10
        if cell.h < size + 12 then cell.h = size + 12
        if row.text = "" then cell.h = 22
    end if
    ink = "0xD1D1D1FF"
    if note then ink = "0x9A9AA6FF"
    if m.timed
        ink = "0xA8A8A8FF"
        if idx < current then ink = "0x777777FF"
        if active then ink = "0xFFFFFFFF"
    end if
    label.color = ink
    label.visible = row.text <> ""
    return cell.h
end function

sub MuLP_Window(current as integer, animate as boolean)
    oldY = invalid
    if animate and m.rowY <> invalid and current >= 0 then oldY = m.rowY[current.ToStr()]
    previous = m.current
    m.current = current
    m.slide.control = "stop"
    m.lines.translation = [0, 0]
    y = -m.readOffset
    first = m.readAt
    center = 0
    if m.timed
        center = current
        if center < 0 then center = 0
        first = center
        y = m.anchor
    end if
    m.rowY = {}
    slot = 0
    over = 160
    if m.top.expanded then over = 280
    for i = first to m.rows.Count() - 1
        m.rowY[i.ToStr()] = y
        h = MuLP_Row(i, slot, current)
        m.pool[slot].label.translation = [0, y]
        if not m.timed and i = first then m.firstH = h
        y += h
        slot++
        if y >= m.h + over or slot >= 22 then exit for
    end for
    m.bottom = y
    if not m.timed then m.top.canScroll = m.readAt > 0 or m.readOffset > 0 or y > m.h
    if m.timed
        y = m.anchor
        for i = center - 1 to 0 step -1
            if y < -over or slot >= 22 then exit for
            y -= MuLP_Row(i, slot, current)
            m.rowY[i.ToStr()] = y
            m.pool[slot].label.translation = [0, y]
            slot++
        end for
    end if
    for i = slot to m.pool.Count() - 1
        m.pool[i].label.visible = false
    end for
    if animate and oldY = invalid and previous >= 0 and current >= 0
        prevY = m.rowY[previous.ToStr()]
        if prevY <> invalid then oldY = 2 * m.anchor - prevY
    end if
    if oldY <> invalid then MuLP_Slide(oldY - m.anchor)
    onLyricsFocus()
end sub

sub MuLP_Slide(delta as integer)
    if delta = 0 or Abs(delta) > m.h then return
    m.lines.translation = [0, delta]
    m.move.keyValue = [[0, delta], [0, 0]]
    m.slide.control = "start"
end sub

function MuLP_Step(by as integer) as boolean
    if not m.top.canScroll then return false
    if by < 0 and m.readAt = 0 and m.readOffset = 0 then return false
    ' Very long single lines, as well as normal stanzas, remain readable.
    amount = 58
    if m.top.expanded then amount = 82
    if by > 0
        if m.bottom <= m.h then return true
        if amount > m.bottom - m.h then amount = m.bottom - m.h
        m.readOffset += amount
        while m.readOffset >= m.firstH and m.readAt < m.rows.Count() - 1
            m.readOffset -= m.firstH
            m.readAt++
            MuLP_Window(-1, false)
        end while
    else
        if m.readOffset = 0
            m.readAt--
            MuLP_Window(-1, false)
            m.readOffset = m.firstH
        end if
        if amount > m.readOffset then amount = m.readOffset
        m.readOffset -= amount
    end if
    MuLP_Window(-1, false)
    return true
end function
