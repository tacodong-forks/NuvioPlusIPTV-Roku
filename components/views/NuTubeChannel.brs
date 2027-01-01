' One line of the channel list beside Subscriptions: 284 x 60.
sub init()
    for each id in ["back", "round", "face", "name", "allIcon"]
        m[id] = m.top.findNode(id)
    end for
    m.name.font.size = 25
    Mask_Apply(m.round, 44, 44)
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid or not item.hasField("chosen") then return
    pic = item.pic
    m.round.visible = pic <> ""
    m.face.uri = pic
    x = 24
    if pic <> "" then x = 64
    m.allIcon.visible = pic = ""
    m.name.translation = [x, 0]
    m.name.width = 266 - x
    Cjk_Text(m.name, Str_Glyphs(item.title, true))
    onFocus()
end sub

' White for the line with the focus, grey for the channel that's shown.
sub onFocus()
    item = m.top.itemContent
    if item = invalid or not item.hasField("chosen") then return
    on = m.top.itemHasFocus and m.top.listHasFocus
    fill = "0xFFFFFF24"
    if on
        fill = "0xF5F5F5FF"
        if m.global.hasField("accent") then fill = m.global.accent
    end if
    wide = m.top.listHasFocus
    m.name.visible = wide
    m.back.width = 60
    if wide then m.back.width = 284
    m.back.visible = on or item.chosen
    m.back.blendColor = fill
    if on
        m.name.color = Ui_Ink(fill)
    else if item.chosen
        m.name.color = "0xFFFFFFFF"
    else
        m.name.color = "0xC8C8D0FF"
    end if
    m.allIcon.color = m.name.color
end sub
