' The drawer at the right edge of NuTube's player, as on Android TV: a title and
' rows as high as their text. The video stays in view beside it.
sub init()
    for each id in ["back", "title", "subtitle", "clip", "rows", "busy", "empty", "note", "held"]
        m[id] = m.top.findNode(id)
    end for
    m.title.font.size = 36
    m.subtitle.font.size = 25
    m.empty.font.size = 28
    m.note.font.size = 23
    m.busy.poster.uri = "pkg:/images/c/spinner56.png"
    m.busy.poster.width = 56
    m.busy.poster.height = 56
    m.held.observeField("fire", "onHeld")
    m.nodes = []
    m.items = []
    m.index = 0
    m.key = ""
    m.quiet = false
end sub

' c.act "open": title, subtitle, note, items, focus, wide, busy, empty, cards, modern.
' "more": items to add. "rows": the same rows with other texts. "busy": on.
function NuL_Do(c as object) as dynamic
    if c.act = "open"
        NuL_Open(c)
    else if c.act = "more"
        for each it in c.items
            m.items.Push(it)
            NuL_Row(it)
        end for
        m.busy.visible = false
        if c.empty <> invalid then m.emptyText = c.empty
        NuL_Empty()
        NuL_Paint()
        if c.items.Count() = 0 then m.near = -1
    else if c.act = "rows"
        ' The same row keeps the focus when others come before it.
        was = ""
        if m.index < m.items.Count() then was = Str_Of(m.items[m.index].id)
        m.items = c.items
        for i = 0 to m.items.Count() - 1
            if was <> "" and Str_Of(m.items[i].id) = was
                m.index = i
                exit for
            end if
        end for
        m.rows.removeChildrenIndex(m.rows.getChildCount(), 0)
        m.nodes = []
        m.height = 0
        for each it in m.items
            NuL_Row(it)
        end for
        NuL_Paint()
    else if c.act = "quiet"
        ' Without a row in focus while the keys go elsewhere.
        m.quiet = c.on
        NuL_Paint()
    else if c.act = "where"
        return m.index
    else if c.act = "release"
        NuL_Release()
    end if
    return invalid
end function

sub NuL_Open(c as object)
    NuL_Release()
    m.w = 720
    if c.wide = true then m.w = 880
    if c.w <> invalid then m.w = c.w
    m.modern = c.modern = true
    m.back.color = "0x141414F7"
    if m.modern then m.back.color = Mui_Mix(Mui_Color("bg"), Mui_Color("card"), 0.35)
    m.cards = c.cards = true
    m.emptyText = Str_Of(c.empty)
    m.top.translation = [1920 - m.w, 0]
    m.back.width = m.w
    inner = m.w - 96
    y = 48
    m.title.width = inner
    Cjk_Text(m.title, Str_Glyphs(Str_Of(c.title), true))
    m.title.translation = [48, y]
    y = y + m.title.boundingRect().height + 8
    m.subtitle.width = inner
    Cjk_Text(m.subtitle, Str_Glyphs(Str_Of(c.subtitle), true))
    if m.subtitle.text <> ""
        m.subtitle.translation = [48, y]
        y = y + m.subtitle.boundingRect().height + 4
    end if
    y = Int(y + 20)
    bottom = 1040
    m.note.text = Str_Of(c.note)
    if m.note.text <> ""
        m.note.translation = [48, 1020]
        m.note.width = inner
        bottom = 1004
    end if
    ' Room at the edges for the outline of the row in focus.
    m.view = bottom - y
    m.clip.translation = [0, y]
    m.clip.clippingRect = [0, 0, m.w, m.view]
    m.empty.translation = [48, y + 12]
    m.empty.width = inner
    m.busy.translation = [m.w / 2 - 28, y + 60]
    m.busy.visible = c.busy = true
    m.items = []
    m.index = 0
    m.scroll = 0
    m.near = -1
    NuL_Do({ act: "rows", items: c.items })
    if c.focus <> invalid then m.index = c.focus
    NuL_Empty()
    NuL_Paint()
end sub

sub NuL_Empty()
    m.empty.visible = m.items.Count() = 0 and not m.busy.visible and m.emptyText <> ""
    Cjk_Text(m.empty, m.emptyText)
end sub

