' NuTube's own player. It's apart from the app's so that nothing watched here
' can reach Continue Watching, Trakt, Simkl or MDBList.
sub init()
    for each id in ["video", "caption", "captionBg", "captionText", "bar", "message", "skipped", "skippedBg", "skippedText", "watch", "hide", "jump", "unskip", "untag", "held", "chat", "chatBack", "chatRows", "panel", "shortUi", "shortTitle", "shortChannel", "shortActions"]
        m[id] = m.top.findNode(id)
    end for
    m.captionText.font.size = 38
    NuB_Init()
    NuP_VideoNode(false)
    m.watch.observeField("fire", "onWatch")
    m.hide.observeField("fire", "onHide")
    m.jump.observeField("fire", "onJump")
    m.unskip.observeField("fire", "onUnskip")
    m.untag.observeField("fire", "onUntag")
    m.held.observeField("fire", "onHeld")
    m.panel.observeField("event", "onPanel")
    m.tasks = {}
    m.item = invalid
    m.info = invalid
    m.details = invalid
    m.queue = []
    m.past = []
    m.chapters = []
    m.segments = []
    m.level = ""
    m.looping = false
    m.chatOn = false
    m.chatLines = []
    m.keyDown = ""
    m.jumped = 0
    m.high = 0
    m.pid = Str_Of(St_ActiveProfile().id)
end sub

function NuP_Do(c as object) as dynamic
    if c.act = "play"
        m.queue = c.queue
        m.past = []
        m.shorts = c.shorts
        m.shortIndex = 0
        if m.shorts <> invalid then m.shortIndex = Nu_IndexOf(m.shorts, c.item.id)
        NuP_Start(c.item)
    else if c.act = "focus"
        NuP_Focus()
    else if c.act = "stop"
        NuP_Release()
        NuP_Save()
        m.over = true
        NuP_StopTasks()
        m.watch.control = "stop"
        m.video.control = "stop"
        m.video.content = invalid
        if m.relay <> invalid then m.relay.quit = true
        m.relay = invalid
    else if c.act = "where"
        if m.item <> invalid then return m.item.id
    else if c.act = "did"
        NuK_Did(c.r, c.asked)
    else if c.act = "refresh"
        NuK_Refresh()
    end if
    return invalid
end function

' ---- Starting ----

sub NuP_Start(item as object, at = -1 as integer)
    Sound_Take()
    NuP_Save()
    NuP_StopTasks()
    ' A key still held belongs to the video before.
    NuP_Release()
    m.panel.callFunc("NuL_Do", { act: "release" })
    m.over = true
    m.watch.control = "stop"
    m.video.control = "stop"
    m.video.content = invalid
    if m.item <> invalid and (m.item.short = true or item.short = true) then NuP_VideoNode(true)
    if m.relay <> invalid then m.relay.quit = true
    m.relay = invalid
    m.video.translation = [0, 0]
    m.video.width = 1920
    m.video.height = 1080
    if item.short = true
        m.video.translation = [690, 60]
        m.video.width = 540
        m.video.height = 960
    end if
    m.shortSpot = 0
    if m.item <> invalid and m.item.id <> item.id then m.looping = false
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
    m.skipOffer = invalid
    m.skipBypass = -1
    m.pages = invalid
    m.pageAt = -1
    m.track_ = -1
    m.details = invalid
    m.asked = false
    m.mine = invalid
    acc = NuA_Get(m.pid)
    m.key = ""
    if acc <> invalid then m.key = Str_Of(acc.key)
    m.inSuggestions = false
    m.suggestAt = 0
    m.settingsAt = 0
    m.sheetFrom = ""
    m.chapters = []
    m.board = invalid
    m.high = 0
    m.pending = -1
    m.onLine = false
    m.spot = "play"
    m.detailsAt = ""
    m.waiting = false
    m.level = ""
    m.panel.visible = false
    m.caption.visible = false
    m.skipped.visible = false
    m.coming.visible = false
    onUntag()
    NuC_Stop()
    NuP_Message(L("Cargando..."))
    NuB_Names()
    m.place = at
    if at < 0 then m.place = NuSt_ResumeAt(item.id)
    if item.short = true then m.place = 0
    NuP_ShowBar()
    NuP_Focus()
    NuP_Ask("play", NuP_How({ kind: "play", id: item.id, light: NuP_Light() }))
end sub

