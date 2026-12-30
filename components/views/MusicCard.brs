' One thing in Music: a card (272 x 356), a line of a list (1704 x 96) or the
' first answer of a search (1704 x 176).
sub init()
    for each id in ["lineBg", "lineRing", "number", "playing", "badge", "frame", "note", "mask", "art", "ring", "round", "name", "sub", "length", "more"]
        m[id] = m.top.findNode(id)
    end for
    m.look = ""
    if m.global.hasField("musicSong") then m.global.observeFieldScoped("musicSong", "onSong")
end sub

sub MuC_Shape(look as string, artist as boolean)
    key = look + artist.ToStr()
    if m.look = key then return
    m.look = key
    line = look = "line" or look = "top"
    size = 272
    x = 0
    y = 0
    if look = "line"
        size = 72
        x = 88
        y = 12
    else if look = "top"
        size = 144
        x = 16
        y = 16
    end if
    m.size = size
    m.lineBg.visible = line
    m.number.visible = look = "line"
    m.length.visible = look = "line"
    for each p in [m.frame, m.art]
        p.width = size
        p.height = size
    end for
    m.frame.translation = [x, y]
    m.mask.translation = [x, y]
    m.art.loadWidth = size
    m.art.loadHeight = size
    m.note.translation = [x + Int((size - 72) / 2), y + Int((size - 72) / 2)]
    m.note.visible = look = "card"
    if artist then m.mask.maskUri = "pkg:/images/c/d220.png" else m.mask.maskUri = "pkg:/images/mask_square.png"
    Mask_Apply(m.mask, size, size)
    m.frame.visible = not artist
    if line
        h = 96
        if look = "top" then h = 176
        for each p in [m.lineBg, m.lineRing]
            p.width = 1704
            p.height = h
        end for
        m.number.translation = [8, 0]
        m.number.height = h
        m.number.font.size = 24
        m.playing.translation = [27, 31]
        m.length.translation = [1494, 0]
        m.more.translation = [1654, Int(h / 2) - 14]
        m.length.height = h
        m.length.font.size = 24
        m.name.width = 1320
        m.sub.width = 1320
        m.name.horizAlign = "left"
        if look = "top"
            m.name.font.size = 40
            m.sub.font.size = 26
            m.name.translation = [190, 40]
            m.sub.translation = [190, 98]
        else
            m.name.font.size = 28
            m.sub.font.size = 22
            m.name.translation = [186, 14]
            m.sub.translation = [186, 53]
        end if
    else
        m.name.font.size = 25
        m.sub.font.size = 21
        m.name.width = 264
        m.sub.width = 264
        m.name.translation = [4, 284]
        m.sub.translation = [4, 320]
        m.name.horizAlign = "left"
        if artist then m.name.horizAlign = "center"
        m.ring.width = 272
        m.ring.height = 272
        m.round.width = 284
        m.round.height = 284
        m.round.translation = [-6, -6]
    end if
    if look = "mood"
        m.frame.width = 388
        m.frame.height = 144
        m.ring.width = 388
        m.ring.height = 144
        m.name.font.size = 31
        m.sub.font.size = 19
        m.name.width = 348
        m.sub.width = 348
        m.name.translation = [20, 34]
        m.sub.translation = [20, 86]
    end if
    m.sub.horizAlign = m.name.horizAlign
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid or not item.hasField("mu") then return
    d = item.mu
    m.artist = d.kind = "artist"
    m.id = d.id
    m.kind = d.kind
    MuC_Shape(item.look, m.artist)
    pic = Str_Of(d.p)
    size = m.size
    if size < 120 then size = 120
    if pic <> "" then pic = Mu_Sized(pic, size)
    m.art.uri = pic
    m.frame.blendColor = "0x242424FF"
    if Str_Of(d.tint) <> "" then m.frame.blendColor = d.tint
    m.badge.visible = d.id = "VLLM" and d.own = true
    m.badge.translation = m.note.translation
    m.note.visible = item.look = "card" and not m.badge.visible
    Cjk_Text(m.name, Str_Glyphs(Str_Of(d.t), true))
    parts = [Str_Of(d.a).Replace(" • ", "  ·  ")]
    if item.look = "line" and d.kind = "song" and Str_Of(d.al) <> "" then parts.Push(d.al)
    if item.look = "mood" then parts = [UCase(L("Explorar"))]
    Cjk_Text(m.sub, Str_Glyphs(Nu_Join(parts), true))
    m.length.text = Str_Of(d.l)
    m.number.text = ""
    if item.look = "line" and item.n > 0 then m.number.text = item.n.ToStr()
    onSong()
end sub

' The song that's on has a mark, and its name in the app's colour.
sub onSong()
    if m.id = invalid then return
    on = m.global.hasField("musicSong") and m.global.musicSong = m.id
    accent = "0xF5F5F5FF"
    if m.global.hasField("accent") then accent = m.global.accent
    m.playing.visible = on and Left(m.look, 4) = "line"
    m.playing.blendColor = accent
    m.number.visible = Left(m.look, 4) = "line" and not on
    if on then m.name.color = accent else m.name.color = "0xF2F2F7FF"
    onFocus()
end sub

sub onFocus()
    if m.look = "" then return
    on = m.top.itemHasFocus and m.top.rowHasFocus
    if m.top.rowListHasFocus = false then on = false
    accent = "0xF5F5F5FF"
    if m.global.hasField("accent") then accent = m.global.accent
    card = Left(m.look, 4) = "card" or Left(m.look, 4) = "mood"
    m.ring.visible = on and card and not m.artist
    m.round.visible = on and card and m.artist
    m.lineRing.visible = on and not card
    m.more.visible = on and not card and m.kind = "song"
    m.ring.blendColor = accent
    m.round.blendColor = accent
    m.lineRing.blendColor = accent
    if on then m.lineBg.blendColor = "0x3A3A3AFF" else m.lineBg.blendColor = "0x161616FF"
end sub
