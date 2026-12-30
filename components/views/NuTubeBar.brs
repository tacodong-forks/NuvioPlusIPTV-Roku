' The play bar of NuTube's player, as on Android TV: who and what is on, the line of
' the video with its parts, and a row of buttons. The remote stays with the player,
' which says which button is highlighted.
sub NuB_Init()
    for each id in ["faceMask", "face", "name", "who", "chips", "line", "now", "total", "track", "fill", "span", "marks", "knob", "knobRing", "buttons", "look", "lookStem", "lookBack", "lookClip", "lookArt", "lookAt", "lookBy", "lookName", "tag", "tagBack", "tagRound", "tagIcon", "tagBy", "tagAt", "edge", "edgeFill", "coming", "comingArt", "comingIn", "comingName"]
        m[id] = m.top.findNode(id)
    end for
    for each f in [["name", 30, true], ["who", 24, false], ["now", 22, false], ["total", 22, false], ["lookAt", 26, true], ["lookBy", 21, true], ["lookName", 20, false], ["tagBy", 38, true], ["tagAt", 22, false], ["comingIn", 19, true], ["comingName", 21, false]]
        Iptv_SetFont(m[f[0]], f[1], f[2])
    end for
    accent = Mui_Color("accent")
    for each id in ["fill", "edgeFill", "lookBy", "comingIn"]
        m[id].color = accent
    end for
    m.knobRing.blendColor = accent
    m.tagRound.blendColor = accent
    m.tagIcon.blendColor = Ui_Ink(accent)
    Mask_Apply(m.faceMask, 72, 72)
    m.pills = {}
    m.onLine = false
    m.pending = -1
    m.spot = "play"
end sub

' ---- What's on ----

sub NuB_Names()
    d = m.details
    title = Str_Of(m.item.t)
    who = Str_Of(m.item.c)
    face = ""
    words = [who]
    if d <> invalid
        if d.t <> "" then title = d.t
        if d.c <> "" then words = [d.c]
        words.Push(d.views)
        words.Push(d.age)
        face = d.face
    else
        words.Push(Str_Of(m.item.n))
    end if
    m.face.uri = face
    m.faceMask.visible = face <> ""
    x = 80
    if face <> "" then x = 176
    m.name.translation = [x, 828]
    m.who.translation = [x, 872]
    m.name.width = 1420 - x
    m.who.width = 1420 - x
    Cjk_Text(m.name, Str_Glyphs(title, true))
    Cjk_Text(m.who, Str_Glyphs(Nu_Join(words), true))
end sub

sub NuB_Chips()
    list = []
    if m.info <> invalid and m.info.live then list.Push({ t: L("EN VIVO"), live: true })
    high = NuB_Height()
    if high <> "" then list.Push({ t: high })
    if m.track_ >= 0 then list.Push({ t: "CC" })
    if m.video.state = "paused" then list.Push({ t: UCase(L("En pausa")) })
    key = FormatJson(list)
    if key = m.chipKey then return
    m.chipKey = key
    m.chips.removeChildrenIndex(m.chips.getChildCount(), 0)
    x = 1840
    for i = list.Count() - 1 to 0 step -1
        g = m.chips.createChild("Group")
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/badge.9.png"
        bg.height = 34
        bg.blendColor = "0xFFFFFF1F"
        lb = g.createChild("Label")
        Iptv_SetFont(lb, 20, true)
        lb.height = 34
        lb.vertAlign = "center"
        lb.text = list[i].t
        at = 13
        if list[i].live = true
            bg.blendColor = "0xE53935FF"
            dot = g.createChild("Poster")
            dot.uri = "pkg:/images/c/d20.png"
            dot.width = 12
            dot.height = 12
            dot.translation = [13, 11]
            at = 33
        end if
        lb.translation = [at, 0]
        w = Int(lb.boundingRect().width) + at + 13
        bg.width = w
        x = x - w
        g.translation = [x, 850]
        x = x - 12
    end for
end sub