function NuP_How(params as object) as object
    params.top = ToInt(NuSt_Prefs().quality, 0)
    if NuP_Relayed()
        ' One that found no free port may find one now.
        if m.relay <> invalid and m.relay.port < 0 then m.relay = invalid
        if m.relay = invalid
            m.relay = CreateObject("roSGNode", "NuTubeRelay")
            m.relay.control = "RUN"
        end if
        params.relay = m.relay
    end if
    return params
end function

' YouTube refused the player here before. Tried without the relay again after a week.
function NuP_Relayed() as boolean
    since = CreateObject("roDateTime").AsSeconds() - ToInt(St_Get("nutubeRelay", 0), 0)
    return since >= 0 and since < 604800
end function

' The Roku only says why in its details for developers.
function NuP_Refused() as boolean
    why = Str_Of(m.video.errorStr) + " " + FormatJson(m.video.errorInfo)
    return m.video.state = "error" and Instr(1, why, "403") > 0
end function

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
    if name = "do" and r.act = "commentlike" then name = "commentlike"
    task = event.getRoSGNode()
    if m.tasks[name] = invalid or not task.isSameNode(m.tasks[name]) then return
    ' The chat goes on sending its messages.
    if name <> "chat" or r.over = true or r.error <> "" then m.tasks.Delete(name)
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
        m.chapters = Nu_Chapters(r.about)
        m.board = Nu_Board(r.board, r.length)
        NuB_Names()
        prefs = NuSt_Prefs()
        lang = Str_Of(prefs.captions)
        if lang = "" and Bool_Of(prefs.autoSubs, false) then lang = Lang_UiCode()
        NuP_PickCaptions(Nu_PickTrack(r.captions, lang), false)
        m.askSkip = Bool_Of(prefs.sponsorAsk, false)
        NuP_LoadSegments()
        url = r.url
        if r.play <> invalid
            url = r.play
            m.tried = NuP_Light()
        end if
        NuP_Open(url, Int(m.place))
        if m.item.short = true
            NuP_ShortPaint()
            if m.key <> "" then NuP_Ask("do", { kind: "do", act: "mine", id: m.item.id, pid: m.pid, key: m.key })
        end if
    else if r.kind = "h264"
        if r.error <> "" then NuP_Fail(r.error) else NuP_Open(r.url, Int(m.place))
    else if r.kind = "segments"
        if type(r.segments) = "roArray" then m.segments = r.segments
        if m.bar.visible then NuB_Line()
    else if r.kind = "captions"
        m.pages = r.pages
        m.pageAt = -1
        if r.error <> "" then NuP_Note(L("No se pudieron cargar los subtítulos."))
    else if r.kind = "comments" or r.kind = "replies"
        NuK_Thread(r)
    else if r.kind = "chat"
        if r.error <> "" then NuP_Note(r.error)
        if type(r.lines) = "roArray" then NuC_Add(r.lines)
    else if r.kind = "do"
        if r.act = "commentlike"
            if m.panel.visible
                if r.error <> "" then NuP_Note(r.error)
                if r.error = "" and m.level = "comments" then NuK_Comments(m.newest)
                if r.error = "" and m.level = "replies" then NuK_Replies(m.replies.parent)
            end if
            return
        end if
        ' Whether the account likes the video.
        if r.act <> "mine" or r.error <> ""
            m.mine = invalid
        else
            m.mine = r.mine
            if m.mine = "" then m.mine = "INDIFFERENT"
        end if
        NuK_Refresh()
        if m.item.short = true then NuP_ShortPaint()
    else if r.kind = "details"
        if r.error <> "" then return
        m.details = r
        if r.chapters.Count() > 0 then m.chapters = r.chapters
        if Str_Of(m.item.ci) = "" then m.item.ci = r.ci
        NuB_Names()
        if m.bar.visible or m.item.short = true then NuP_ShowBar()
        NuK_Refresh()
    end if
end sub

sub NuP_Open(url as string, at as integer)
    m.url = url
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
    ' The Roku only takes a speed for a video that hasn't started.
    if m.video.hasField("playbackSpeed")
        speed = 1.0
        if not m.info.live then speed = NuSt_Speed() / 100
        m.video.playbackSpeed = speed
    end if
    m.video.content = c
    m.video.control = "play"
    if m.tasks.play = invalid and not m.over then m.watch.control = "start"
end sub

' The second try: the same video with only its H.264 versions.
sub NuP_Shorter()
    if m.info = invalid then return
    if m.tried or m.over or m.info.url = "" then return
    m.tried = true
    NuP_Again(true)
end sub

