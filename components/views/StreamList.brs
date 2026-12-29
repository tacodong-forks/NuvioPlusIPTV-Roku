' A list of sources with cards as tall as their text. Only the cards on screen
' exist; the screen that owns the list handles the remote.

sub init()
    m.slots = []
    for i = 0 to 7
        m.slots.Push({ node: m.top.createChild("StreamCard"), row: -1 })
    end for
    m.rows = []
    m.scroll = 0
    m.gap = 16
end sub

sub onConfig()
    m.global.setField("uiAct", "StreamList.onConfig")
    c = m.top.config
    if type(c) <> "roAssociativeArray" then return
    m.w = c.w
    m.h = c.h
    m.top.clippingRect = [-10, -10, m.w + 20, m.h + 10]
    m.rows = []
    textW = m.w - 64 - 212
    y = 0
    for i = 0 to c.items.Count() - 1
        s = c.items[i]
        name = Stream_Tidy(Str_Of(s.name))
        addon = Str_Of(s.addon)
        if name = "" then name = addon
        desc = Stream_Tidy(Str_Of(s.desc))
        if desc = name then desc = ""
        logo = ""
        if c.showLogo then logo = Str_Of(s.logo)
        chips = s.chips
        if type(chips) <> "roArray" then chips = []
        badges = s.badges
        if type(badges) <> "roArray" then badges = []
        now = i = c.current
        row = { w: m.w, textW: textW, name: name, desc: desc, addon: addon, logo: logo, chips: chips, badges: badges, now: now, top: c.top }
        row.hasBadges = chips.Count() > 0 or badges.Count() > 0 or now
        row.nameLines = Stream_Lines(name, Int(textW / 16), 3)
        row.descLines = Stream_Lines(desc, Int(textW / 12.5), 7)
        row.h = Stream_Height(row.nameLines, row.descLines, row.hasBadges)
        row.y = y
        y = y + row.h + m.gap
        m.rows.Push(row)
    end for
    m.total = y - m.gap
    for each s in m.slots
        s.row = -1
        s.node.visible = false
    end for
    if not Bool_Of(c.keep, false) then m.scroll = 0
    m.top.index = c.index
    paint()
end sub

sub paint()
    n = m.rows.Count()
    at = m.top.index
    if n = 0 or at < 0 or at >= n then return
    r = m.rows[at]
    ' A bit of the next card shows that there's more.
    peek = 70
    if r.y - peek < m.scroll then m.scroll = r.y - peek
    if r.y + r.h + peek > m.scroll + m.h then m.scroll = r.y + r.h + peek - m.h
    if m.scroll > m.total - m.h then m.scroll = m.total - m.h
    if m.scroll < 0 then m.scroll = 0
    used = {}
    for i = 0 to n - 1
        r = m.rows[i]
        if r.y > m.scroll + m.h then exit for
        if r.y + r.h >= m.scroll
            s = m.slots[i mod m.slots.Count()]
            used[(i mod m.slots.Count()).ToStr()] = true
            if s.row <> i
                s.row = i
                s.node.data = r
            end if
            s.node.translation = [0, r.y - m.scroll]
            s.node.focused = m.top.active and i = at
            s.node.visible = true
        end if
    end for
    for i = 0 to m.slots.Count() - 1
        if not used.DoesExist(i.ToStr()) then m.slots[i].node.visible = false
    end for
end sub
