' The live chat of a live video over the picture, newest at the bottom. It never has
' the focus, so the remote stays with the player.

function NuC_Look() as object
    p = NuSt_Prefs()
    look = { place: "center_end", size: "medium", text: "FFFFFF", name: "9BB8FF", back: 50 }
    if type(p.chat) = "roAssociativeArray"
        for each k in p.chat
            look[k] = p.chat[k]
        end for
    end if
    return look
end function

sub NuC_Toggle()
    m.chatOn = not m.chatOn
    if m.chatOn
        m.chatLines = []
        NuC_Paint()
        NuP_Ask("chat", { kind: "chat", token: m.details.chat })
    else
        NuC_Stop()
    end if
end sub

sub NuC_Stop()
    m.chatOn = false
    m.chat.visible = false
    m.chatLines = []
    NuP_StopTask("chat")
end sub

sub NuC_Add(lines as object)
    for each one in lines
        m.chatLines.Push(one)
    end for
    while m.chatLines.Count() > 40
        m.chatLines.Shift()
    end while
    NuC_Paint()
end sub

sub NuC_Paint()
    m.chat.visible = m.chatOn
    if not m.chatOn then return
    look = NuC_Look()
    w = 640
    size = 24
    count = 12
    if look.size = "small"
        w = 500
        size = 22
        count = 8
    else if look.size = "large"
        w = 840
        size = 28
        count = 16
    end if
    m.chatRows.removeChildrenIndex(m.chatRows.getChildCount(), 0)
    y = 0
    if m.chatLines.Count() = 0
        lb = NuC_Line({ who: "", t: L("Esperando el chat...") }, look, size, w)
        y = lb.boundingRect().height
    end if
    first = m.chatLines.Count() - count
    if first < 0 then first = 0
    for i = first to m.chatLines.Count() - 1
        lb = NuC_Line(m.chatLines[i], look, size, w)
        lb.translation = [0, y]
        y = y + lb.boundingRect().height + 8
    end for
    ' A very full chat loses its oldest lines rather than leaving the screen.
    high = 48
    low = 1032
    if m.bar.visible
        high = 150
        low = m.line.translation[1] - 40
    end if
    room = low - high - 32
    while y > room and m.chatRows.getChildCount() > 1
        gone = m.chatRows.getChild(0).boundingRect().height + 8
        m.chatRows.removeChildIndex(0)
        for i = 0 to m.chatRows.getChildCount() - 1
            c = m.chatRows.getChild(i)
            c.translation = [0, c.translation[1] - gone]
        end for
        y = y - gone
    end while
    h = y + 32
    m.chatBack.width = w
    m.chatBack.height = h
    m.chatBack.opacity = ToInt(look.back, 50) / 100
    x = (1920 - w) / 2
    if Right(look.place, 6) = "_start" then x = 48
    if Right(look.place, 4) = "_end" then x = 1872 - w
    ' Beside the drawer that changes its look.
    if m.panel.visible and x + w > 1176 then x = 1176 - w
    top = (low + high - h) / 2
    if Left(look.place, 3) = "top" then top = high
    if Left(look.place, 6) = "bottom" then top = low - h
    m.chat.translation = [x, top]
end sub

function NuC_Line(one as object, look as object, size as integer, w as integer) as object
    text = Str_Glyphs(one.t, true).Replace("<", " ")
    who = Str_Glyphs(one.who, true).Replace("<", " ")
    lb = m.chatRows.createChild("MultiStyleLabel")
    if lb = invalid
        lb = m.chatRows.createChild("Label")
        Iptv_SetFont(lb, size, false)
        lb.color = "0x" + look.text + "FF"
        lb.text = who + "  " + text
    else
        plain = "font:MediumSystemFont"
        bold = "font:MediumBoldSystemFont"
        if Cjk_Available() and Cjk_HasHan(who + text)
            plain = "pkg:/fonts/cjk.ttf"
            bold = plain
        end if
        lb.drawingStyles = { "who": { "fontUri": bold, "fontSize": size, "color": "#" + look.name + "FF" }, "default": { "fontUri": plain, "fontSize": size, "color": "#" + look.text + "FF" } }
        lb.text = text
        if who <> "" then lb.text = "<who>" + who + "</who>  " + text
    end if
    lb.wrap = true
    lb.maxLines = 2
    lb.width = w - 40
    return lb
end function
