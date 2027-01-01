' The play bar of NuTube's player, as on Android TV: who and what is on, the line of
' the video with its parts, and a row of buttons. The remote stays with the player,
' which says which button is highlighted.
sub NuB_Init()
    for each id in ["shade", "suggestions", "suggestTitle", "suggestCards", "name", "who", "chips", "line", "now", "total", "track", "fill", "span", "marks", "knob", "knobRing", "buttons", "look", "lookStem", "lookBack", "lookClip", "lookArt", "lookAt", "lookBy", "lookName", "tag", "tagBack", "tagRound", "tagIcon", "tagBy", "tagAt", "edge", "edgeFill", "coming", "comingArt", "comingIn", "comingName"]
        m[id] = m.top.findNode(id)
    end for
    for each f in [["name", 40, true], ["suggestTitle", 28, true], ["who", 24, false], ["now", 22, false], ["total", 22, false], ["lookAt", 26, true], ["lookBy", 21, true], ["lookName", 20, false], ["tagBy", 38, true], ["tagAt", 22, false], ["comingIn", 19, true], ["comingName", 21, false]]
        Iptv_SetFont(m[f[0]], f[1], f[2])
    end for
    accent = Mui_Color("accent")
    for each id in ["fill", "edgeFill", "lookBy", "comingIn"]
        m[id].color = accent
    end for
    m.knobRing.blendColor = accent
    m.tagRound.blendColor = accent
    m.tagIcon.blendColor = Ui_Ink(accent)
    m.suggestTitle.text = L("A continuación y sugerencias")
    m.suggestNodes = []
    m.social = Mui_Box(m.buttons, "pkg:/images/pill60.9.png")
    m.gear = Mui_Box(m.buttons, "pkg:/images/pill60.9.png")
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
    words = [who]
    if d <> invalid
        if d.t <> "" then title = d.t
        if d.c <> "" then words = [d.c]
        words.Push(d.views)
        words.Push(d.age)
    else
        words.Push(Str_Of(m.item.n))
    end if
    Cjk_Text(m.name, Str_Glyphs(title, true))
    m.who.translation = [80, 58 + m.name.boundingRect().height]
    Cjk_Text(m.who, Str_Glyphs(Nu_Join(words), true))
end sub

sub NuB_Chips()
    list = []
    if m.info <> invalid and m.info.live then list.Push({ t: L("EN VIVO"), live: true })
    high = NuB_Height()
    if high <> "" then list.Push({ t: high })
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
        g.translation = [x, 56]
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
    out = []
    live = m.info <> invalid and m.info.live
    if m.info <> invalid
        if Str_Of(m.item.ci) <> ""
            who = Str_Of(m.item.c)
            face = ""
            subs = ""
            if m.details <> invalid
                if m.details.c <> "" then who = m.details.c
                face = m.details.face
                subs = m.details.subs
            end if
            if who = "" then who = L("Abrir canal")
            out.Push({ id: "channel", icon: "ic_profile", pic: face, t: Nu_Join([who, subs]), part: 0 })
        end if
        if m.info.about <> "" then out.Push({ id: "about", t: L("Descripción"), part: 0 })
        if m.key <> "" and Str_Of(m.item.ci) <> ""
            on = NuA_Subscribed(m.global.nutubeSubs, m.key, m.item.ci)
            text = L("Suscribirse")
            if on then text = L("Suscrito")
            out.Push({ id: "subscribe", t: text, on: on, part: 0 })
        end if
        if not live or NuP_LiveWindow() then out.Push({ id: "back", icon: "ic_jump_back", num: "10", t: L("Retroceder 10"), part: 1 })
        if m.past.Count() > 0 then out.Push({ id: "previous", icon: "ic_prev", t: L("Video anterior"), part: 1 })
    end if
    icon = "ic_pause"
    text = L("Pausar")
    if m.video.state = "paused"
        icon = "ic_play"
        text = L("Reproducir")
    end if
    out.Push({ id: "play", icon: icon, t: text, part: 1 })
    if m.info = invalid then return out
    if NuP_NextItem() <> invalid then out.Push({ id: "next", icon: "ic_next", t: L("Siguiente"), part: 1 })
    if live and NuP_LiveWindow() then out.Push({ id: "golive", icon: "ic_jump_ahead", t: L("Volver al directo"), part: 1 })
    if not live then out.Push({ id: "forward", icon: "ic_jump_ahead", num: "30", t: L("Adelantar 30"), part: 1 })
    if m.key <> ""
        likes = ""
        if m.details <> invalid then likes = m.details.likes
        out.Push({ id: "like", icon: "nutube_like", t: Nu_Join([L("Me gusta"), likes]), on: m.mine = "LIKE", part: 2 })
        out.Push({ id: "dislike", icon: "nutube_dislike", t: L("No me gusta"), on: m.mine = "DISLIKE", part: 2 })
    end if
    if m.details <> invalid
        if m.details.comments <> "" and not live then out.Push({ id: "comments", icon: "ic_comment", t: L("Comentarios"), part: 2 })
        if live and m.details.chat <> "" then out.Push({ id: "chat", icon: "ic_chat", t: L("Chat en vivo"), on: m.chatOn, part: 2 })
    end if
    if m.key <> "" then out.Push({ id: "lists", icon: "nutube_save", t: L("Guardar en una lista"), part: 2 })
    if m.info.captions.Count() > 0 and not live then out.Push({ id: "captions", icon: "ic_subs", t: L("Subtítulos"), on: m.track_ >= 0, part: 2 })
    out.Push({ id: "settings", icon: "ic_settings", t: L("Ajustes"), part: 2 })
    return out