' The same video from another list, from where it was.
sub NuP_Again(light as boolean)
    NuP_Message(L("Probando otra versión del video..."))
    m.watch.control = "stop"
    m.jump.control = "stop"
    m.target = -1
    NuP_Ask("play", NuP_How({ kind: "h264", url: m.info.url, light: light }))
    m.video.control = "stop"
end sub

sub NuP_Fail(reason as string)
    NuP_Release()
    m.over = true
    m.caption.visible = false
    NuK_Close()
    NuC_Stop()
    m.watch.control = "stop"
    m.video.control = "stop"
    NuP_Message(reason + Chr(10) + Chr(10) + L("Presiona OK para reintentar o Atrás para salir."))
    m.bar.visible = false
end sub

sub NuP_Trouble()
    if m.info = invalid or m.over then return
    NuP_Save()
    if not NuP_Relayed() and NuP_Refused()
        Dbg_Log("nutube refused the player, now through the app")
        St_Set("nutubeRelay", CreateObject("roDateTime").AsSeconds())
        NuP_Again(m.tried or NuP_Light())
        return
    end if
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
        if m.bar.visible or m.item.short = true then NuP_ShowBar()
        ' After the video has started, so that it doesn't wait for this.
        if not m.asked
            m.asked = true
            NuP_Ask("details", { kind: "details", id: m.item.id })
        end if
    else if st = "buffering"
        NuP_Message(L("Cargando..."))
    else if st = "paused"
        NuP_ShowBar()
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
        if s = invalid
            m.skipOffer = invalid
            m.skipBypass = -1
        else if m.target < 0
            if m.askSkip
                if m.skipOffer = invalid and m.skipBypass <> s.a
                    m.skipOffer = s
                    m.skipBypass = s.a
                    NuP_Note(L("Pulsa OK para saltar este segmento"))
                end if
            else
                NuP_SkipPart(s)
                return
            end if
        end if
        if Abs(at - m.saved) > 60 then NuP_Save()
    end if
    NuP_Caption(at)
    if m.bar.visible
        NuB_Line()
        NuB_Chips()
    end if
    NuB_Coming()
end sub

sub NuP_SkipPart(s as object)
    landing = s.b
    if landing > NuP_Length() - 1 and NuP_Length() > 2 then landing = NuP_Length() - 1
    m.clockStill.Mark()
    if Bool_Of(NuSt_Prefs().sponsorNotice, true) then NuP_Note(L("Se omitió: {c}").Replace("{c}", NuP_KindName(s.kind)))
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
    if m.item.short = true
        NuP_Open(m.url, 0)
        return
    end if
    if m.looping
        m.moved = false
        NuP_Open(m.url, 0)
        return
    end if
    m.over = true
    m.watch.control = "stop"
    m.caption.visible = false
    m.coming.visible = false
    m.place = 0
    NuSt_Watched(m.item, 0, NuP_Length())
    it = NuP_NextItem(true)
    if it <> invalid then NuP_Go(it) else m.top.event = { action: "close" }
end sub

' The rest of a playlist, or the first related video not seen just before. By itself
' (alone) only when that's wanted.
function NuP_NextItem(alone = false as boolean) as dynamic
    if alone and not Bool_Of(NuSt_Prefs().autoplay, true) then return invalid
    if m.queue.Count() > 0 then return m.queue[0]
    if m.details = invalid then return invalid
    for each it in m.details.related
        if not it.live and Nu_IndexOf(m.past, it.id) < 0 and it.id <> m.item.id then return it
    end for
    return invalid
end function

sub NuP_Go(item as object)
    at = Nu_IndexOf(m.queue, item.id)
    if at >= 0
        for i = 0 to at
            m.queue.Shift()
        end for
    end if
    ' For "Previous video".
    m.past.Push(m.item)
    if m.past.Count() > 20 then m.past.Shift()
    NuP_Start(item)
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
    if m.info = invalid or m.info.live or not Bool_Of(p.sponsor, false) or p.kinds.Count() = 0 then return
    NuP_Ask("segments", { kind: "segments", id: m.item.id, kinds: p.kinds })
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
    if keep
        NuSt_SetPref("captions", lang)
        if index < 0 then NuSt_SetPref("autoSubs", false)
    end if
end sub

sub NuP_Caption(at as dynamic)
    if m.over or m.panel.visible or not m.top.isInFocusChain()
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
    if m.bar.visible then y = m.line.translation[1] - 58
    if m.look.visible then y = 480
    m.caption.translation = [190, y - m.captionH - 20]
end sub

' ---- The bar ----

