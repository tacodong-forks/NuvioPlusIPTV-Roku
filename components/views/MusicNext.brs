' A song that comes next: 896 x 72.
sub init()
    for each id in ["bg", "ring", "art", "name", "sub", "length", "more"]
        m[id] = m.top.findNode(id)
    end for
    m.name.font.size = 24
    m.sub.font.size = 20
    m.length.font.size = 21
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid or not item.hasField("mu") then return
    d = item.mu
    m.art.uri = Mu_Sized(Str_Of(d.p), 120)
    Cjk_Text(m.name, Str_Glyphs(Str_Of(d.t), true))
    Cjk_Text(m.sub, Str_Glyphs(Str_Of(d.a), true))
    m.length.text = Str_Of(d.l)
end sub

sub onFocus()
    on = m.top.itemHasFocus and m.top.listHasFocus
    m.bg.visible = on
    m.ring.visible = on
    m.more.visible = on
    if m.global.hasField("accent") then m.ring.blendColor = m.global.accent
end sub
