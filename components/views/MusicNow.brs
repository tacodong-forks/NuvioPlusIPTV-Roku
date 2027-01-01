' Now Playing: the cover with its record, the song's links, shuffle and repeat, the
' time, the transport, and the lyrics, queue and details tabs.
sub init()
    for each id in ["glow", "heading", "clock", "vinyl", "coverBg", "coverNote", "coverMask", "cover", "from", "title", "links", "modes", "seek", "seekBg", "seekBar", "seekGlow", "seekDot", "now", "total", "keys", "message", "tabs", "next", "empty", "info", "spin", "tick"]
        m[id] = m.top.findNode(id)
    end for
    m.cover.observeField("loadStatus", "onCover")
    Iptv_SetFont(m.heading, 24, true)
    Iptv_SetFont(m.clock, 26, false)
    Iptv_SetFont(m.from, 20, true)
    Iptv_SetFont(m.title, 60, true)
    Iptv_SetFont(m.now, 22, false)
    Iptv_SetFont(m.total, 22, false)
    Iptv_SetFont(m.message, 22, false)
    Iptv_SetFont(m.empty, 26, false)
    L_Label(m.heading, L("Reproduciendo ahora"))
    L_Label(m.from, L("Reproduciendo desde YouTube"))
    m.from.color = Mui_Color("accent")
    m.seekBar.blendColor = Mui_Color("accent")
    m.seekDot.blendColor = "0xFFFFFFFF"
    m.seekGlow.blendColor = Mui_Color("accent")
    Mask_Apply(m.coverMask, 524, 524)
    m.modeList = [
        { id: "shuffle", b: Mui_Button(m.modes, "pkg:/images/ic_shuffle.png", L("Aleatorio"), 58) }
        { id: "repeat", b: Mui_Button(m.modes, "pkg:/images/ic_repeat.png", L("Repetir"), 58) }
        { id: "heart", b: Mui_Button(m.modes, "pkg:/images/music_heart.png", L("Me gusta"), 58) }
    ]
    m.keyList = [
        { id: "previous", b: Mui_Button(m.keys, "pkg:/images/ic_prev.png", "", 76) }
        { id: "toggle", b: Mui_Button(m.keys, "pkg:/images/ic_pause.png", "", 96) }
        { id: "next", b: Mui_Button(m.keys, "pkg:/images/ic_next.png", "", 76) }
    ]
    MuN_LyricsInit()
    m.tabList = [{ id: "lyrics", t: L("Letras") }, { id: "next", t: L("A continuación") }, { id: "info", t: L("Información") }]
    for each t in m.tabList
        t.b = Mui_Button(m.tabs, "", "", 52)
        t.b.s = 0
        t.b.icon.visible = false
        Iptv_SetFont(t.b.label, 21, true)
        L_Label(t.b.label, t.t)
        t.b.tw = Int(t.b.label.boundingRect().width)
    end for
    m.tab = "lyrics"
    m.row = "keys"
    m.at = { links: 0, modes: 0, keys: 1, tabs: 0 }
    m.linkList = []
    m.song = invalid
    m.next.observeField("itemSelected", "onNext")
    m.tick.observeField("fire", "onTick")
    m.tick.control = "start"
    onTick()
end sub

sub L_Label(label as object, text as string)
    Cjk_Text(label, UCase(Str_Glyphs(text, true)))
end sub

sub onTick()
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    m.clock.text = Fmt_Clock(dt)
end sub

' Under the picture its corners would show.
sub onCover()
    if m.cover.loadStatus = "failed" and Instr(1, m.cover.uri, "/hq720.") > 0
        ' Not every video has the large one.
        m.cover.uri = m.cover.uri.Replace("/hq720.", "/mqdefault.")
        return
    end if
    m.coverBg.visible = m.cover.loadStatus <> "ready"
    m.coverNote.visible = m.coverBg.visible
end sub

sub onPlayer()
    p = m.top.player
    if m.observedPlayer <> invalid
        for each field in ["state", "at", "length"]
            m.observedPlayer.unobserveFieldScoped(field)
        end for
    end if
    m.observedPlayer = p
    if p = invalid then return
    p.observeFieldScoped("state", "onState")
    p.observeFieldScoped("at", "onAt")
    p.observeFieldScoped("length", "onAt")
    onState()
    onAt()
end sub

