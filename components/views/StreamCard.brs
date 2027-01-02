' One source: its name, everything the add-on says about it, its badges, and
' the add-on at the right, in Android TV's measures.

sub init()
    m.ring = m.top.findNode("ring")
    m.bg = m.top.findNode("bg")
    m.texts = m.top.findNode("texts")
    m.addonLogo = m.top.findNode("addonLogo")
    m.addonName = m.top.findNode("addonName")
    m.badgeClip = m.top.findNode("badgeClip")
    m.badges = m.top.findNode("badges")
    m.addonName.font.size = 20
    ' A plain label and, for text with signs Roku's font doesn't have, one that mixes fonts.
    m.name = textPair("font:MediumBoldSystemFont", 32, "0xFFFFFFFF", 48)
    m.desc = textPair("font:SmallestSystemFont", 24, "0xB3B3B3FF", 32)
end sub

function textPair(font as string, size as integer, color as string, line as integer) as object
    plain = m.texts.createChild("Label")
    plain.font = font
    plain.font.size = size
    plain.color = color
    plain.wrap = true
    plain.text = "X"
    plain.lineSpacing = line - Int(plain.boundingRect().height)
    return { plain: plain, rich: invalid, font: font, size: size, color: color, line: line, gap: plain.lineSpacing }
end function

sub showText(t as object, text as string, mark as string, w as integer, lines as integer, y as integer)
    useRich = mark <> ""
    if useRich and t.rich = invalid
        t.rich = m.texts.createChild("MultiStyleLabel")
        if t.rich <> invalid
            t.rich.drawingStyles = Rich_Styles(t.font, t.size, t.color)
            t.rich.wrap = true
            t.rich.text = "<s>" + Chr(9635) + "</s>X"
            t.rich.lineSpacing = t.line - Int(t.rich.boundingRect().height)
        end if
    end if
    if t.rich = invalid then useRich = false
    node = t.plain
    if useRich then node = t.rich
    t.plain.visible = not useRich and text <> ""
    if t.rich <> invalid then t.rich.visible = useRich
    node.width = w
    node.maxLines = lines
    node.translation = [32, y + Int(t.gap / 2)]
    if useRich then node.text = mark else Cjk_Text(node, text)
end sub

sub onData()
    m.global.setField("uiAct", "StreamCard.onData")
    d = m.top.data
    if type(d) <> "roAssociativeArray" then return
    m.bg.width = d.w
    m.bg.height = d.h
    m.ring.width = d.w + 8
    m.ring.height = d.h + 8
    m.badgeClip.clippingRect = [0, 0, d.textW, 40]
    buildBadges(d)

    nameH = d.nameLines * 48
    descH = 0
    if d.descLines > 0 then descH = d.descLines * 32 + 8
    badgeH = 0
    if d.hasBadges then badgeH = 52
    y = Int((d.h - nameH - descH - badgeH) / 2)
    if d.hasBadges and d.top
        m.badgeClip.translation = [32, y]
        y = y + badgeH
    end if
    showText(m.name, d.name, d.markName, d.textW, d.nameLines, y)
    showText(m.desc, d.desc, d.markDesc, d.textW, d.descLines, y + nameH + 8)
    if d.hasBadges and not d.top then m.badgeClip.translation = [32, y + nameH + descH + 12]

    m.addonLogo.visible = d.logo <> ""
    m.addonName.visible = d.side > 0
    right = d.w - 32
    m.addonName.width = d.side
    Cjk_Text(m.addonName, d.addon)
    at = Int(d.h / 2) - 14
    if d.logo <> ""
        m.addonLogo.uri = d.logo
        m.addonLogo.translation = [right - 64, Int(d.h / 2) - 50]
        at = Int(d.h / 2) + 22
    end if
    m.addonName.translation = [right - d.side, at]
    onFocus()
end sub

function CardText(v as dynamic) as string
    if v = invalid then return ""
    if GetInterface(v, "ifString") <> invalid then return v
    return ""