' id, t; d under it; v at the right; on: ticked; lines; pic: a video's picture;
' plain: only text.
sub NuL_Row(it as object)
    n = Mui_Box(m.rows, "pkg:/images/row.9.png")
    x = 28
    w = m.w - 64 - 56
    v = invalid
    tick = invalid
    if Str_Of(it.pic) <> ""
        p = n.g.createChild("Poster")
        p.translation = [12, 12]
        p.width = 192
        p.height = 108
        p.loadWidth = 192
        p.loadHeight = 108
        p.loadDisplayMode = "scaleToZoom"
        p.uri = it.pic
        x = 224
        w = w - 196
    end if
    if it.on <> invalid or Str_Of(it.v) <> ""
        side = 0
        if it.on = true
            tick = n.g.createChild("Poster")
            tick.uri = "pkg:/images/ic_check.png"
            tick.width = 32
            tick.height = 32
            tick.blendColor = Mui_Color("accent")
            side = 44
        end if
        if Str_Of(it.v) <> ""
            v = NuL_Text(n.g, it.v, 26, false, 1)
            v.color = "0xB3B3B3FF"
            wide = v.boundingRect().width
            if wide > w / 2 then wide = w / 2
            v.width = wide + 2
            v.translation = [m.w - 64 - 28 - side - wide, 0]
            side = side + wide + 20
        end if
        if side = 0 then side = 44
        w = w - side
    end if
    lines = 2
    if it.lines <> invalid then lines = it.lines
    size = 28
    if m.modern then size = 30
    t = NuL_Text(n.g, Str_Of(it.t), size, m.modern, lines)
    t.width = w
    h = t.boundingRect().height
    d = invalid
    if Str_Of(it.d) <> ""
        d = NuL_Text(n.g, it.d, 22, false, 1)
        d.color = "0xA6A6AEFF"
        d.width = w
        h = h + 6 + d.boundingRect().height
    end if
    high = Int(h) + 34
    if high < 72 then high = 72
    if Str_Of(it.pic) <> "" and high < 132 then high = 132
    y = Int((high - h) / 2)
    t.translation = [x, y]
    if d <> invalid then d.translation = [x, y + t.boundingRect().height + 6]
    if v <> invalid
        v.height = high
        v.vertAlign = "center"
    end if
    if tick <> invalid then tick.translation = [m.w - 64 - 28 - 32, Int((high - 32) / 2)]
    Mui_SizeBox(n, m.w - 64, high)
    n.selected = it.on = true
    n.y = m.height
    n.h = high
    n.g.translation = [32, n.y + 8]
    gap = 4
    if m.cards then gap = 12
    m.height = m.height + high + gap
    m.nodes.Push(n)
end sub

function NuL_Text(parent as object, text as string, size as integer, bold as boolean, lines as integer) as object
    lb = parent.createChild("Label")
    Iptv_SetFont(lb, size, bold)
    lb.wrap = lines > 1
    lb.maxLines = lines
    lb.color = "0xFFFFFFFF"
    Cjk_Text(lb, Str_Glyphs(text, true))
    return lb
end function

sub NuL_Paint()
    if m.index > m.items.Count() - 1 then m.index = m.items.Count() - 1
    if m.index < 0 then m.index = 0
    if m.items.Count() = 0 then return
    ' The row in focus is kept inside, with a part of the next one in view.
    f = m.nodes[m.index]
    if f.y + f.h + 90 > m.scroll + m.view then m.scroll = f.y + f.h + 90 - m.view
    if f.y - 60 < m.scroll then m.scroll = f.y - 60
    if m.scroll > m.height + 16 - m.view then m.scroll = m.height + 16 - m.view
    if m.scroll < 0 then m.scroll = 0
    m.rows.translation = [0, -m.scroll]
    for i = 0 to m.nodes.Count() - 1
        n = m.nodes[i]
        n.g.visible = n.y + n.h > m.scroll - 20 and n.y < m.scroll + m.view
        on = i = m.index and not m.quiet
        n.bg.visible = on or m.cards or (m.modern and n.selected)
        fill = "0x222222FF"
        if m.modern and n.selected then fill = Mui_Mix(Mui_Color("bg"), Mui_Color("accent"), 0.16)
        if on then fill = Mui_Color("focus")
        Mui_PaintBox(n, fill, on and not m.modern)
    end for
    ' Asked once for each length of the list.
    if m.index >= m.items.Count() - 4 and m.near <> m.items.Count()
        m.near = m.items.Count()
        m.top.event = { act: "near" }
    end if
end sub

sub NuL_Release()
    m.key = ""
    m.held.control = "stop"
end sub

' The remote only says when a key goes down and up, so holding it is counted here.
sub onHeld()
    m.global.setField("uiAct", "NuTubePanel.onHeld")
    if m.key = "" or not m.top.isInFocusChain() then return
    NuL_Move(m.key)
    m.held.duration = 0.12
    m.held.control = "start"
end sub

sub NuL_Move(key as string)
    by = 1
    if key = "up" then by = -1
    if key = "rewind" then by = -5
    if key = "fastforward" then by = 5
    at = m.index + by
    if at > m.items.Count() - 1 then at = m.items.Count() - 1
    if at < 0 then at = 0
    if at = m.index then return
    m.index = at
    NuL_Paint()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NuTubePanel.onKeyEvent")
    NuL_Release()
    if not press then return true
    if m.global.hasField("activity") then m.global.activity = true
    if key = "back"
        m.top.event = { act: "back" }
    else if key = "up" or key = "down" or key = "rewind" or key = "fastforward"
        NuL_Move(key)
        m.key = key
        m.held.duration = 0.4
        m.held.control = "start"
    else if key = "play"
        m.top.event = { act: "play" }
    else if m.index < m.items.Count()
        it = m.items[m.index]
        if key = "OK"
            m.top.event = { act: "pick", id: Str_Of(it.id), index: m.index }
        else if key = "left" or key = "right"
            m.top.event = { act: key, id: Str_Of(it.id), index: m.index }
        end if
    end if
    return true
end function
