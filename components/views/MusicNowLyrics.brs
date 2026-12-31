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
    m.lyricKept = {}
    m.lyricKept.SetModeCaseSensitive()
    m.lyricOrder = []
    m.lyricId = ""
    m.lyricStatus = "idle"
end sub

sub MuN_LyricsTab()
    open = m.tab = "lyrics" and m.tabs.visible
    if not open and m.lyricExpanded then MuN_LyricsExpand(false)
    m.lyric.visible = open
    if not open
        m.canvasButton.g.visible = false
        return
    end if
    song = m.state.song
    if song = invalid
        m.canvasTitle.text = ""
        MuN_LyricsShow("", { status: "idle" })
    else if song.id <> m.lyricId
        if m.lyricExpanded then Cjk_Text(m.canvasTitle, Str_Of(song.t))
        have = m.lyricKept[song.id]
        if have <> invalid then MuN_LyricsShow(song.id, have) else MuN_LyricsAsk()
    end if
    MuN_LyricsButton()
end sub

' Only while the tab is open. The length makes sure of the right recording: it's
' known from the list, or once the song has started.
sub MuN_LyricsAsk()
    song = m.state.song
    MuN_LyricsStop()
    MuN_LyricsShow(song.id, { status: "loading" })
    seconds = MuL_Seconds(Str_Of(song.l))
    if seconds = 0 and m.top.player.state.status <> "loading" then seconds = m.top.player.length
    if seconds = 0 and m.top.player.state.status = "loading"
        ' Asked again when the song starts.
        m.lyricId = ""
        return
    end if
    m.lyricTask = CreateObject("roSGNode", "MusicTask")
    m.lyricTask.params = { kind: "lyrics", id: song.id, title: Str_Of(song.t), artist: Str_Of(song.a), seconds: seconds }
    m.lyricTask.observeField("result", "onLyrics")
    m.lyricTask.control = "RUN"
end sub

sub MuN_LyricsStop()
    if m.lyricTask = invalid then return
    m.lyricTask.unobserveField("result")
    m.lyricTask.control = "STOP"
    m.lyricTask = invalid
end sub

sub onLyrics(event as object)
    if m.lyricTask = invalid or not event.getRoSGNode().isSameNode(m.lyricTask) then return
    m.global.setField("uiAct", "MusicNow.onLyrics")
    m.lyricTask = invalid
    r = event.getData()
    if r.id <> m.lyricId then return
    if r.status = invalid then r.status = "failed"
    if r.status <> "failed"
        ' The last few songs, while this page is open.
        m.lyricKept[r.id] = r
        m.lyricOrder.Push(r.id)
        if m.lyricOrder.Count() > 6 then m.lyricKept.Delete(m.lyricOrder.Shift())
    end if
    MuN_LyricsShow(r.id, r)
    MuN_Paint()
end sub

sub MuN_LyricsShow(id as string, r as object)
    m.lyricId = id
    m.lyricStatus = r.status
    m.lyric.result = r
    m.lyric.positionMs = m.top.player.at * 1000
    MuN_LyricsButton()
    if not m.canvasButton.g.visible and (m.row = "lyricAction" or m.row = "lyricRead") then m.row = "tabs"
    if m.row = "lyricRead" and not m.lyric.canScroll then m.row = "lyricAction"
end sub

' To enlarge them, or to try again.
sub MuN_LyricsButton()
    m.canvasButton.g.visible = m.lyric.visible and (m.lyricStatus = "ready" or m.lyricStatus = "failed" or m.lyricExpanded)
end sub

function MuN_LyricsRetry() as boolean
    if m.lyricStatus <> "failed" then return false
    MuN_LyricsAsk()
    MuN_Paint()
    return true
end function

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
    if m.lyricStatus = "failed" then text = L("Reintentar")
    if m.lyricExpanded and m.lyricStatus <> "failed" then text = L("Volver al reproductor")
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
