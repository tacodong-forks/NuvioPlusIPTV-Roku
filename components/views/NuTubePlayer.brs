' NuTube's own player. It's apart from the app's so that nothing watched here
' can reach Continue Watching, Trakt, Simkl or MDBList.
sub init()
    for each id in ["video", "caption", "captionBg", "captionText", "bar", "name", "who", "track", "fill", "marks", "clock", "hint", "list", "listTitle", "listRows", "message", "skipped", "skippedBg", "skippedText", "watch", "hide", "jump", "unskip", "text", "textTitle", "textBody"]
        m[id] = m.top.findNode(id)
    end for
    m.name.font.size = 38
    m.who.font.size = 26
    m.clock.font.size = 26
    m.hint.font.size = 24
    m.listTitle.font.size = 34
    m.captionText.font.size = 38
    m.fill.color = m.global.accent
    m.video.EnableCookies()
    m.video.SetCertificatesFile("common:/certs/ca-bundle.crt")
    ' NuTube draws the captions picked in its menu.
    if m.video.hasField("suppressCaptions") then m.video.suppressCaptions = true
    m.video.notificationInterval = 0.5
    m.video.observeField("position", "onPosition")
    m.video.observeField("state", "onState")
    m.watch.observeField("fire", "onWatch")
    m.hide.observeField("fire", "onHide")
    m.jump.observeField("fire", "onJump")
    m.unskip.observeField("fire", "onUnskip")
    m.listRows.observeField("rowItemSelected", "onListSelected")
    m.tasks = {}
    m.item = invalid
    m.queue = []
    m.past = []
end sub

function NuP_Do(c as object) as dynamic
    if c.act = "play"
        m.queue = c.queue
        m.past = []
        NuP_Start(c.item)
    else if c.act = "focus"
        NuP_Focus()
    else if c.act = "stop"
        NuP_Save()
        m.over = true
        NuP_StopTasks()
        m.watch.control = "stop"
        m.video.control = "stop"
        m.video.content = invalid
    else if c.act = "sheet"
        m.caption.visible = false
    else if c.act = "where"
        if m.item <> invalid then return m.item.id
    else if c.act = "retry"
        NuP_Start(m.item)
    else if c.act = "restart"
        NuP_SeekTo(0)
    else if c.act = "light"
        NuP_Shorter()
    else if c.act = "seek"
        NuP_SeekTo(c.at)
    else if c.act = "previous"
        if m.past.Count() > 0
            m.queue.Unshift(m.item)
            NuP_Start(m.past.Pop())
        end if
    else if c.act = "audio"
        m.video.audioTrack = c.id
    else if c.act = "quality"
        ' Opens the same video again, in its place.
        at = -1
        if m.moved and m.info <> invalid and not m.info.live then at = Int(m.place)
        if m.info <> invalid and not m.list.visible then NuP_Start(m.item, at)
    else if c.act = "about"
        NuP_OpenText(L("Descripción"), m.info.about)
    else if c.act = "comments"
        NuP_OpenText(L("Comentarios"), L("Cargando..."))
        NuP_Ask("comments", { kind: "comments", id: m.item.id })
    else if c.act = "captions"
        NuP_PickCaptions(c.index)
    else if c.act = "segments"
        NuP_LoadSegments()
    end if
    return invalid
end function

' ---- Starting ----

sub NuP_Start(item as object, at = -1 as integer)
    NuP_Save()
    NuP_StopTasks()
    m.over = true
    m.watch.control = "stop"
    m.video.control = "stop"
    m.video.content = invalid
    m.item = item
    m.info = invalid
    m.place = 0
    m.moved = false
    m.tried = false
    m.over = false
    m.saved = 0
    m.target = -1
    m.jump.control = "stop"
    m.segments = []
    m.pages = invalid
    m.pageAt = -1
    m.track_ = -1
    m.related = invalid
    m.caption.visible = false
    m.list.visible = false
    m.text.visible = false
    m.listRows.content = invalid
    m.skipped.visible = false
    m.marks.removeChildrenIndex(m.marks.getChildCount(), 0)
    m.fill.width = 0
    m.clock.text = ""
    NuP_Message(L("Cargando..."))
    NuP_Names()
    m.place = at
    if at < 0 then m.place = NuSt_ResumeAt(item.id)
    NuP_ShowBar(false)
    NuP_Focus()
    NuP_Ask("play", { kind: "play", id: item.id, light: NuP_Light(), top: ToInt(NuSt_Prefs().quality, 0) })