' The picture's real size, once the Roku says it.
function NuB_Height() as string
    if not m.video.hasField("downloadedSegment") then return ""
    s = m.video.downloadedSegment
    if type(s) <> "roAssociativeArray" then return ""
    if ToInt(s.height, 0) > 0 then m.high = Nu_Height("X:RESOLUTION=" + ToInt(s.width, 0).ToStr() + "x" + ToInt(s.height, 0).ToStr())
    if m.high <= 0 then return ""
    return m.high.ToStr() + "p"
end function

' ---- The buttons ----

function NuB_List() as object
    live = m.info <> invalid and m.info.live
    paused = m.video.state = "paused"
    out = []
    if paused then out.Push({ id: "play", icon: "ic_play", t: L("Reproducir"), small: true }) else out.Push({ id: "play", icon: "ic_pause", t: L("Pausar"), small: true })
    if m.info = invalid then return out
    if not live
        out.Push({ id: "back", icon: "ic_jump_back", num: "10", t: L("Retroceder 10"), small: true })
        out.Push({ id: "forward", icon: "ic_jump_ahead", num: "30", t: L("Adelantar 30"), small: true })
    end if
    if NuP_NextItem() <> invalid then out.Push({ id: "next", icon: "ic_next", t: L("Siguiente"), small: true })
    if live and m.details <> invalid and m.details.chat <> ""
        out.Push({ id: "chat", icon: "ic_chat", t: L("Chat en vivo"), on: m.chatOn })
        out.Push({ id: "chatstyle", icon: "ic_chat_style", t: L("Aspecto del chat") })
    end if
    if m.info.captions.Count() > 0 and not live then out.Push({ id: "captions", icon: "ic_subs", t: L("Subtítulos"), on: m.track_ >= 0 })
    if NuP_Sounds().Count() > 1 then out.Push({ id: "audio", icon: "ic_audio", t: L("Audio") })
    top = ToInt(NuSt_Prefs().quality, 0)
    text = L("Automática")
    if top > 0 then text = top.ToStr() + "p"
    out.Push({ id: "quality", icon: "ic_quality", t: text })
    if not live and m.video.hasField("playbackSpeed") then out.Push({ id: "speed", icon: "ic_speed", t: NuK_SpeedName(NuSt_Speed()), on: NuSt_Speed() <> 100 })
    if not live then out.Push({ id: "loop", icon: "ic_repeat", t: L("Repetir"), on: m.looping })
    out.Push({ id: "details", icon: "ic_comment", t: L("Detalles y comentarios") })
    return out
end function

sub NuB_Buttons()
    list = NuB_List()
    m.shown = []
    found = false
    total = 0
    for each it in list
        m.shown.Push(it.id)
        if it.id = m.spot then found = true
        p = NuB_Pill(it)
        if it.small = true then total = total + 76 else total = total + 86 + p.tw + 16
    end for
    if not found then m.spot = "play"
    for each id in m.pills
        m.pills[id].g.visible = false
    end for
    tight = total + 150 > 1760
    x = 0
    for each it in list
        p = m.pills[it.id]
        on = it.id = m.spot and not m.onLine
        named = on or not (tight or it.small = true)
        w = 60
        if named then w = 86 + p.tw
        Mui_SizeBox(p, w, 60)
        fill = "0xFFFFFF24"
        if on then fill = Mui_Color("focus")
        Mui_PaintBox(p, fill, on)
        side = 14
        if named then side = 22
        p.icon.translation = [side, 14]
        ink = "0xFFFFFFFF"
        if it.on = true then ink = Mui_Color("accent")
        p.icon.blendColor = ink
        ' With a white accent the tint alone would not show.
        p.dot.visible = it.on = true
        p.dot.blendColor = Mui_Color("accent")
        p.dot.translation = [side + 12, 48]
        if p.num <> invalid
            p.num.translation = [side, 15]
            p.num.color = ink
        end if
        p.label.visible = named
        p.label.translation = [64, 0]
        p.g.translation = [x, 0]
        p.g.visible = true
        x = x + w + 16
    end for
end sub

