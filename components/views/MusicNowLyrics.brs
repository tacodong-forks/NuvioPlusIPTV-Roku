sub MuN_LyricsInit()
    m.lyric = m.top.findNode("lyric")
    m.canvas = m.top.findNode("lyricCanvas")
    m.canvasTitle = m.top.findNode("lyricCanvasTitle")
    Iptv_SetFont(m.canvasTitle, 36, true)
    m.canvasButton = Mui_Button(m.top.findNode("lyricAction"), "", "", 48)
    m.canvasButton.s = 0
    m.canvasButton.icon.visible = false
    Iptv_SetFont(m.canvasButton.label, 20, true)
    m.lyricExpanded = false
end sub

sub MuN_LyricsTab()
    open = m.tab = "lyrics" and m.tabs.visible
    if not open and m.lyricExpanded then MuN_LyricsExpand(false)
    m.lyric.visible = open
    m.canvasButton.g.visible = open
    if not open then return
    song = m.state.song
    if song = invalid
        m.canvasTitle.text = ""
        m.lyric.result = { status: "idle" }
    else
        if m.lyricExpanded then Cjk_Text(m.canvasTitle, Str_Of(song.t))
        m.lyric.result = { status: "unavailable" }
    end if
end sub

sub MuN_LyricsExpand(expanded as boolean)
    m.lyricExpanded = expanded
    m.canvas.visible = expanded
    m.lyric.expanded = expanded
    if expanded
        m.lyric.translation = [330, 214]
        if m.state.song <> invalid then Cjk_Text(m.canvasTitle, Str_Of(m.state.song.t))
    else
        m.lyric.translation = [920, 736]
    end if
    m.row = "lyricAction"
    MuN_Paint()
end sub

sub MuN_LyricsPaint(here as boolean)
    if not m.lyric.visible then return
    text = L("Ampliar letras")
    if m.lyricExpanded then text = L("Volver al reproductor")
    if m.canvasButton.label.text <> text
        Cjk_Text(m.canvasButton.label, text)
        m.canvasButton.tw = Int(m.canvasButton.label.boundingRect().width)
    end if
    w = Mui_PaintButton(m.canvasButton, false, here and m.row = "lyricAction", true)
    x = 1800 - w
    y = 652
    if m.lyricExpanded then y = 60
    m.canvasButton.g.translation = [x, y]
    m.lyric.reading = here and m.row = "lyricRead"
end sub

sub MuN_LyricsExitRead()
    m.row = "lyricAction"
    MuN_Paint()
end sub