sub onState()
    if m.top.player = invalid then return
    m.global.setField("uiAct", "MusicNow.onState")
    s = m.top.player.state
    m.state = s
    if s.song = invalid then m.song = invalid
    if s.song <> invalid and (m.song = invalid or m.song.id <> s.song.id or m.song.p <> s.song.p) then MuN_Song(s.song)
    icon = "pkg:/images/ic_pause.png"
    if s.status <> "playing" and s.status <> "loading" then icon = "pkg:/images/ic_play.png"
    m.keyList[1].b.icon.uri = icon
    m.message.visible = s.status = "error"
    m.tabs.visible = s.status <> "error"
    Cjk_Text(m.message, Str_Glyphs(s.message, true))
    if s.status = "playing" and not App_Lite()
        if m.spin.state = "paused"
            m.spin.control = "resume"
        else if m.spin.state <> "running"
            m.spin.control = "start"
        end if
    else if m.spin.state = "running"
        m.spin.control = "pause"
    end if
    MuN_Tab()
    MuN_Paint()
end sub

sub MuN_Song(it as object)
    m.song = it
    pic = Str_Of(it.p)
    m.cover.uri = Mu_Sized(pic, 544)
    onCover()
    if not App_Lite() then m.glow.uri = Mu_Sized(pic, 60)
    for each size in [60, 48, 38]
        m.title.width = 0
        Cjk_Text(m.title, Str_Glyphs(it.t, true))
        m.title.font.size = size
        if m.title.boundingRect().width <= 880 then exit for
    end for
    m.title.width = 880
    ' The artist and the album lead to their pages.
    m.links.removeChildrenIndex(m.links.getChildCount(), 0)
    m.linkList = []
    x = 0
    for each one in [["artist", Str_Of(it.a), Str_Of(it.ai)], ["album", Str_Of(it.al), Str_Of(it.ali)]]
        if one[1] <> ""
            b = Mui_Button(m.links, "", "", 54)
            b.s = 0
            b.icon.visible = false
            text = one[1]
            if Len(text) > 32 then text = Left(text, 31) + "..."
            Iptv_SetFont(b.label, 27, one[0] = "artist")
            Cjk_Text(b.label, Str_Glyphs(text, true))
            b.tw = Int(b.label.boundingRect().width)
            m.linkList.Push({ id: one[0], b: b, open: one[2] })
        end if
    end for
    m.at.links = 0
    if m.row = "links" and not MuN_Open("links") then m.row = "keys"
end sub

' ---- The time ----

sub onAt()
    if m.top.player = invalid then return
    at = m.top.player.at
    total = m.top.player.length
    m.now.text = Nu_Clock(at)
    m.total.text = ""
    part = 0.0
    if total > 0
        m.total.text = Nu_Clock(total)
        part = at / total
        if part > 1 then part = 1.0
    end if
    w = Int(880 * part)
    m.seekBar.width = w
    if w < 8 then m.seekBar.width = 8
    m.seekDot.translation = [w - 11, -7]
    m.seekGlow.translation = [w - 20, -16]
    if m.lyric.visible then m.lyric.positionMs = at * 1000
end sub

' ---- What comes next, and the details ----

sub MuN_Tab()
    list = m.top.player.callFunc("MuP_Do", { act: "queue" })
    m.count = list.Count()
    ids = ""
    for each it in list
        ids = ids + it.id
    end for
    if ids <> m.listed
        m.listed = ids
        root = CreateObject("roSGNode", "ContentNode")
        for each it in list
            c = root.createChild("ContentNode")
            c.addFields({ mu: it })
        end for
        had = m.row = "list" and m.top.isInFocusChain()
        m.next.content = root
        if had and m.count = 0
            m.row = "keys"
            MuN_Focus()
        end if
    end if
    m.next.visible = m.tab = "next" and m.count > 0
    m.empty.visible = m.tab = "next" and m.count = 0
    text = L("Esta es la última canción.")
    if m.state.repeat = "all" then text = L("La lista vuelve a empezar al terminar.")
    Cjk_Text(m.empty, Str_Glyphs(text, true))
    m.info.visible = m.tab = "info"
    if m.tab = "info" then MuN_Info()
    MuN_LyricsTab()
    if not m.tabs.visible and (m.row = "tabs" or m.row = "lyricAction" or m.row = "lyricRead") then m.row = "keys"
end sub

sub MuN_RatingChanged()
    if m.tab = "info" then MuN_Info()
    MuN_Paint()
end sub

