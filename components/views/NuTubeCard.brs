' A video, channel or playlist: 316 x 264.
sub init()
    for each id in ["body", "frame", "mask", "art", "round", "face", "badgeBg", "badge", "track", "bar", "ring", "cue", "name", "sub"]
        m[id] = m.top.findNode(id)
    end for
    m.name.font.size = 26
    m.sub.font.size = 21
    m.badge.font.size = 22
    Mask_Apply(m.mask, 316, 178)
    Mask_Apply(m.round, 150, 150)
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid or not item.hasField("nu") then return
    d = item.nu
    channel = d.kind = "channel"
    m.videoCard = d.kind = "video"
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
    if channel then text = L("Canal")
    if d.kind = "playlist" and text = "" then text = L("Listas")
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
        m.badge.translation = [304 - w, 124]
        m.badgeBg.translation = [304 - w, 124]
    end if
    at = ToInt(d.at, 0)
    total = ToInt(d.d, 0)
    part = m.videoCard and d.live <> true and at > 0 and total > 0
    m.track.visible = part
    m.bar.visible = part
    if part
        if at > total then at = total
        m.bar.width = 300 * at / total
    end if
    onFocus()
end sub

sub onFocus()
    on = m.top.itemHasFocus and m.top.rowHasFocus
    if m.top.rowListHasFocus = false then on = false
    repeats = 0
    if on then repeats = -1
    if m.name.repeatCount <> repeats then m.name.repeatCount = repeats
    m.ring.visible = on
    m.cue.visible = on and m.videoCard = true
    if m.global.hasField("accent")
        m.ring.blendColor = m.global.accent
        m.bar.color = m.global.accent
    end if
end sub

sub onSize()
    if m.body = invalid or m.top.width <= 0 then return
    ' Grow the card without growing fixed-height row labels or overlapping rows.
    m.body.scale = [m.top.width / 316, 1]
end sub