end sub

' The Roku can't show VP9, or only the H.264 versions worked before.
function NuP_Light() as boolean
    if Bool_Of(NuSt_Prefs().light, false) or m.global.nutubeLight then return true
    can = CreateObject("roDeviceInfo").CanDecodeVideo({ Codec: "vp9" })
    return type(can) = "roAssociativeArray" and can.result = false
end function

sub NuP_Ask(name as string, params as object)
    NuP_StopTask(name)
    task = CreateObject("roSGNode", "NuTubeTask")
    task.params = params
    task.observeField("result", "onTask")
    m.tasks[name] = task
    task.control = "RUN"
end sub

sub NuP_StopTask(name as string)
    task = m.tasks[name]
    if task = invalid then return
    task.unobserveField("result")
    task.control = "STOP"
    m.tasks.Delete(name)
end sub

sub NuP_StopTasks()
    for each name in m.tasks
        m.tasks[name].unobserveField("result")
        m.tasks[name].control = "STOP"
    end for
    m.tasks = {}
end sub

sub onTask(event as object)
    m.global.setField("uiAct", "NuTubePlayer.onTask")
    r = event.getData()
    name = r.kind
    if name = "h264" then name = "play"
    task = event.getRoSGNode()
    if m.tasks[name] = invalid or not task.isSameNode(m.tasks[name]) then return
    m.tasks.Delete(name)
    if r.kind = "play"
        if r.error <> ""
            NuP_Fail(r.error)
            return
        end if
        m.info = r
        if m.item.t = "" then m.item.t = r.title
        if Str_Of(m.item.c) = "" then m.item.c = r.channel
        if Str_Of(m.item.ci) = "" then m.item.ci = r.channelId
        m.item.live = r.live
        if r.length > 0 then m.item.l = Nu_Clock(r.length)
        NuP_Names()
        NuP_PickCaptions(Nu_PickTrack(r.captions, NuSt_Prefs().captions), false)
        NuP_LoadSegments()
        url = r.url
        if r.play <> invalid
            url = r.play
            m.tried = NuP_Light()
        end if
        NuP_Open(url, Int(m.place))
    else if r.kind = "h264"
        if r.error <> "" then NuP_Fail(r.error) else NuP_Open(r.url, Int(m.place))
    else if r.kind = "segments"
        m.segments = r.segments
        NuP_Marks()
    else if r.kind = "captions"
        m.pages = r.pages
        m.pageAt = -1
        if r.error <> "" then NuP_Note(L("No se pudieron cargar los subtítulos."))
    else if r.kind = "comments"
        text = r.error
        if text = "" then text = Str_Of(r.text)
        if text = "" then text = L("Este video no tiene comentarios.")
        if m.text.visible then Cjk_Text(m.textBody, Str_Glyphs(text, true))
    else if r.kind = "related"
        m.related = r.items
        if m.list.visible then NuP_FillList(r.items)
    end if
end sub

sub NuP_Open(url as string, at as integer)
    c = CreateObject("roSGNode", "ContentNode")
    c.url = url
    c.title = m.item.t
    c.streamFormat = "hls"
    c.live = m.info.live
    c.HttpCertificatesFile = "common:/certs/ca-bundle.crt"
    c.HttpHeaders = ["User-Agent: " + Nu_Agent()]
    if m.info.live then at = 0
    m.place = at
    if at > 0 then c.playStart = at
    m.clockStill = CreateObject("roTimespan")
    m.lastAt = -1
    m.steps = 0
    m.moved = false
    m.video.content = c
    m.video.control = "play"
    if m.tasks.play = invalid and not m.over then m.watch.control = "start"