sub MuN_Info()
    m.info.removeChildrenIndex(m.info.getChildCount(), 0)
    it = m.song
    if it = invalid then return
    album = Str_Of(it.al)
    if album = "" then album = "-"
    length = Str_Of(it.l)
    if length = "" then length = Nu_Clock(m.top.player.length)
    kind = L("Canción")
    if it.v = true then kind = L("Video")
    list = [[L("Artista"), Str_Of(it.a)], [L("Álbum"), album], [L("Duración"), length], [L("Tipo"), kind], [L("En la lista"), (m.state.index + 1).ToStr() + " / " + m.state.count.ToStr()], [L("Fuente"), "YouTube Music"]]
    rating = L("Sin Me gusta")
    if m.top.rating = "liked" then rating = L("Me gusta")
    if m.top.rating = "" then rating = "-"
    list.Push([L("Biblioteca"), rating])
    for i = 0 to list.Count() - 1
        g = m.info.createChild("Group")
        g.translation = [(i mod 2) * 450, Int(i / 2) * 92]
        a = g.createChild("Label")
        Iptv_SetFont(a, 18, true)
        a.color = "0x8C8C94FF"
        L_Label(a, list[i][0])
        b = g.createChild("Label")
        Iptv_SetFont(b, 25, false)
        b.translation = [0, 28]
        b.width = 420
        b.maxLines = 1
        Cjk_Text(b, Str_Glyphs(list[i][1], true))
    end for
end sub

' ---- The focus ----

function MuN_Open(row as string) as boolean
    if row = "links"
        for each lk in m.linkList
            if lk.open <> "" then return true
        end for
        return false
    end if
    if row = "lyricAction" then return m.lyric.visible and m.canvasButton.g.visible
    if row = "lyricRead" then return m.lyric.visible and m.lyric.canScroll
    if row = "list" then return m.tab = "next" and m.count > 0
    return true
end function

function MuN_Focus(unused = invalid as dynamic) as dynamic
    if m.row = "list" and MuN_Open("list")
        m.next.setFocus(true)
    else
        if m.row = "list" then m.row = "keys"
        m.next.setFocus(false)
        m.top.setFocus(true)
    end if
    MuN_Paint()
    return invalid
end function

function MuN_Leave(unused = invalid as dynamic) as dynamic
    MuN_LyricsStop()
    m.top.player = invalid
    m.tick.control = "stop"
    return invalid
end function

sub MuN_Paint()
    here = m.top.isInFocusChain()
    x = 0
    for i = 0 to m.linkList.Count() - 1
        lk = m.linkList[i]
        lk.b.g.translation = [x, 0]
        on = here and m.row = "links" and i = m.at.links
        x = x + Mui_PaintButton(lk.b, false, on, true) + 8
        ' Plain text until it has the focus.
        lk.b.bg.visible = on
        lk.b.label.color = "0xFFFFFFFF"
        if lk.id = "album" and not on then lk.b.label.color = "0xBDBDBDFF"
    end for
    x = 0
    for i = 0 to m.modeList.Count() - 1
        d = m.modeList[i]
        active = false
        if m.state <> invalid
            if d.id = "shuffle" then active = m.state.shuffle
            if d.id = "repeat"
                active = m.state.repeat <> "off"
                text = L("Repetir")
                if m.state.repeat = "all" then text = L("Repetir todo")
                if m.state.repeat = "one" then text = L("Repetir una")
                Cjk_Text(d.b.label, Str_Glyphs(text, true))
                d.b.tw = Int(d.b.label.boundingRect().width)
            end if
        end if
        if d.id = "heart"
            active = m.top.rating = "liked"
            pic = "pkg:/images/music_heart.png"
            if active then pic = "pkg:/images/music_heart_fill.png"
            d.b.icon.uri = pic
        end if
        d.b.g.translation = [x, 0]
        x = x + Mui_PaintButton(d.b, active, here and m.row = "modes" and i = m.at.modes, d.id <> "heart") + 16
    end for
    x = 0
    for i = 0 to 2
        k = m.keyList[i]
        on = here and m.row = "keys" and i = m.at.keys
        ' Round, also with the focus.
        h = k.b.h
        Mui_SizeBox(k.b, h, h)
        k.b.gap.visible = false
        k.b.label.visible = false
        k.b.g.translation = [x, Int((96 - h) / 2)]
        k.b.icon.translation = [Int((h - k.b.s) / 2), Int((h - k.b.s) / 2)]
        fill = Mui_Color("raised")
        ink = "0xFFFFFFFF"
        if i = 1
            fill = Mui_Color("accent")
            ink = Ui_Ink(fill)
        else if on
            fill = Mui_Color("focus")
        end if
        Mui_PaintBox(k.b, fill, on)
        if on and i = 1
            ' The outline is the same colour as this one, so it needs a gap.
            k.b.gap.visible = true
            k.b.gap.width = h + 8
            k.b.gap.height = h + 8
            k.b.ring.translation = [-8, -8]
            k.b.ring.width = h + 16
            k.b.ring.height = h + 16
        end if
        k.b.icon.blendColor = ink
        x = x + h + 30
    end for
    x = 0
    for i = 0 to m.tabList.Count() - 1
        t = m.tabList[i]
        on = here and m.row = "tabs" and i = m.at.tabs
        t.b.g.translation = [x, 0]
        x = x + Mui_PaintButton(t.b, false, on, true) + 8
        t.b.bg.visible = on or m.tab = t.id
        t.b.label.color = "0x9A9AA6FF"
        if on or m.tab = t.id then t.b.label.color = "0xFFFFFFFF"
    end for
    focused = here and m.row = "seek"
    m.seekGlow.visible = focused
    MuN_LyricsPaint(here)