end function

sub NuB_Buttons()
    list = NuB_List()
    m.shown = []
    for each it in list
        m.shown.Push(it.id)
    end for
    found = false
    for each id in m.shown
        if id = m.spot then found = true
    end for
    if not found then m.spot = "play"
    for each id in m.pills
        m.pills[id].g.visible = false
    end for
    widths = [0, 0, 0]
    for each it in list
        p = NuB_Pill(it)
        on = it.id = m.spot and not m.onLine and not m.inSuggestions
        named = it.icon = invalid or (on and it.part <> 1)
        h = 64
        if it.id = "play" then h = 88
        w = h
        if named
            w = 48 + p.tw
            if it.icon <> invalid then w = w + 36
        end if
        Mui_SizeBox(p, w, h)
        fill = "0xFFFFFF24"
        ink = "0xFFFFFFFF"
        if on
            fill = Mui_Color("accent")
            ink = Ui_Ink(fill)
        else if it.on = true
            ink = Mui_Color("accent")
        end if
        p.bg.visible = it.part <> 2 or on
        Mui_PaintBox(p, fill, false)
        side = Int((w - 34) / 2)
        if named then side = 18
        p.icon.translation = [side, Int((h - 34) / 2)]
        p.icon.visible = it.icon <> invalid
        p.icon.blendColor = ink
        if it.id = "channel" then p.faceMask.visible = Str_Of(it.pic) <> ""
        if it.id = "channel" and p.faceMask.visible
            p.icon.visible = false
            p.faceMask.translation = [side - 9, 6]
            p.face.uri = it.pic
        end if
        p.dot.visible = it.on = true
        p.dot.blendColor = ink
        p.dot.translation = [Int((w - 6) / 2), h - 12]
        if p.num <> invalid
            p.num.translation = [side, Int((h - 34) / 2)]
            p.num.color = ink
        end if
        p.label.visible = named
        p.label.color = ink
        x = 24
        if it.icon <> invalid then x = 60
        p.label.translation = [x, 0]
        p.h = h
        p.w = w
        widths[it.part] = widths[it.part] + w + 14
    end for
    for i = 0 to 2
        if widths[i] > 0 then widths[i] = widths[i] - 14
    end for
    need = widths[0] + widths[1] + widths[2] + 48
    k = 1.0
    if need > 1760 then k = 1760.0 / need
    right = 1760 - widths[2] * k
    middle = (1760 - widths[1] * k) / 2
    if middle > right - (widths[1] + 24) * k then middle = right - (widths[1] + 24) * k
    if middle < (widths[0] + 24) * k then middle = (widths[0] + 24) * k
    positions = [0, middle, right]
    groupAt = -1
    gearAt = -1
    for each it in list
        p = m.pills[it.id]
        if it.part = 2
            if groupAt < 0 then groupAt = positions[2]
            if gearAt < 0 and (it.id = "captions" or it.id = "settings") then gearAt = positions[2]
        end if
        p.g.scale = [k, k]
        p.g.translation = [positions[it.part], Int((88 - p.h * k) / 2)]
        p.g.visible = true
        positions[it.part] = positions[it.part] + (p.w + 14) * k
    end for
    m.social.g.visible = groupAt >= 0 and gearAt > groupAt
    m.gear.g.visible = gearAt >= 0
    if m.social.g.visible then NuB_ActionBase(m.social, groupAt, gearAt - groupAt - 14 * k, k)
    if m.gear.g.visible then NuB_ActionBase(m.gear, gearAt, positions[2] - gearAt - 14 * k, k)
end sub

sub NuB_ActionBase(base as object, x as float, w as float, k as float)
    Mui_SizeBox(base, Int(w), Int(64 * k))
    Mui_PaintBox(base, "0xFFFFFF24", false)
    base.g.translation = [x, Int((88 - 64 * k) / 2)]
end sub