end sub

' The second try: the same video with only its H.264 versions.
sub NuP_Shorter()
    if m.info = invalid then return
    if m.tried or m.over or m.info.url = "" then return
    m.tried = true
    NuP_Message(L("Probando otra versión del video..."))
    m.watch.control = "stop"
    m.jump.control = "stop"
    m.target = -1
    NuP_Ask("play", { kind: "h264", url: m.info.url, light: true, top: ToInt(NuSt_Prefs().quality, 0) })
    m.video.control = "stop"
end sub

sub NuP_Fail(reason as string)
    m.over = true
    m.top.event = { action: "over" }
    m.caption.visible = false
    NuP_CloseList()
    m.watch.control = "stop"
    m.video.control = "stop"
    NuP_Message(reason + Chr(10) + Chr(10) + L("Presiona OK para reintentar o Atrás para salir."))
    NuP_ShowBar(false)
end sub

sub NuP_Trouble()
    if m.info = invalid or m.over then return
    NuP_Save()
    if not m.tried
        Dbg_Log("nutube second try, state " + m.video.state + " error " + Str_Any(m.video.errorCode))
        NuP_Shorter()
        return
    end if
    detail = Str_Of(m.video.errorMsg)
    if m.video.state <> "error" then detail = ""
    if detail <> "" then detail = Chr(10) + detail
    NuP_Fail(L("Este Roku no pudo reproducir el video.") + detail)
end sub

' ---- While it plays ----

sub onState()
    m.global.setField("uiAct", "NuTubePlayer.onState")
    st = m.video.state
    if m.info = invalid or m.over or m.tasks.play <> invalid then return
    if st = "playing"
        NuP_Message("")
        if m.bar.visible or not m.moved then NuP_ShowBar(true)
    else if st = "buffering"
        NuP_Message(L("Cargando..."))
    else if st = "paused"
        NuP_ShowBar(false)
        NuP_Save()
    else if st = "error"
        NuP_Trouble()
    else if st = "finished"
        NuP_Ended()
    end if
end sub

' A frozen picture isn't an error for the Roku, so the position is watched too.
sub onWatch()
    if m.info = invalid or m.over or m.tasks.play <> invalid then return
    st = m.video.state
    at = m.video.position
    if st = "paused" or at <> m.lastAt
        if at <> m.lastAt and m.lastAt >= 0 and st = "playing"
            m.steps = m.steps + 1
            if m.steps = 8 and m.tried then m.global.nutubeLight = true
        end if
        m.lastAt = at
        m.clockStill.Mark()
        return
    end if
    ' While it says it's playing, standing still is a freeze. Loading may just be slow.
    limit = 25
    if st = "playing" then limit = 10
    if m.clockStill.TotalSeconds() >= limit then NuP_Trouble()
end sub

sub onPosition()
    if m.info = invalid or m.over or m.tasks.play <> invalid then return
    ' A new list starts from 0 until it has jumped to its place.
    at = m.video.position
    if at <= 0 and m.place > 0 then return
    m.place = at
    m.moved = true
    if not m.info.live
        s = Nu_SkipAt(m.segments, at)
        if s <> invalid and m.target < 0
            NuP_SkipPart(s)
            return
        end if
        if Abs(at - m.saved) > 60 then NuP_Save()
    end if
    NuP_Caption(at)
    if m.bar.visible and m.target < 0 then NuP_PaintBar(at)
end sub

sub NuP_SkipPart(s as object)
    landing = s.b
    if landing > NuP_Length() - 1 and NuP_Length() > 2 then landing = NuP_Length() - 1
    m.clockStill.Mark()
    NuP_Note(L("Se omitió: {c}").Replace("{c}", NuP_KindName(s.kind)))
    m.video.seek = landing