end sub

sub onNext()
    m.global.setField("uiAct", "MusicNow.onNext")
    index = m.state.index + 1 + m.next.itemSelected
    m.row = "keys"
    m.at.keys = 1
    m.top.player.callFunc("MuP_Do", { act: "jump", index: index })
    MuN_Focus()
end sub

function MuN_Order() as object
    if m.lyricExpanded then return ["lyricAction", "lyricRead"]
    return ["links", "modes", "seek", "keys", "tabs", "list", "lyricAction", "lyricRead"]
end function

sub MuN_Move(by as integer)
    order = MuN_Order()
    at = 0
    for i = 0 to order.Count() - 1
        if order[i] = m.row then at = i
    end for
    at = at + by
    while at >= 0 and at < order.Count()
        ok = MuN_Open(order[at])
        ' Nothing to press there while the message is in its place.
        if order[at] = "tabs" and not m.tabs.visible then ok = false
        if ok
            m.row = order[at]
            MuN_Focus()
            return
        end if
        at = at + by
    end while
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "MusicNow.onKeyEvent")
    if not press then return true
    if m.global.hasField("activity") then m.global.activity = true
    if key = "back"
        if m.lyricExpanded
            MuN_LyricsExpand(false)
        else if m.row = "lyricRead"
            MuN_LyricsExitRead()
        else
            m.top.event = { action: "close" }
        end if
    else if key = "options" or (key = "right" and m.row = "list")
        it = m.song
        if m.row = "list" and m.next.itemFocused >= 0 and m.next.content.getChild(m.next.itemFocused) <> invalid then it = m.next.content.getChild(m.next.itemFocused).mu
        action = "optionsNow"
        if m.row = "list" then action = "options"
        if it <> invalid then m.top.event = { action: action, item: it }
    else if key = "play"
        MuN_Tell("toggle")
    else if key = "fastforward"
        MuN_Tell("next")
    else if key = "rewind"
        MuN_Tell("previous")
    else if key = "replay"
        m.top.player.callFunc("MuP_Do", { act: "seekBy", by: -10 })
    else if key = "up" or key = "down"
        by = 1
        if key = "up" then by = -1
        if m.row = "lyricRead"
            if not m.lyric.callFunc("MuLP_Step", by) then MuN_LyricsExitRead()
        else
            MuN_Move(by)
        end if
    else if key = "left" or key = "right"
        by = 1
        if key = "left" then by = -1
        if m.row = "seek"
            m.top.player.callFunc("MuP_Do", { act: "seekBy", by: by * 10 })
        else if m.row = "lyricAction"
            if by < 0 and not m.lyricExpanded
                m.row = "tabs"
                MuN_Paint()
            end if
        else if m.row <> "list" and m.row <> "lyricRead"
            counts = { links: m.linkList.Count(), modes: m.modeList.Count(), keys: 3, tabs: m.tabList.Count() }
            at = m.at[m.row] + by
            if at >= 0 and at < counts[m.row] then m.at[m.row] = at
            if m.row = "links" and m.linkList[m.at.links].open = "" then m.at.links = m.at.links - by
            if m.row = "tabs"
                m.tab = m.tabList[m.at.tabs].id
                MuN_Tab()
            end if
            MuN_Paint()
        end if
    else if key = "OK"
        MuN_Press()
    end if
    return true
end function

sub MuN_Tell(act as string)
    m.top.player.callFunc("MuP_Do", { act: act })
end sub

sub MuN_Press()
    if m.row = "lyricAction"
        if not MuN_LyricsRetry() then MuN_LyricsExpand(not m.lyricExpanded)
    else if m.row = "keys"
        MuN_Tell(m.keyList[m.at.keys].id)
    else if m.row = "modes"
        act = m.modeList[m.at.modes].id
        if act = "heart" and m.song <> invalid
            m.top.event = { action: "heart", item: m.song }
        else
            MuN_Tell(act)
        end if
    else if m.row = "seek"
        MuN_Tell("toggle")
    else if m.row = "links"
        lk = m.linkList[m.at.links]
        if lk.open = "" then return
        it = Mu_Item(lk.id, lk.open, "")
        if lk.id = "artist"
            it.t = m.song.a
        else
            it.t = m.song.al
            it.a = m.song.a
            it.p = m.song.p
        end if
        m.top.event = { action: "open", item: it }
    end if
end sub
