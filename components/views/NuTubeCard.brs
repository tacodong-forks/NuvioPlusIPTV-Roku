' A video, channel or playlist: 400 x 330.
sub init()
    for each id in ["frame", "mask", "art", "round", "face", "badgeBg", "badge", "track", "bar", "ring", "name", "sub"]
        m[id] = m.top.findNode(id)
    end for
    m.name.font.size = 24
    m.sub.font.size = 21
    m.badge.font.size = 21
    Mask_Apply(m.mask, 400, 225)
    Mask_Apply(m.round, 150, 150)
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid or not item.hasField("nu") then return
    d = item.nu
    channel = d.kind = "channel"
    m.mask.visible = not channel
    m.round.visible = channel
    if channel
        m.art.uri = ""
        m.face.uri = Str_Of(d.p)
        m.name.horizAlign = "center"
    else
        m.face.uri = ""
        m.art.uri = Str_Of(d.p)
        m.name.horizAlign = "left"
    end if
    m.sub.horizAlign = m.name.horizAlign
    Cjk_Text(m.name, Str_Glyphs(Str_Of(d.t), true))
    ' The channel's name can be long: views and age stay on the same line after it.
    about = Str_Of(d.c)
    if about <> "" and Str_Of(d.n) <> "" then about = about + "  ·  "
    Cjk_Text(m.sub, Str_Glyphs(about + Str_Of(d.n), true))
    text = Str_Of(d.l)
    color = "0x0C0C0FE0"
    if d.live = true
        text = L("EN VIVO")
        color = "0xD32F2FFF"
    end if
    m.badge.visible = text <> ""
    m.badgeBg.visible = text <> ""
    if text <> ""
        m.badge.width = 0
        m.badge.text = text
        w = m.badge.boundingRect().width + 22
        if w < 44 then w = 44
        m.badge.width = w
        m.badgeBg.width = w
        m.badgeBg.blendColor = color
        m.badge.translation = [390 - w, 170]
        m.badgeBg.translation = [390 - w, 170]
    end if
    at = ToInt(d.at, 0)
    total = ToInt(d.d, 0)
    part = at > 0 and total > 0
    m.track.visible = part
    m.bar.visible = part
    if part
        if at > total then at = total
        m.bar.width = 376 * at / total
    end if
    onFocus()
end sub

sub onFocus()
    on = m.top.itemHasFocus and m.top.rowHasFocus
    if m.top.rowListHasFocus = false then on = false
    m.ring.visible = on
    if m.global.hasField("accent")
        m.ring.blendColor = m.global.accent
        m.bar.color = m.global.accent
    end if
end sub