function NuB_Pill(it as object) as object
    p = m.pills[it.id]
    if p = invalid
        p = Mui_Box(m.buttons, "pkg:/images/pill60.9.png")
        p.icon = p.g.createChild("Poster")
        p.icon.width = 32
        p.icon.height = 32
        p.dot = p.g.createChild("Poster")
        p.dot.uri = "pkg:/images/c/d20.png"
        p.dot.width = 8
        p.dot.height = 8
        if it.num <> invalid
            p.num = p.g.createChild("Label")
            Iptv_SetFont(p.num, 12, true)
            p.num.width = 32
            p.num.height = 36
            p.num.horizAlign = "center"
            p.num.vertAlign = "center"
            p.num.text = it.num
        end if
        p.label = p.g.createChild("Label")
        Iptv_SetFont(p.label, 23, false)
        p.label.height = 60
        p.label.vertAlign = "center"
        p.label.color = "0xFFFFFFFF"
        p.text = ""
        m.pills[it.id] = p
    end if
    icon = "pkg:/images/" + it.icon + ".png"
    if p.icon.uri <> icon then p.icon.uri = icon
    if p.text <> it.t
        p.text = it.t
        p.label.text = it.t
        p.tw = Int(p.label.boundingRect().width)
    end if
    return p
end function

sub NuB_Step(by as integer)
    for i = 0 to m.shown.Count() - 1
        if m.shown[i] = m.spot
            at = i + by
            if at >= 0 and at < m.shown.Count() then m.spot = m.shown[at]
            exit for
        end if
    end for
    NuB_Buttons()
end sub

' ---- The line of the video ----

sub NuB_Line()
    total = NuP_Length()
    live = m.info <> invalid and m.info.live
    m.line.visible = total > 0 and not live
    if not m.line.visible
        m.look.visible = false
        m.marksKey = ""
        return
    end if
    at = m.place
    if m.target >= 0 then at = m.target
    if at > total then at = total
    spot = at
    if m.pending >= 0 then spot = m.pending
    left = 80 + 24
    if total >= 3600 then left = left + 106 else left = left + 76
    m.now.text = Nu_Clock(spot)
    if m.onLine then text = L("OK para saltar, Abajo para volver") else text = Nu_Clock(total) + "     " + L("Arriba para buscar")
    if m.total.text <> text
        m.total.width = 0
        m.total.text = text
        m.totalW = m.total.boundingRect().width
        m.total.width = m.totalW + 2
        m.total.translation = [1840 - m.totalW - 2, -20]
    end if
    w = 1840 - m.totalW - 26 - left
    high = 10
    if m.onLine then high = 14
    y = -high / 2
    m.lineX = left
    m.lineW = w
    for each bar in [m.track, m.fill, m.span]
        bar.height = high
        bar.translation = [left, y]
    end for
    m.track.width = w
    m.fill.width = w * at / total
    m.span.visible = m.pending >= 0
    if m.pending >= 0
        a = at
        b = m.pending
        if a > b
            a = m.pending
            b = at
        end if
        m.span.translation = [left + w * a / total, y]
        m.span.width = w * (b - a) / total + 2
    end if
    x = left + w * spot / total
    size = 20
    if m.onLine then size = 26
    m.knobRing.visible = m.onLine
    m.knobRing.translation = [x - 20, -20]
    m.knob.uri = "pkg:/images/c/d" + size.ToStr() + ".png"
    m.knob.width = size
    m.knob.height = size
    m.knob.translation = [x - size / 2, -size / 2]
    NuB_Marks(left, w, high, total)
    NuB_Look(x, at, total)
end sub

' Yellow where SponsorBlock skips, and a small gap where each chapter starts.
sub NuB_Marks(left as float, w as float, high as integer, total as integer)
    key = FormatJson([Int(left), Int(w), high, total, m.segments.Count(), m.chapters.Count()])
    if key = m.marksKey then return
    m.marksKey = key
    m.marks.removeChildrenIndex(m.marks.getChildCount(), 0)
    for each s in m.segments
        if s.a < total and m.marks.getChildCount() < 40
            r = m.marks.createChild("Rectangle")
            wide = w * (s.b - s.a) / total
            if wide < 4 then wide = 4
            r.width = wide
            r.height = high
            r.translation = [left + w * s.a / total, -high / 2]
            r.color = Mui_Color("star")
        end if
    end for
    for each c in m.chapters
        if c.at > 0 and c.at < total
            r = m.marks.createChild("Rectangle")
            r.width = 4
            r.height = high
            r.translation = [left + w * c.at / total - 2, -high / 2]
            r.color = "0x000000B3"
        end if
    end for
