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
    m.lyricId = ""
    m.lyricCache = []
end sub

sub MuN_LyricsStop()
    if m.lyricTask = invalid then return
    m.lyricTask.unobserveFieldScoped("result")
    m.lyricTask.control = "STOP"
    m.lyricTask = invalid
end sub

sub MuN_LyricsTab()
    open = m.tab = "lyrics" and m.tabs.visible
    if not open and m.lyricExpanded then MuN_LyricsExpand(false)
    m.lyric.visible = open
    m.canvasButton.g.visible = open
    if not open
        MuN_LyricsStop()
        m.lyricId = ""
        return
    end if
    id = ""
    if m.state.song <> invalid then id = Str_Of(m.state.song.id)
    if id = ""
        MuN_LyricsStop()
        m.lyricId = ""
        m.canvasTitle.text = ""
        m.lyric.result = { status: "idle" }
        return
    end if
    if id = m.lyricId then return
    MuN_LyricsStop()
    m.lyricId = id
    m.lyric.result = { status: "loading" }
    m.lyric.positionMs = m.top.player.at * 1000
    if m.row = "lyricRead" then MuN_LyricsExitRead()
    if m.lyricExpanded then Cjk_Text(m.canvasTitle, Str_Of(m.song.t))
    for i = 0 to m.lyricCache.Count() - 1
        entry = m.lyricCache[i]
        if entry.id = id
            m.lyricCache.Delete(i)
            m.lyricCache.Push(entry)
            m.lyric.result = entry.result
            return
        end if
    end for
    m.lyricTask = CreateObject("roSGNode", "MusicTask")
    m.lyricTask.params = { kind: "lyrics", id: id }
    m.lyricTask.observeFieldScoped("result", "onMuN_Lyrics")
    m.lyricTask.control = "RUN"
end sub

sub onMuN_Lyrics(event as object)
    if m.lyricTask = invalid or not event.getRoSGNode().isSameNode(m.lyricTask) then return
    result = event.getData()
    m.lyricTask.unobserveFieldScoped("result")
    m.lyricTask = invalid
    if not m.lyric.visible or m.top.player = invalid then return
    song = m.top.player.state.song
    if song = invalid or song.id <> m.lyricId then return
    if result.status = "ready"
        if m.lyricCache.Count() >= 4 then m.lyricCache.Shift()
        m.lyricCache.Push({ id: m.lyricId, result: result })
    else if result.status = "empty"
        result.file = MuL_FileStem(m.lyricId)
        if result.file <> "" then result.file += ".lrc / .txt"
    end if
    m.lyric.positionMs = m.top.player.at * 1000
    m.lyric.result = result
    if m.row = "lyricRead" and not m.lyric.canScroll then MuN_LyricsExitRead()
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