sub NuP_ShowBar()
    if m.item.short = true
        m.bar.visible = false
        NuP_ShortPaint()
        return
    end if
    m.shortUi.visible = false
    if not m.bar.visible
        m.spot = "play"
        m.onLine = false
        m.pending = -1
    end if
    fresh = not m.bar.visible
    m.bar.visible = true
    old = m.line.translation[1]
    NuB_Suggestions()
    if fresh or old <> m.line.translation[1] then NuC_Paint()
    onUntag()
    NuB_Line()
    NuB_Chips()
    NuB_Buttons()
    NuP_Caption(m.place)
    m.hide.control = "stop"
    m.hide.control = "start"
end sub

sub NuP_HideBar()
    m.bar.visible = false
    m.inSuggestions = false
    m.onLine = false
    m.pending = -1
    m.look.visible = false
    m.hide.control = "stop"
    NuC_Paint()
end sub

' Never while it is paused or a spot is being looked for.
sub onHide()
    m.global.setField("uiAct", "NuTubePlayer.onHide")
    if m.video.state = "paused" or m.pending >= 0 or m.inSuggestions or m.panel.visible or m.info = invalid or m.tasks.play <> invalid then return
    NuP_HideBar()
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

' Several presses in a row make one jump, and their sum is shown.
sub NuP_Jump(seconds as integer)
    if m.info = invalid or m.over or m.tasks.play <> invalid then return
    if m.info.live
        if NuP_LiveWindow() and seconds < 0
            at = Nu_LiveRewind(m.video.pauseBufferStart, m.video.pauseBufferEnd, m.video.pauseBufferPosition, seconds)
            if at >= 0 then NuP_SeekTo(at)
        end if
        return
    end if
    total = NuP_Length()
    if total <= 0 then return
    if m.target < 0
        m.target = Int(m.place)
        ' Turning round starts the count again.
        if not m.tag.visible then m.jumped = 0
    end if
    if (m.jumped >= 0) <> (seconds >= 0) then m.jumped = 0
    m.jumped = m.jumped + seconds
    m.target = m.target + seconds
    if m.target > total - 2 then m.target = total - 2
    if m.target < 0 then m.target = 0
    if m.bar.visible
        NuP_ShowBar()
    else
        NuB_Tag()
    end if
    m.jump.control = "stop"
    m.jump.control = "start"
end sub

sub onJump()
    m.global.setField("uiAct", "NuTubePlayer.onJump")
    if m.target < 0 then return
    at = m.target
    m.target = -1
    NuP_SeekTo(at)
end sub

' The marker on the line: 10 seconds a press, more while the key is held.
sub NuP_Seek(ahead as boolean)
    total = NuP_Length()
    if total <= 0 then return
    by = 10
    if m.keyClock <> invalid and m.keyDown <> ""
        if m.keyClock.TotalMilliseconds() > 4000
            by = 60
        else if m.keyClock.TotalMilliseconds() > 1500
            by = 30
        end if
    end if
    if not ahead then by = -by
    if m.pending < 0 then m.pending = Int(m.place)
    m.pending = m.pending + by
    if m.pending > total - 2 then m.pending = total - 2
    if m.pending < 0 then m.pending = 0
    NuP_ShowBar()
end sub

sub NuP_SeekTo(at as integer)
    if m.info = invalid or m.over or m.tasks.play <> invalid then return
    m.place = at
    m.clockStill.Mark()
    m.video.seek = at
    if m.video.state = "paused" then m.video.control = "resume"
    if m.bar.visible then NuP_ShowBar()
end sub

sub NuP_Toggle()
    if m.over or m.info = invalid then return
    if m.video.state = "paused"
        m.video.control = "resume"
    else if m.video.state = "playing"
        m.video.control = "pause"
    end if
end sub

' The sounds to pick from. YouTube lists each one once per quality.
function NuP_Sounds() as object
    out = []
    if type(m.video.availableAudioTracks) <> "roArray" then return out
    seen = {}
    for each a in m.video.availableAudioTracks
        same = Str_Of(a.Name) + "|" + Str_Of(a.Language)
        if not seen.DoesExist(same)
            seen[same] = true
            out.Push({ id: Str_Of(a.Track), name: Str_Of(a.Name), lang: Str_Of(a.Language) })
        end if
    end for
    return out
end function

sub NuP_Focus()
    if m.panel.visible
        m.panel.setFocus(true)
    else
        m.panel.setFocus(false)
        m.top.setFocus(true)
    end if
    NuP_Caption(m.place)
end sub

function NuP_LiveWindow() as boolean
    if not m.video.hasField("pauseBufferPosition") then return false
    return Nu_LiveRewind(m.video.pauseBufferStart, m.video.pauseBufferEnd, m.video.pauseBufferPosition, -10) >= 0