end sub

function NuP_KindName(kind as string) as string
    names = { sponsor: L("Patrocinios"), selfpromo: L("Autopromoción"), interaction: L("Recordatorios de suscribirse"), intro: L("Introducciones"), outro: L("Pantallas finales"), preview: L("Avances y resúmenes"), music_offtopic: L("Partes sin música en videos musicales"), filler: L("Relleno y bromas") }
    return Str_Of(names[kind])
end function

function NuP_Length() as integer
    if m.info = invalid then return 0
    total = Int(m.video.duration)
    if total <= 0 then total = m.info.length
    return total
end function

sub NuP_Ended()
    m.over = true
    m.top.event = { action: "over" }
    m.watch.control = "stop"
    m.caption.visible = false
    m.place = 0
    NuSt_Watched(m.item, 0, NuP_Length())
    if m.queue.Count() > 0
        NuP_Next(0)
        return
    end if
    NuP_ShowBar(false)
    NuP_OpenList()
end sub

sub NuP_Save()
    if m.item = invalid or m.info = invalid or m.over or not m.moved then return
    m.saved = m.place
    at = Int(m.place)
    if m.info.live then at = 0
    NuSt_Watched(m.item, at, NuP_Length())
end sub

' ---- SponsorBlock and captions ----

sub NuP_LoadSegments()
    NuP_StopTask("segments")
    p = NuSt_Prefs()
    m.segments = []
    NuP_Marks()
    if m.info = invalid or m.info.live or not Bool_Of(p.sponsor, false) or p.kinds.Count() = 0 then return
    NuP_Ask("segments", { kind: "segments", id: m.item.id, kinds: p.kinds })
end sub

' Shows on the bar where the parts to skip are.
sub NuP_Marks()
    m.marks.removeChildrenIndex(m.marks.getChildCount(), 0)
    total = NuP_Length()
    if total <= 0 then return
    for each s in m.segments
        if s.a < total and m.marks.getChildCount() < 40
            r = m.marks.createChild("Rectangle")
            r.translation = [1728 * s.a / total, 0]
            w = 1728 * (s.b - s.a) / total
            if w < 4 then w = 4
            r.width = w
            r.height = 8
            r.color = "0x4CD964FF"
        end if
    end for
end sub

sub NuP_PickCaptions(index as integer, keep = true as boolean)
    NuP_StopTask("captions")
    m.track_ = index
    m.pages = invalid
    m.pageAt = -1
    m.caption.visible = false
    lang = ""
    if index >= 0 and m.info <> invalid and index < m.info.captions.Count()
        lang = m.info.captions[index].lang
        NuP_Ask("captions", { kind: "captions", url: m.info.captions[index].url })
    end if
    if keep then NuSt_SetPref("captions", lang)
end sub

sub NuP_Caption(at as dynamic)
    if m.over or m.list.visible or m.text.visible or not m.top.isInFocusChain()
        m.caption.visible = false
        return
    end if
    if m.pages = invalid then return
    ms = Int(at * 1000)
    page = Int(ms / 60000)
    if page <> m.pageAt
        m.pageAt = page
        m.lines = Nu_CaptionPage(m.pages, page)
    end if
    text = Nu_CaptionAt(m.lines, ms)
    if text = ""
        m.caption.visible = false
        return
    end if
    if m.captionText.text <> text or not m.caption.visible
        Cjk_Text(m.captionText, text)
        h = m.captionText.boundingRect().height
        m.captionBg.width = 1540
        m.captionBg.height = h + 20
        m.captionText.translation = [20, 10]
        m.captionH = h
        m.caption.visible = true
    end if
    y = 1000
    if m.bar.visible then y = 800
    m.caption.translation = [190, y - m.captionH - 20]
end sub

' ---- The bar ----

