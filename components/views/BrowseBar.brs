sub init()
    m.holder = m.top.findNode("buttonsHolder")
    m.cells = []
    m.top.observeField("focusedChild", "paint")
end sub

sub paint()
    buttons = m.top.buttons
    if buttons = invalid then return
    x = 0
    for i = 0 to buttons.Count() - 1
        spec = buttons[i]
        if i = m.cells.Count()
            b = Mui_Box(m.holder, "pkg:/images/pill60.9.png")
            b.label = b.g.createChild("Label")
            b.label.font = "font:SmallBoldSystemFont"
            b.label.font.size = 25
            b.label.height = 50
            b.label.vertAlign = "center"
            b.label.horizAlign = "center"
            b.label.translation = [12, 0]
            m.cells.Push(b)
        end if
        b = m.cells[i]
        w = spec.w
        if w = invalid then w = 250
        if spec.x <> invalid then x = spec.x
        y = 0
        if spec.y <> invalid then y = spec.y
        b.g.visible = true
        b.g.translation = [x, y]
        Mui_SizeBox(b, w, 50)
        fill = Mui_Color("card")
        ink = "0xFFFFFFFF"
        focused = m.top.hasFocus() and i = m.top.cursor
        if spec.on = true
            fill = Mui_Color("accent")
            ink = Ui_Ink(fill)
        else if focused
            fill = Mui_Color("focus")
        end if
        Mui_PaintBox(b, fill, focused)
        Cjk_Text(b.label, spec.label)
        b.label.width = w - 24
        b.label.color = ink
        x = x + w + 16
    end for
    for i = buttons.Count() to m.cells.Count() - 1
        m.cells[i].g.visible = false
    end for
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press or m.top.buttons.Count() = 0 then return false
    at = m.top.cursor
    buttons = m.top.buttons
    y = buttons[at].y
    if y = invalid then y = 0
    if key = "left" or key = "right"
        by = 1
        if key = "left" then by = -1
        dest = at + by
        if dest < 0 or dest >= buttons.Count() then return false
        yy = buttons[dest].y
        if yy = invalid then yy = 0
        if yy <> y then return key = "right"
        m.top.cursor = dest
    else if key = "OK"
        m.top.event = buttons[at].id
    else if key = "down" or key = "up"
        best = -1
        distance = 9999
        for i = 0 to buttons.Count() - 1
            yy = buttons[i].y
            if yy = invalid then yy = 0
            delta = yy - y
            if key = "up" then delta = -delta
            if delta > 0 and delta < distance
                best = i
                distance = delta
            end if
        end for
        if best >= 0 then m.top.cursor = best else m.top.event = key
    else
        return false
    end if
    return true
end function