end sub

' The card over the marker: the picture there, the time and how far it is.
sub NuB_Look(x as float, at as dynamic, total as integer)
    m.look.visible = m.onLine and m.pending >= 0
    if not m.look.visible then return
    high = 12
    if m.board <> invalid
        spot = Nu_BoardAt(m.board, m.pending)
        scale = 384 / m.board.w
        m.lookArt.width = m.board.w * m.board.across * scale
        m.lookArt.height = m.board.h * spot.rows * scale
        m.lookArt.translation = [-spot.col * 384, -spot.row * m.board.h * scale]
        if m.lookArt.uri <> spot.url then m.lookArt.uri = spot.url
        high = 240
    end if
    m.lookClip.visible = m.board <> invalid
    m.lookAt.text = Nu_Clock(m.pending)
    by = m.pending - Int(at)
    if by < 0 then text = "-" + Nu_Clock(-by) else text = "+" + Nu_Clock(by)
    m.lookBy.text = text
    m.lookAt.translation = [18, high - 6]
    m.lookBy.translation = [240, high - 6]
    chapter = Nu_ChapterAt(m.chapters, m.pending)
    Cjk_Text(m.lookName, Str_Glyphs(chapter, true))
    m.lookName.translation = [18, high + 32]
    high = high + 44
    if chapter <> "" then high = high + 30
    m.lookBack.height = high
    left = x - 204
    if left < m.lineX then left = m.lineX
    if left > m.lineX + m.lineW - 408 then left = m.lineX + m.lineW - 408
    m.look.translation = [left, 944 - 44 - high]
    m.lookStem.translation = [x - left - 2, high]
end sub

' ---- The tag of a jump with the bar hidden ----

sub NuB_Tag()
    total = NuP_Length()
    by = m.jumped
    ahead = by >= 0
    if not ahead then by = -by
    text = by.ToStr() + "s"
    if by >= 60 then text = Nu_Clock(by)
    if ahead then text = "+" + text else text = "-" + text
    m.tagBy.text = text
    m.tagAt.text = Nu_Clock(m.target) + " / " + Nu_Clock(total)
    if ahead then m.tagIcon.uri = "pkg:/images/ic_forward.png" else m.tagIcon.uri = "pkg:/images/ic_rewind.png"
    w = m.tagBy.boundingRect().width
    if m.tagAt.boundingRect().width > w then w = m.tagAt.boundingRect().width
    m.tagBack.width = w + 148
    m.tag.translation = [1840 - w - 148, 484]
    m.tag.visible = true
    m.edgeFill.width = 1920 * m.target / total
    m.edge.visible = true
    m.untag.control = "stop"
    m.untag.control = "start"
end sub

sub onUntag()
    m.global.setField("uiAct", "NuTubePlayer.onUntag")
    m.tag.visible = false
    m.edge.visible = false
end sub

' ---- What comes next ----

sub NuB_Coming()
    total = NuP_Length()
    rest = total - Int(m.place)
    it = invalid
    if m.moved and not m.info.live and not m.looping and total > 30 and rest <= 12 and not m.panel.visible then it = NuP_NextItem(true)
    m.coming.visible = it <> invalid
    if it = invalid then return
    if rest < 1 then rest = 1
    y = 760
    if m.bar.visible then y = 550
    m.coming.translation = [1560, y]
    m.comingIn.text = L("A continuación en {n}").Replace("{n}", rest.ToStr())
    if m.comingArt.uri <> it.p
        m.comingArt.uri = it.p
        Cjk_Text(m.comingName, Str_Glyphs(it.t, true))
    end if
end sub
