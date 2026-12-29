' One source: its name, everything the add-on says about it, its badges, and
' the add-on at the right, as on Android TV.

sub init()
    m.ring = m.top.findNode("ring")
    m.bg = m.top.findNode("bg")
    m.name = m.top.findNode("name")
    m.desc = m.top.findNode("desc")
    m.addonLogo = m.top.findNode("addonLogo")
    m.addonName = m.top.findNode("addonName")
    m.badges = m.top.findNode("badges")
    m.name.font.size = 30
    m.desc.font.size = 24
    m.addonName.font.size = 21
    m.images = []
end sub

sub onData()
    m.global.setField("uiAct", "StreamCard.onData")
    d = m.top.data
    if type(d) <> "roAssociativeArray" then return
    m.bg.width = d.w
    m.bg.height = d.h
    m.ring.width = d.w + 8
    m.ring.height = d.h + 8
    textW = d.textW
    m.name.width = textW
    m.name.maxLines = d.nameLines
    Cjk_Text(m.name, d.name)
    m.desc.width = textW
    m.desc.maxLines = d.descLines
    Cjk_Text(m.desc, d.desc)
    m.desc.visible = d.desc <> ""
    buildBadges(d)
    if d.now then addNow()

    nameH = Int(m.name.boundingRect().height)
    descH = 0
    if d.desc <> "" then descH = Int(m.desc.boundingRect().height) + 8
    badgeH = 0
    if d.hasBadges then badgeH = 46
    y = Int((d.h - nameH - descH - badgeH) / 2)
    if d.hasBadges and d.top
        m.badges.translation = [32, y]
        y = y + badgeH
    end if
    m.name.translation = [32, y]
    m.desc.translation = [32, y + nameH + 8]
    if d.hasBadges and not d.top then m.badges.translation = [32, y + nameH + descH + 12]

    m.addonLogo.visible = d.logo <> ""
    right = d.w - 32
    Cjk_Text(m.addonName, d.addon)
    if d.logo <> ""
        m.addonLogo.uri = d.logo
        m.addonLogo.translation = [right - 64, Int(d.h / 2) - 50]
        m.addonName.translation = [right - 180, Int(d.h / 2) + 22]
    else
        m.addonName.translation = [right - 180, Int(d.h / 2) - 14]
    end if
    onFocus()
end sub

sub addNow()
    ac = "0xF5F5F5FF"
    if m.global.hasField("accent") and CardText(m.global.accent) <> "" then ac = m.global.accent
    addChip(L("Reproduciendo"), ac, Ui_Ink(ac))
end sub

function CardText(v as dynamic) as string
    if v = invalid then return ""
    if GetInterface(v, "ifString") <> invalid then return v
    return ""
end function

sub buildBadges(item as object)
    m.badges.removeChildrenIndex(m.badges.getChildCount(), 0)
    m.images = []
    m.cursor = 0
    hasImages = false
    if type(item.badges) = "roArray"
        for each b in item.badges
            if CardText(b.i) <> ""
                img = m.badges.createChild("Poster")
                img.height = 34
                img.width = 34
                img.loadDisplayMode = "scaleToFit"
                img.loadHeight = 68
                img.translation = [m.cursor, 0]
                img.observeField("loadStatus", "onBadgeLoaded")
                img.uri = b.i
                m.images.Push(img)
                m.cursor = m.cursor + 34 + 10
                hasImages = true
            else
                addChip(CardText(b.n), CardText(b.c), CardText(b.t))
            end if
        end for
    end if
    if type(item.chips) = "roArray" and not hasImages
        for each c in item.chips
            addChip(c, "", "")
        end for
    end if
end sub

sub addChip(text as string, color as string, textColor as string)
    if text = "" then return
    g = m.badges.createChild("Group")
    g.translation = [m.cursor, 0]
    pill = g.createChild("Poster")
    pill.uri = "pkg:/images/pill34.9.png"
    pill.height = 34
    if color <> "" then pill.blendColor = color else pill.blendColor = "0xFFFFFF26"
    label = g.createChild("Label")
    label.font = "font:SmallestBoldSystemFont"
    label.font.size = 20
    Cjk_Text(label, text)
    label.height = 34
    label.vertAlign = "center"
    label.translation = [14, 0]
    if textColor <> "" then label.color = textColor else label.color = "0xFFFFFFFF"
    w = Int(label.boundingRect().width) + 28
    pill.width = w
    m.cursor = m.cursor + w + 10
end sub

sub onBadgeLoaded(event as object)
    m.global.setField("uiAct", "StreamCard.onBadgeLoaded")
    img = event.getRoSGNode()
    if img.loadStatus <> "ready" or img.bitmapHeight <= 0 then return
    target = Int(img.bitmapWidth * 34 / img.bitmapHeight)
    if target < 20 then target = 20
    if target > 200 then target = 200
    img.width = target
    Badges_Layout()
end sub

sub Badges_Layout()
    x = 0
    for i = 0 to m.badges.getChildCount() - 1
        child = m.badges.getChild(i)
        child.translation = [x, 0]
        if child.subtype() = "Poster"
            w = child.width
        else
            w = child.getChild(0).width
        end if
        x = x + Int(w) + 10
    end for
    m.cursor = x
end sub

sub onFocus()
    m.ring.visible = m.top.focused
    if m.global.hasField("accent") and CardText(m.global.accent) <> "" then m.ring.blendColor = m.global.accent
    if m.top.focused then m.bg.blendColor = "0x2A2A2AFF" else m.bg.blendColor = "0x1E1E1EFF"
end sub