end function

sub buildBadges(item as object)
    m.badges.removeChildrenIndex(m.badges.getChildCount(), 0)
    m.cursor = 0
    if item.now
        ac = "0xF5F5F5FF"
        if m.global.hasField("accent") and CardText(m.global.accent) <> "" then ac = m.global.accent
        addChip(L("Reproduciendo"), ac, Ui_Ink(ac), "")
    end if
    for each c in item.chips
        addChip(c, "", "", "")
    end for
    for each b in item.badges
        if CardText(b.i) <> "" then addImage(b)
    end for
    if item.size <> "" then addChip(L("TAMAÑO {0}").Replace("{0}", item.size), "", "", "")
    ' A picture the Roku already has is ready, and wider, before the next badge is added.
    placeBadges()
end sub

sub placeBadges()
    x = 0
    for i = 0 to m.badges.getChildCount() - 1
        child = m.badges.getChild(i)
        child.translation = [x, 0]
        x = x + child.wide + 8
    end for
end sub

' The pack's picture, on its colour when the pack asks for a filled badge.
sub addImage(b as object)
    g = chipBox(68, CardText(b.c), CardText(b.b), CardText(b.s) = "filled")
    img = g.createChild("Poster")
    img.height = 32
    img.width = 68
    img.loadDisplayMode = "scaleToFit"
    img.loadHeight = 64
    img.loadWidth = 368
    img.translation = [6, 4]
    img.observeField("loadStatus", "onBadgeLoaded")
    img.uri = b.i
end sub

function chipBox(inner as integer, color as string, border as string, filled as boolean) as object
    g = m.badges.createChild("Group")
    g.addFields({ wide: inner + 12 })
    g.translation = [m.cursor, 0]
    if border <> "" then addPill(g, border, 0)
    if filled and color <> ""
        if border <> "" then addPill(g, color, 2) else addPill(g, color, 0)
    else if border <> ""
        addPill(g, "0x1E1E1EFF", 2)
    end if
    m.cursor = m.cursor + g.wide + 8
    return g
end function

sub addPill(g as object, color as string, inset as integer)
    pill = g.createChild("Poster")
    pill.addFields({ inset: inset })
    pill.uri = "pkg:/images/chip12.9.png"
    pill.blendColor = color
    pill.translation = [inset, inset]
    pill.width = g.wide - inset * 2
    pill.height = 40 - inset * 2
end sub

sub addChip(text as string, color as string, textColor as string, border as string)
    if text = "" then return
    if color = "" then color = "0x0A0C0CFF"
    label = CreateObject("roSGNode", "Label")
    label.font = "font:SmallestBoldSystemFont"
    label.font.size = 20
    Cjk_Text(label, text)
    label.height = 40
    label.vertAlign = "center"
    label.translation = [12, 0]
    if textColor <> "" then label.color = textColor else label.color = "0xFFFFFFFF"
    g = chipBox(Int(label.boundingRect().width) + 12, color, border, true)
    g.appendChild(label)
end sub

sub onBadgeLoaded(event as object)
    m.global.setField("uiAct", "StreamCard.onBadgeLoaded")
    img = event.getRoSGNode()
    if img.loadStatus <> "ready" or img.bitmapHeight <= 0 then return
    target = Int(img.bitmapWidth * 32 / img.bitmapHeight)
    if target < 68 then target = 68
    if target > 184 then target = 184
    img.width = target
    g = img.getParent()
    if g = invalid then return
    g.wide = target + 12
    for i = 0 to g.getChildCount() - 1
        child = g.getChild(i)
        if child.hasField("inset") then child.width = g.wide - child.inset * 2
    end for
    placeBadges()
end sub

sub onFocus()
    m.ring.visible = m.top.focused
    if m.global.hasField("accent") and CardText(m.global.accent) <> "" then m.ring.blendColor = m.global.accent
end sub