sub NuP_Names()
    Cjk_Text(m.name, Str_Glyphs(Str_Of(m.item.t), true))
    who = Str_Of(m.item.c)
    if m.item.live = true then who = Nu_Join([L("EN VIVO"), who])
    Cjk_Text(m.who, Str_Glyphs(who, true))
    text = L("Abajo: relacionados")
    if m.queue.Count() > 0 then text = L("Abajo: a continuación")
    m.hint.text = L("Arriba: opciones") + "     " + text
end sub

sub NuP_ShowBar(hideSoon as boolean)
    m.bar.visible = true
    NuP_PaintBar(m.place)
    m.hide.control = "stop"
    if hideSoon then m.hide.control = "start"
end sub

sub onHide()
    if m.video.state = "paused" or m.over or m.target >= 0 then return
    m.bar.visible = false
end sub

sub NuP_PaintBar(at as dynamic)
    live = m.info <> invalid and m.info.live
    total = NuP_Length()
    m.track.visible = not live
    m.fill.visible = not live
    if live or total <= 0
        m.clock.text = ""
        return
    end if
    if at > total then at = total
    m.fill.width = 1728 * at / total
    m.clock.text = Nu_Clock(at) + " / " + Nu_Clock(total)
end sub

sub NuP_Message(text as string)
    Cjk_Text(m.message, Str_Glyphs(text, true))
end sub

sub NuP_Note(text as string)
    Cjk_Text(m.skippedText, Str_Glyphs(text, true))
    m.skippedBg.width = m.skippedText.boundingRect().width + 64
    m.skipped.visible = true
    m.unskip.control = "stop"
    m.unskip.control = "start"
end sub

sub onUnskip()
    m.skipped.visible = false
end sub

' ---- Moving around ----

' Several presses in a row make one jump.
sub NuP_Move(seconds as integer)
    if m.info = invalid or m.info.live or m.over or m.tasks.play <> invalid then return
    total = NuP_Length()
    if total <= 0 then return
    at = m.target
    if at < 0 then at = Int(m.place)
    at = at + seconds
    if at > total - 2 then at = total - 2
    if at < 0 then at = 0
    m.target = at
    m.bar.visible = true
    NuP_PaintBar(at)
    m.jump.control = "stop"
    m.jump.control = "start"
end sub

sub onJump()
    if m.target < 0 then return
    at = m.target
    m.target = -1
    NuP_SeekTo(at)
end sub

sub NuP_SeekTo(at as integer)
    if m.info = invalid or m.over or m.tasks.play <> invalid then return
    m.place = at
    m.clockStill.Mark()
    m.video.seek = at
    if m.video.state = "paused" then m.video.control = "resume"
    NuP_ShowBar(true)
end sub

' ---- What comes next ----

sub NuP_OpenList()
    m.list.visible = true
    m.caption.visible = false
    m.bar.visible = false
    if m.over then NuP_Message("")
    if m.queue.Count() > 0
        m.listTitle.text = L("A continuación")
        NuP_FillList(m.queue)
    else
        m.listTitle.text = L("Relacionados")
        if m.related <> invalid
            NuP_FillList(m.related)
        else
            m.listTitle.text = L("Cargando...")
            m.listRows.content = invalid
            m.top.setFocus(true)
            NuP_Ask("related", { kind: "related", id: m.item.id })
        end if
    end if
end sub

sub NuP_FillList(items as object)
    m.listTitle.text = L("Relacionados")
    if m.queue.Count() > 0 then m.listTitle.text = L("A continuación")
    if items.Count() = 0
        m.listRows.content = invalid
        NuP_Focus()
        m.listTitle.text = L("No se encontró nada.")
        return
    end if
    root = CreateObject("roSGNode", "ContentNode")
    row = root.createChild("ContentNode")
    for i = 0 to items.Count() - 1
        if i >= 30 then exit for
        c = row.createChild("ContentNode")
        c.addFields({ nu: items[i] })
    end for
    m.listRows.content = root
    if m.top.isInFocusChain() then NuP_Focus()
end sub