end function

sub NuP_Press(id as string)
    if id = "play"
        NuP_Toggle()
    else if id = "back"
        NuP_Jump(-10)
    else if id = "golive"
        if m.info.live and NuP_LiveWindow() then m.video.seek = 999999
    else if id = "forward"
        NuP_Jump(30)
    else if id = "next"
        it = NuP_NextItem()
        if it <> invalid then NuP_Go(it)
        return
    else if id = "chat"
        NuC_Toggle()
    else if id = "captions"
        NuK_Captions()
    else if id = "settings"
        NuK_Settings()
    else if id = "subscribe"
        act = "subscribe"
        if NuA_Subscribed(m.global.nutubeSubs, m.key, m.item.ci) then act = "unsubscribe"
        NuK_PickDetail(act)
    else if id = "previous"
        NuK_PickDetail(id)
        return
    else
        m.sheetFrom = "bar"
        NuK_PickDetail(id)
    end if
    if not m.panel.visible then NuP_ShowBar()
end sub

sub NuP_Release()
    m.keyDown = ""
    m.held.control = "stop"
end sub

' The remote only says when a key goes down and up, so holding it is counted here.
sub onHeld()
    m.global.setField("uiAct", "NuTubePlayer.onHeld")
    if m.keyDown = "" or m.over or m.info = invalid or m.panel.visible or not m.top.isInFocusChain() then return
    NuP_Side(m.keyDown = "right")
    m.held.duration = 0.25
    if m.onLine then m.held.duration = 0.15
    m.held.control = "start"
end sub

sub NuP_Side(right as boolean)
    if not m.bar.visible
        if right then NuP_Jump(30) else NuP_Jump(-10)
    else if m.inSuggestions
        by = 1
        if not right then by = -1
        at = m.suggestAt + by
        if at >= 0 and at < m.suggestItems.Count() then m.suggestAt = at
        NuP_ShowBar()
    else if m.onLine
        NuP_Seek(right)
    else
        by = 1
        if not right then by = -1
        NuB_Step(by)
        NuP_ShowBar()
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NuTubePlayer.onKeyEvent")
    NuP_Release()
    if not press then return true
    if m.global.hasField("activity") then m.global.activity = true
    if key = "OK" and m.skipOffer <> invalid and m.skipped.visible
        offer = m.skipOffer
        m.skipOffer = invalid
        NuP_SkipPart(offer)
        return true
    end if
    if NuP_ShortKey(key) then return true
    if m.over or m.info = invalid
        if key = "back"
            m.top.event = { action: "close" }
        else if key = "OK" and m.over
            NuP_Start(m.item)
        end if
        return true
    end if
    if key = "back"
        if m.inSuggestions
            m.inSuggestions = false
            NuP_ShowBar()
        else if m.pending >= 0
            m.pending = -1
            NuP_ShowBar()
        else if m.bar.visible and m.moved
            NuP_HideBar()
        else
            m.top.event = { action: "close" }
        end if
    else if key = "OK"
        if not m.bar.visible
            NuP_ShowBar()
        else if m.inSuggestions
            NuP_Go(m.suggestItems[m.suggestAt])
        else if m.onLine
            if m.pending >= 0
                at = m.pending
                m.pending = -1
                NuP_SeekTo(at)
            end if
        else
            NuP_Press(m.spot)
        end if
    else if key = "play"
        NuP_Toggle()
    else if key = "left" or key = "right"
        NuP_Side(key = "right")
        m.keyDown = key
        m.keyClock = CreateObject("roTimespan")
        m.held.duration = 0.4
        m.held.control = "start"
    else if key = "rewind" or key = "replay"
        NuP_Jump(-10)
    else if key = "fastforward"
        NuP_Jump(30)
    else if key = "up" or key = "options"
        if not m.bar.visible
            NuP_ShowBar()
        else if m.inSuggestions
            m.inSuggestions = false
            NuP_ShowBar()
        else if not m.onLine and m.line.visible
            m.onLine = true
            NuP_ShowBar()
        end if
    else if key = "down"
        if not m.bar.visible
            m.sheetFrom = ""
            NuK_Details()
        else if m.onLine
            m.onLine = false
            m.pending = -1
            NuP_ShowBar()
        else if not m.inSuggestions and m.suggestItems.Count() > 0
            m.inSuggestions = true
            NuP_ShowBar()
        else if not m.inSuggestions
            m.sheetFrom = ""
            NuK_Details()
        end if
    end if
    return true
end function
