' A list of sources with cards as tall as their text. Only the cards on screen
' exist; the screen that owns the list handles the remote.

sub init()
    m.slots = []
    for i = 0 to 7
        m.slots.Push({ node: m.top.createChild("StreamCard"), row: -1 })
    end for
    m.rows = []
    m.scroll = 0
    m.gap = 40
end sub

sub onConfig()
    m.global.setField("uiAct", "StreamList.onConfig")
    c = m.top.config
    if type(c) <> "roAssociativeArray" then return
    m.w = c.w
    m.h = c.h
    m.top.clippingRect = [-10, -10, m.w + 20, m.h + 10]
    m.rows = []
    signs = m.global.hasField("hasSigns") and m.global.hasSigns = true
    y = 0
    for i = 0 to c.items.Count() - 1
        s = c.items[i]
        addon = Str_Of(s.addon)
        name = Str_Of(s.shownName)
        desc = Str_Of(s.shownDesc)
        markName = ""
        markDesc = ""
        if signs
            markName = Str_Of(s.markName)
            markDesc = Str_Of(s.markDesc)
        else
            ' Lite has no font for the signs.
            name = Str_Lines(name)
            desc = Str_Lines(desc)
        end if
        if name = ""
            name = Str_Of(s.name)
            desc = Str_Of(s.desc)
        end if
        if name = "" then name = addon
        if desc = name
            desc = ""
            markDesc = ""
        end if
        logo = ""
        side = 0
        if c.showLogo
            logo = Str_Of(s.logo)
            side = Len(addon) * 11 + 4
            if side < 64 then side = 64
            if side > 260 then side = 260
        end if
        textW = m.w - 64
        if side > 0 then textW = textW - side - 32
        chips = s.chips
        if type(chips) <> "roArray" then chips = []
        badges = s.badges
        if type(badges) <> "roArray" then badges = []
        now = i = c.current
        row = { w: m.w, textW: textW, side: side, name: name, desc: desc, markName: markName, markDesc: markDesc, addon: addon, logo: logo, chips: chips, badges: badges, size: Str_Of(s.size), now: now, top: c.top }
        row.hasBadges = chips.Count() > 0 or badges.Count() > 0 or row.size <> "" or now
        row.nameLines = Stream_Lines(Stream_Seen(name, markName), Int(textW / 17), 6)
        row.descLines = Stream_Lines(Stream_Seen(desc, markDesc), Int(textW / 12.5), 14)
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

function Stream_Seen(text as string, mark as string) as string
    if mark <> "" and text <> "" then return Rich_Plain(mark)
    return text
end function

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