sub onListSelected()
    at = m.listRows.rowItemSelected
    if type(at) <> "roArray" or at.Count() < 2 then return
    if m.queue.Count() > 0
        NuP_Next(at[1])
    else if m.related <> invalid and at[1] < m.related.Count()
        NuP_Remember()
        NuP_Start(m.related[at[1]])
    end if
end sub

sub NuP_Next(index as integer)
    item = m.queue[index]
    rest = []
    for i = index + 1 to m.queue.Count() - 1
        rest.Push(m.queue[i])
    end for
    m.queue = rest
    NuP_Remember()
    NuP_Start(item)
end sub

sub NuP_CloseList()
    m.list.visible = false
    NuP_Focus()
end sub

' For "Previous video".
sub NuP_Remember()
    m.past.Push(m.item)
    if m.past.Count() > 20 then m.past.Shift()
end sub

' The description or the comments, down the right side while the video goes on.
sub NuP_OpenText(title as string, body as string)
    if m.info = invalid then return
    if body = "" then body = L("Este video no tiene descripción.")
    m.textTitle.text = title
    Cjk_Text(m.textBody, Str_Glyphs(body, true))
    m.text.visible = true
    m.bar.visible = false
    NuP_Focus()
end sub

sub NuP_Focus()
    if m.text.visible
        m.textBody.setFocus(true)
        return
    end if
    m.textBody.setFocus(false)
    if m.list.visible and m.listRows.content <> invalid
        m.listRows.setFocus(true)
    else
        m.listRows.setFocus(false)
        m.top.setFocus(true)
    end if
    NuP_Caption(m.place)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NuTubePlayer.onKeyEvent")
    if not press then return true
    if m.global.hasField("activity") then m.global.activity = true
    if m.text.visible
        if key = "back" or key = "left"
            m.text.visible = false
            NuP_StopTask("comments")
            NuP_Focus()
        end if
        return true
    end if
    if m.list.visible
        if (key = "back" or key = "up") and not (m.over and key = "back")
            if not m.over then NuP_CloseList()
        else if key = "back"
            m.top.event = { action: "close" }
        end if
        return true
    end if
    if key = "back"
        m.top.event = { action: "close" }
    else if key = "OK" and m.over
        NuP_Start(m.item)
    else if key = "OK" and m.target >= 0
        m.jump.control = "stop"
        onJump()
    else if key = "OK" or key = "play"
        if m.video.state = "paused"
            m.video.control = "resume"
        else if m.video.state = "playing"
            m.video.control = "pause"
        end if
    else if key = "left"
        NuP_Move(-10)
    else if key = "right"
        NuP_Move(30)
    else if key = "rewind"
        NuP_Move(-60)
    else if key = "fastforward"
        NuP_Move(60)
    else if key = "replay"
        NuP_Move(-10)
    else if key = "down"
        if m.info <> invalid then NuP_OpenList()
    else if (key = "up" or key = "options") and m.info <> invalid
        ' Roku keeps * for its own menu while a video fills the screen.
        tracks = []
        for each t in m.info.captions
            tracks.Push({ lang: t.lang, name: t.name })
        end for
        sounds = []
        if type(m.video.availableAudioTracks) = "roArray"
            ' YouTube lists each sound once per quality.
            seen = {}
            for each a in m.video.availableAudioTracks
                same = Str_Of(a.Name) + "|" + Str_Of(a.Language)
                if not seen.DoesExist(same)
                    seen[same] = true
                    sounds.Push({ id: Str_Of(a.Track), name: Str_Of(a.Name), lang: Str_Of(a.Language) })
                end if
            end for
        end if
        m.top.event = { action: "menu", item: m.item, tracks: tracks, track: m.track_, live: m.info.live, tried: m.tried, sounds: sounds, sound: Str_Of(m.video.audioTrack), chapters: Nu_Chapters(m.info.about), at: Int(m.place), past: m.past.Count() > 0, over: m.over }
    end if
    return true
end function
