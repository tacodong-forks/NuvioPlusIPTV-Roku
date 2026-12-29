' Shared look of the pages that follow Android TV's Modern Interface: colors,
' round top buttons and focus outlines. Sizes are pixels on the 1920 x 1080 page.
' Needs Ink.brs and IptvPrefs.brs in the same component.

function Mui_Color(name as string) as string
    if name = "accent"
        if m.global.hasField("accent") and Len(m.global.accent) >= 8 then return m.global.accent
        return "0xF5F5F5FF"
    end if
    if name = "bg" then return "0x0D0D0DFF"
    if name = "sheer" then return "0x1A1A1AFF"
    if name = "card" then return "0x242424FF"
    if name = "raised" then return "0x2D2D2DFF"
    if name = "focus" then return "0x4F4F4FFF"
    if name = "line" then return "0x2E2E2EFF"
    if name = "track" then return "0x444444FF"
    if name = "dim" then return "0x808080FF"
    if name = "live" then return "0xFF5A5FFF"
    if name = "liveBg" then return "0x3F2427FF"
    if name = "star" then return "0xF5B041FF"
    if name = "scrim" then return "0x000000CC"
    if name = "veil" then return "0x0000008C"
    return "0xFFFFFFFF"
end function

' A rounded box with a 4 px outline around it for focus.
function Mui_Box(parent as object, image as string) as object
    g = parent.createChild("Group")
    ring = g.createChild("Poster")
    ring.uri = image
    ring.translation = [-4, -4]
    ring.visible = false
    bg = g.createChild("Poster")
    bg.uri = image
    return { g: g, ring: ring, bg: bg }
end function

sub Mui_SizeBox(box as object, w as integer, h as integer)
    box.ring.width = w + 8
    box.ring.height = h + 8
    box.bg.width = w
    box.bg.height = h
end sub

' fill: a solid color, or the outline would show through.
sub Mui_PaintBox(box as object, fill as string, focused as boolean)
    box.bg.blendColor = fill
    box.ring.visible = focused
    if focused then box.ring.blendColor = Mui_Color("accent")
end sub

' A round top button: only its icon, and its name too while selected or focused.
function Mui_Button(parent as object, icon as string, text as string, h = 62 as integer) as object
    b = Mui_Box(parent, "pkg:/images/pill60.9.png")
    s = Int(h * 0.46)
    b.h = h
    b.s = s
    b.icon = b.g.createChild("Poster")
    b.icon.uri = icon
    b.icon.width = s
    b.icon.height = s
    b.label = b.g.createChild("Label")
    Iptv_SetFont(b.label, 23, false)
    b.label.height = h
    b.label.vertAlign = "center"
    b.label.text = text
    tw = Int(b.label.boundingRect().width)
    if tw < 10 then tw = Len(text) * 13
    b.tw = tw
    return b
end function

' Returns the width it takes.
function Mui_PaintButton(b as object, selected as boolean, focused as boolean) as integer
    open = selected or focused
    w = b.h
    x = Int((b.h - b.s) / 2)
    if open
        x = 20
        w = 20 + b.s + 12 + b.tw + 22
    end if
    Mui_SizeBox(b, w, b.h)
    b.icon.translation = [x, Int((b.h - b.s) / 2)]
    b.label.translation = [x + b.s + 12, 0]
    b.label.visible = open
    fill = Mui_Color("card")
    ink = "0xFFFFFFFF"
    if selected
        fill = Mui_Color("accent")
        ink = Ui_Ink(fill)
    else if focused
        fill = Mui_Color("focus")
    end if
    Mui_PaintBox(b, fill, focused)
    b.icon.blendColor = ink
    b.label.color = ink
    return w
end function
