sub init()
    m.list = m.top.findNode("list")
    m.index = 0
    m.nodes = []
    m.top.observeField("focusedChild", "paint")
end sub

sub build()
    m.global.setField("uiAct", "DiscoverBar.build")
    m.list.removeChildrenIndex(m.list.getChildCount(), 0)
    m.nodes = []
    chips = m.top.chips
    if chips = invalid then chips = []
    x = 0
    for each c in chips
        g = m.list.createChild("Group")
        g.translation = [x, 0]
        frame = Mui_Box(g, "pkg:/images/card.9.png")
        Mui_SizeBox(frame, 564, 88)
        cap = g.createChild("Label")
        cap.translation = [28, 10]
        cap.width = 470
        cap.height = 30
        cap.vertAlign = "center"
        cap.font = "font:SmallSystemFont"
        cap.font.size = 24
        cap.text = c.label
        value = g.createChild("Label")
        value.translation = [28, 41]
        value.width = 470
        value.height = 35
        value.vertAlign = "center"
        value.font = "font:SmallBoldSystemFont"
        value.font.size = 27
        Cjk_Text(value, c.value)
        chev = g.createChild("Poster")
        chev.uri = "pkg:/images/s/chevron_36.png"
        chev.width = 28
        chev.height = 28
        chev.rotation = -1.5708
        chev.scaleRotateCenter = [14, 14]
        chev.translation = [508, 30]
        m.nodes.Push({ frame: frame, cap: cap, value: value, chev: chev })
        x = x + 584
    end for
    if m.index >= m.nodes.Count() then m.index = 0
    paint()
end sub

sub paint()
    m.global.setField("uiAct", "DiscoverBar.paint")
    focused = m.top.isInFocusChain()
    for i = 0 to m.nodes.Count() - 1
        n = m.nodes[i]
        on = focused and i = m.index
        fill = Mui_Color("card")
        if on then fill = Mui_Color("focus")
        Mui_PaintBox(n.frame, fill, on)
        n.cap.color = "0xB0B0B0FF"
        n.value.color = "0xFFFFFFFF"
        n.chev.blendColor = "0xB0B0B0FF"
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "DiscoverBar.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    if key = "left"
        if m.index > 0
            m.index = m.index - 1
            paint()
        else
            m.top.event = { type: "left" }
        end if
        return true
    else if key = "right"
        if m.index < m.nodes.Count() - 1 then m.index = m.index + 1
        paint()
        return true
    else if key = "down"
        m.top.event = { type: "down" }
        return true
    else if key = "up"
        return true
    else if key = "OK"
        chips = m.top.chips
        if chips <> invalid and m.index < chips.Count() then m.top.event = { type: "pick", id: chips[m.index].id }
        return true
    end if
    return false
end function