function NuB_Pill(it as object) as object
    p = m.pills[it.id]
    if p = invalid
        shape = "pkg:/images/pill60.9.png"
        if it.id = "play" then shape = "pkg:/images/c/d96.png"
        p = Mui_Box(m.buttons, shape)
        p.icon = p.g.createChild("Poster")
        p.icon.width = 34
        p.icon.height = 34
        p.dot = p.g.createChild("Poster")
        p.dot.uri = "pkg:/images/c/d20.png"
        p.dot.width = 6
        p.dot.height = 6
        if it.id = "channel"
            p.faceMask = p.g.createChild("MaskGroup")
            p.faceMask.maskUri = "pkg:/images/c/d64.png"
            Mask_Apply(p.faceMask, 52, 52)
            p.face = p.faceMask.createChild("Poster")
            p.face.setFields({ width: 52, height: 52, loadWidth: 52, loadHeight: 52, loadDisplayMode: "scaleToZoom" })
        end if
        if it.num <> invalid
            p.num = p.g.createChild("Label")
            Iptv_SetFont(p.num, 12, true)
            p.num.width = 34
            p.num.height = 36
            p.num.horizAlign = "center"
            p.num.vertAlign = "center"
            p.num.text = it.num
        end if
        p.label = p.g.createChild("Label")
        Iptv_SetFont(p.label, 24, true)
        p.label.height = 64
        p.label.vertAlign = "center"
        p.label.maxLines = 1
        p.text = ""
        m.pills[it.id] = p
    end if
    icon = ""
    if it.icon <> invalid then icon = "pkg:/images/" + it.icon + ".png"
    if p.icon.uri <> icon then p.icon.uri = icon
    if p.text <> it.t
        p.text = it.t
        p.label.width = 0
        Cjk_Text(p.label, Str_Glyphs(it.t, true))
        p.tw = Int(p.label.boundingRect().width)
        if p.tw > 296 then p.tw = 296
        p.label.width = p.tw + 4
    end if
    return p
end function

sub NuB_Step(by as integer)
    for i = 0 to m.shown.Count() - 1
        if m.shown[i] = m.spot
            at = i + by
            if at >= 0 and at < m.shown.Count()
                m.spot = m.shown[at]
                if m.spot = "like" or m.spot = "dislike" then NuK_AskMine()
            end if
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
    left = 80
    w = 1760
    m.now.text = Nu_Clock(spot)
    text = Nu_Clock(total)
    if m.onLine then text = L("OK para saltar, Abajo para volver") + "     " + text
    m.total.text = text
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
    if m.onLine then size = 32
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
    m.look.translation = [left, m.line.translation[1] - 44 - high]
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

' Paint only the five visible suggestions, even when the queue is long.
sub NuB_Suggestions()
    if m.info = invalid then m.suggestItems = [] else m.suggestItems = NuB_MoreItems()
    count = m.suggestItems.Count()
    if count = 0 then m.inSuggestions = false
    m.suggestions.visible = count > 0
    if m.suggestAt >= count then m.suggestAt = 0
    y = 892
    if count = 0 then y = 966
    if m.inSuggestions then y = 698
    m.buttons.translation = [80, y]
    m.line.translation = [0, y - 26]
    m.shade.translation = [0, y - 278]
    m.shade.height = 1358 - y
    m.suggestions.translation = [0, y + 108]
    m.suggestTitle.visible = m.inSuggestions
    y = 0
    if m.inSuggestions then y = 42
    m.suggestCards.translation = [72, y]
    if count = 0 then return
    first = m.suggestAt - 3
    if first < 0 then first = 0
    if count >= 5 and first > count - 5 then first = count - 5
    for i = 0 to 4
        at = first + i
        if i >= m.suggestNodes.Count()
            if at >= count then exit for
            g = m.suggestCards.createChild("Group")
            node = g.createChild("NuTubeCard")
            g.translation = [i * 352, 0]
            m.suggestNodes.Push({ g: g, node: node, id: "" })
        end if
        card = m.suggestNodes[i]
        card.g.visible = at < count
        if at < count
            it = m.suggestItems[at]
            if card.id <> it.id
                c = CreateObject("roSGNode", "ContentNode")
                c.addFields({ nu: it })
                card.node.itemContent = c
                card.id = it.id
            end if
            card.node.itemHasFocus = m.inSuggestions and m.suggestAt = at
            card.node.rowHasFocus = m.inSuggestions
            card.node.rowListHasFocus = m.inSuggestions
        end if
    end for
end sub

function NuB_MoreItems() as object
    out = []
    seen = {}
    seen[m.item.id] = true
    list = [m.queue]
    if m.details <> invalid then list.Push(m.details.related)
    for each part in list
        for each it in part
            if not seen.DoesExist(it.id)
                out.Push(it)
                seen[it.id] = true
                if out.Count() >= 24 then return out
            end if
        end for
    end for
    return out
end function
