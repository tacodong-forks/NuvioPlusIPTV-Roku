' The bar over a full-screen channel, as on Android TV: what is on, a row of
' buttons, a line to look at other programs, and Quick Channels under it.
' Without the buttons it is the short banner shown when changing channels.

sub Bar_Init()
    m.full = false
    m.barZone = "buttons"
    m.barIdx = 0
    m.quickOpen = false
    m.quickIdx = 0
    m.quickTop = 0
    m.barPanel = Bar_Poster(m.bar, "pkg:/images/card.9.png", 40, 620, 1840, 420)
    m.barPanel.blendColor = "0x121214ED"
    m.body = m.bar.createChild("Group")
    m.barArtBg = Bar_Poster(m.body, "pkg:/images/card.9.png", 80, 660, 144, 216)
    m.barArtBg.blendColor = Mui_Color("card")
    m.barLogo = Bar_Poster(m.body, "", 92, 720, 120, 96)
    m.barArt = Bar_Poster(m.body, "", 80, 660, 144, 216)
    m.barArt.loadDisplayMode = "scaleToZoom"
    m.barName = Bar_Label(m.body, 252, 716, 30, true, "text")
    m.barChips = m.body.createChild("Group")
    m.barClock = Bar_Label(m.body, 1540, 716, 26, false, "text")
    m.barClock.width = 300
    m.barClock.horizAlign = "right"
    m.barLine = Bar_Label(m.body, 252, 764, 24, false, "text")
    m.barLine.width = 1588
    m.barDesc = Bar_Label(m.body, 252, 812, 24, false, "dim")
    m.barDesc.height = 64
    m.barDesc.wrap = true
    m.barDesc.maxLines = 2
    m.barDesc.vertAlign = "top"
    m.barNext = Bar_Label(m.body, 1320, 806, 22, false, "dim")
    m.barNext.width = 520
    m.barNext.horizAlign = "right"
    m.barStart = Bar_Label(m.body, 80, 893, 22, false, "dim")
    m.barStart.width = 124
    m.barEnd = Bar_Label(m.body, 1716, 893, 22, false, "dim")
    m.barEnd.width = 124
    m.barEnd.horizAlign = "right"
    m.barTrackBox = Mui_Box(m.body, "pkg:/images/pill60.9.png")
    m.barTrackBox.g.translation = [216, 890]
    Mui_SizeBox(m.barTrackBox, 1488, 40)
    m.barTrack = m.body.createChild("Rectangle")
    m.barTrack.translation = [230, 905]
    m.barTrack.width = 1460
    m.barTrack.height = 10
    m.barTrack.color = "0xFFFFFF29"
    m.barFill = m.body.createChild("Rectangle")
    m.barFill.translation = [230, 905]
    m.barFill.height = 10
    m.barFill.color = "0xFFFFFFD9"
    m.barRow = m.bar.createChild("Group")
    m.barBtns = {}
    m.barHint = Bar_Label(m.bar, 460, 1022, 20, false, "dim")
    m.barHint.width = 1000
    m.barHint.horizAlign = "center"
    m.barHint.text = L("Abajo: canales rápidos")
    m.quick = m.bar.createChild("Group")
    m.quick.visible = false
    head = Bar_Label(m.quick, 80, 868, 20, true, "text")
    head.text = L("Vistos recientemente")
    m.quickCards = []
    x = 80
    for i = 0 to 4
        w = 336
        if i = 0 then w = 192
        q = Mui_Box(m.quick, "pkg:/images/card.9.png")
        q.g.translation = [x, 914]
        Mui_SizeBox(q, w, 100)
        x = x + w + 18
        q.logo = Bar_Poster(q.g, "", 20, 26, 48, 48)
        q.name = Bar_Label(q.g, 82, 14, 24, true, "text")
        q.name.width = w - 98
        q.show = Bar_Label(q.g, 82, 52, 20, false, "dim")
        q.show.width = w - 98
        m.quickCards.Push(q)
    end for
    first = m.quickCards[0]
    first.logo.uri = "pkg:/images/ic_calendar.png"
    first.logo.width = 30
    first.logo.height = 30
    first.logo.translation = [22, 35]
    first.name.text = L("Guía")
    first.name.translation = [66, 32]
    first.name.width = 118
    first.show.visible = false
end sub

function Bar_Poster(parent as object, uri as string, x as integer, y as integer, w as integer, h as integer) as object
    p = parent.createChild("Poster")
    p.translation = [x, y]
    p.width = w
    p.height = h
    p.loadWidth = w * 2
    p.loadHeight = h * 2
    if uri = "" then p.loadDisplayMode = "scaleToFit"
    if Instr(1, uri, ".9.png") > 0
        p.loadWidth = 0
        p.loadHeight = 0
    end if
    p.uri = uri
    return p
end function

function Bar_Label(parent as object, x as integer, y as integer, size as integer, bold as boolean, color as string) as object
    lb = parent.createChild("Label")
    lb.translation = [x, y]
    lb.height = 40
    lb.vertAlign = "center"
    lb.maxLines = 1
    Iptv_SetFont(lb, size, bold)
    lb.color = Mui_Color(color)
    if color = "dim" then lb.color = "0xB3B3B3FF"
    return lb
end function

' Banner: only what is on.
sub Watch_ShowBar()
    m.watchGrad.visible = Str_Of(m.prefs.fullBar) <> "panel"
    m.bar.visible = true
    Watch_Paint()
    m.barTimer.duration = Watch_BarSecs()
    m.barTimer.control = "stop"
    m.barTimer.control = "start"
end sub

sub Watch_OpenBar()
    m.full = true
    m.quickOpen = false
    m.barZone = "buttons"
    list = Bar_List()
    m.barIdx = 0
    for i = 0 to list.Count() - 1
        if list[i].id = "channels" then m.barIdx = i
    end for
    Watch_ShowBar()
end sub

sub Watch_HideBar()
    m.watchGrad.visible = false
    m.bar.visible = false
    m.barTimer.control = "stop"
    m.barAt = invalid
    m.full = false
    m.quickOpen = false
end sub

sub onBarTimer()
    m.global.setField("uiAct", "LiveScreen.onBarTimer")
    if m.watchMsg.text <> ""
        m.full = false
        m.quickOpen = false
        m.barAt = invalid
        Watch_Paint()
        ' Looks again later: once the message is gone the bar goes too.
        m.barTimer.control = "start"
        return
    end if
    Watch_HideBar()
end sub

' The buttons that do something for this channel.
function Bar_List() as object
    c = Watch_BarChan()
    list = [{ id: "guide", icon: "ic_calendar", label: L("Guía") }, { id: "channels", icon: "ic_live", label: L("Canales") }]
    if c = invalid then return list
    if Live_Alts(c).Count() > 1 then list.Push({ id: "backups", icon: "ic_sources", label: L("Respaldos") })
    if m.favs.DoesExist(c.k) then list.Push({ id: "fav", icon: "ic_star", label: L("Quitar de favoritos") }) else list.Push({ id: "fav", icon: "star_empty", label: L("Agregar a favoritos") })
    tracks = m.video.availableAudioTracks
    if type(tracks) = "roArray" and tracks.Count() > 0 then list.Push({ id: "audio", icon: "ic_audio", label: L("Audio") })
    list.Push({ id: "subs", icon: "ic_subs", label: L("Subtítulos") })
    if Live_CatchInfo(c) <> invalid
        if Live_CatchNow(c) <> invalid then list.Push({ id: "restart", icon: "ic_replay", label: L("Ver desde el principio") })
        list.Push({ id: "past", icon: "ic_replay", label: L("Programas anteriores") })
    end if
    list.Push({ id: "more", icon: "ic_settings", label: L("Opciones") })
    return list
end function

sub Bar_PaintButtons()
    list = Bar_List()
    if m.barIdx > list.Count() - 1 then m.barIdx = list.Count() - 1
    for each id in m.barBtns
        m.barBtns[id].g.visible = false
    end for
    names = Bar_Fits(list)
    x = 80
    for i = 0 to list.Count() - 1
        it = list[i]
        key = it.id + it.icon
        b = m.barBtns[key]
        if b = invalid
            b = Mui_Button(m.barRow, "pkg:/images/" + it.icon + ".png", it.label, 60)
            m.barBtns[key] = b
        end if
        focused = m.barZone = "buttons" and i = m.barIdx
        w = Mui_PaintButton(b, false, focused)
        if names and not focused and it.id <> "more" then w = Bar_Named(b)
        b.g.translation = [x, 948]
        b.g.visible = true
        x = x + w + 14
    end for
end sub

' Names on all buttons when the row has room for them, or only on the focused one.
function Bar_Fits(list as object) as boolean
    total = 0
    for each it in list
        total = total + 108 + Len(it.label) * 12
    end for
    return total < 1760
end function

function Bar_Named(b as object) as integer
    w = 20 + b.s + 12 + b.tw + 22
    Mui_SizeBox(b, w, b.h)
    b.icon.translation = [20, Int((b.h - b.s) / 2)]
    b.label.translation = [20 + b.s + 12, 0]
    b.label.visible = true
    return w
end function

sub Bar_Chips(list as object, x as integer)
    m.barChips.removeChildrenIndex(m.barChips.getChildCount(), 0)
    for each it in list
        color = Mui_Color("raised")
        ink = "0xD1D1D1FF"
        if it.kind = "live"
            color = Mui_Color("liveBg")
            ink = Mui_Color("live")
        end if
        t = Marks_Tag(m.barChips, it.text, color)
        t.g.getChild(1).color = ink
        t.g.translation = [x, 723]
        x = x + t.w + 12
    end for
end sub

sub Watch_Paint()
    if m.mode <> "watch" then return
    c = Watch_BarChan()
    if c = invalid then return
    now = Live_Now()
    m.barRow.visible = m.full and not m.quickOpen
    m.barHint.visible = m.full and not m.quickOpen
    m.quick.visible = m.full and m.quickOpen
    y = 110
    if m.full then y = 0
    if m.full and m.quickOpen then y = -78
    m.body.translation = [0, y]
    m.barPanel.visible = Str_Of(m.prefs.fullBar) = "panel"
    m.barPanel.translation = [40, 620 + y]
    m.barPanel.height = 420 - y
    m.watchGrad.translation = [0, 480 + y]
    m.watchGrad.height = 600 - y

    name = Live_Name(c)
    if Bool_Of(m.prefs.nums, true) and Key_Has(c.k) then name = Plist_Num(Key_At(c.k)).ToStr() + "   " + name
    m.barName.width = 0
    Cjk_Text(m.barName, name)
    w = Int(m.barName.boundingRect().width)
    if w > 800 then w = 800
    m.barName.width = w

    browsing = false
    pr = invalid
    if m.barAt <> invalid
        pr = Live_At(c, m.barAt)
        browsing = pr <> invalid
        if not browsing then m.barAt = invalid
    end if
    if pr = invalid then pr = Live_At(c, now)

    chips = []
    if not browsing or (pr.a <= now and pr.b > now) then chips.Push({ kind: "live", text: L("EN VIVO") })
    if c.k = m.playingKey and m.video.state = "playing"
        vf = Watch_Format(Str_Of(m.video.videoFormat))
        af = Watch_Format(Str_Of(m.video.audioFormat))
        if vf <> "" then chips.Push({ kind: "", text: vf })
        if af <> "" then chips.Push({ kind: "", text: af })
        subs = m.video.availableSubtitleTracks
        if type(subs) = "roArray" and subs.Count() > 0 then chips.Push({ kind: "", text: "CC" })
    end if
    alts = Live_Alts(c)
    if alts.Count() > 1
        idx = 0
        if c.k = m.playingKey then idx = ToInt(m.altIdx, 0)
        chips.Push({ kind: "", text: L("Opción {i} de {n}").Replace("{i}", (idx + 1).ToStr()).Replace("{n}", alts.Count().ToStr()) })
    end if
    Bar_Chips(chips, 252 + w + 20)

    icon = ""
    line = []
    desc = ""
    nx = invalid
    m.barStart.text = ""
    m.barEnd.text = ""
    m.barTrack.visible = pr <> invalid
    m.barFill.visible = pr <> invalid
    if pr = invalid
        if Str_Of(c.g) <> "" then line.Push(Str_Group(Str_Of(c.g)))
        line.Push(L("Este canal no tiene guía."))
        nx = Live_After(c, now)
    else
        line.Push(Str_Of(pr.t))
        when = Live_Span(pr.a, pr.b)
        if browsing then when = Live_DayWord(pr.a) + "  " + when
        line.Push(when)
        if pr.a <= now and pr.b > now then line.Push(Live_Left(pr.b, now))
        if Str_Of(pr.e) <> "" then line.Push(Str_Of(pr.e))
        if Str_Of(pr.c) <> "" then line.Push(Str_Of(pr.c))
        if m.remind.DoesExist(c.k + "|" + pr.a.ToStr()) then line.Push(L("Con recordatorio"))
        desc = Str_Of(pr.d).Replace(Chr(10), " ").Trim()
        m.barStart.text = Live_Clock(pr.a)
        m.barEnd.text = Live_Clock(pr.b)
        span = pr.b - pr.a
        if span < 1 then span = 1
        done = Int(1460 * (now - pr.a) / span)
        if done < 0 then done = 0
        if done > 1460 then done = 1460
        m.barFill.width = done
        nx = Live_After(c, pr.b)
        icon = Str_Of(pr.i)
        art = Live_ArtFor(Str_Of(pr.t), Live_Name(c))
        if art <> invalid and Str_Of(art.p) <> "" then icon = Str_Of(art.p)
    end if
    if icon <> "" and m.artBad.DoesExist(icon) then icon = ""
    Cjk_Text(m.barLine, line.Join("  ·  "))
    Cjk_Text(m.barDesc, desc)
    m.barDesc.width = 1588
    nextLine = ""
    if nx <> invalid and not browsing
        nextLine = L("A continuación") + ":  " + Live_Clock(nx.a) + "  " + Str_Of(nx.t)
        m.barDesc.width = 1040
    end if
    Cjk_Text(m.barNext, nextLine)
    m.barLogo.uri = Str_Of(c.l)
    m.barArt.uri = icon
    m.barArt.visible = icon <> ""
    m.barLogo.visible = icon = ""
    onLine = m.full and m.barZone = "line" and pr <> invalid
    m.barTrackBox.g.visible = onLine
    if onLine then Mui_PaintBox(m.barTrackBox, "0x1A1A1AFF", true)
    m.barClock.text = Fmt_Clock(Live_LocalNow())
    if m.full
        if m.quickOpen then Quick_Paint() else Bar_PaintButtons()
    end if
end sub

function Quick_List() as object
    out = []
    for each k in Live_Recent()
        if Groups_VisibleKey(k) then out.Push(k)
    end for
    return out
end function

' 0 is the TV guide, then the channels.
sub Quick_Paint()
    keys = Quick_List()
    if m.quickIdx > keys.Count() then m.quickIdx = keys.Count()
    if m.quickIdx > 0
        if m.quickIdx - 1 < m.quickTop then m.quickTop = m.quickIdx - 1
        if m.quickIdx - 1 > m.quickTop + 3 then m.quickTop = m.quickIdx - 4
    end if
    Mui_PaintBox(m.quickCards[0], Mui_Pick(m.quickIdx = 0, "focus", "card"), m.quickIdx = 0)
    now = Live_Now()
    for i = 1 to 4
        q = m.quickCards[i]
        at = m.quickTop + i - 1
        q.g.visible = at < keys.Count()
        if q.g.visible
            c = Live_Rec(Key_At(keys[at]))
            q.logo.uri = Str_Of(c.l)
            Cjk_Text(q.name, Live_Name(c))
            pr = Live_At(c, now)
            show = ""
            if pr <> invalid then show = Str_Of(pr.t)
            playing = c.k = m.playingKey
            if playing then show = L("Reproduciendo")
            Cjk_Text(q.show, show)
            focused = m.quickIdx = at + 1
            fill = Mui_Color("card")
            if playing then fill = Mui_Mix(fill, m.accent, 0.14)
            if focused then fill = Mui_Color("focus")
            Mui_PaintBox(q, fill, focused)
        end if
    end for
end sub

function Mui_Pick(on as boolean, a as string, b as string) as string
    if on then return Mui_Color(a)
    return Mui_Color(b)
end function

' Keys while the buttons are on screen.
function Bar_Key(key as string) as boolean
    if key = "options" and m.global.passStar then return false
    if m.quickOpen
        n = Quick_List().Count()
        if key = "left" and m.quickIdx > 0
            m.quickIdx = m.quickIdx - 1
        else if key = "right" and m.quickIdx < n
            m.quickIdx = m.quickIdx + 1
        else if key = "up" or key = "back"
            m.quickOpen = false
        else if key = "OK"
            if m.quickIdx = 0
                Watch_Leave()
            else
                k = Quick_List()[m.quickIdx - 1]
                Watch_HideBar()
                if k <> m.playingKey then Live_PlayKey(k) else Watch_ShowBar()
            end if
            return true
        else if key = "options" or key = "play"
            m.top.event = Live_Options()
            return true
        end if
        Watch_ShowBar()
        return true
    end if
    if key = "up"
        c = Watch_BarChan()
        if c <> invalid and type(Live_Progs(c)) = "roArray" then m.barZone = "line"
        Watch_ShowBar()
        return true
    else if key = "down"
        if m.barZone = "line"
            m.barZone = "buttons"
            m.barAt = invalid
        else
            m.quickOpen = true
            m.quickTop = 0
            m.quickIdx = 0
            keys = Quick_List()
            for i = 0 to keys.Count() - 1
                if keys[i] = m.playingKey then m.quickIdx = i + 1
            end for
            if m.quickIdx = 0 and keys.Count() > 0 then m.quickIdx = 1
        end if
        Watch_ShowBar()
        return true
    else if key = "left" or key = "right"
        if m.barZone = "line"
            Watch_Browse(key = "right")
            return true
        end if
        if key = "left" and m.barIdx > 0 then m.barIdx = m.barIdx - 1
        if key = "right" and m.barIdx < Bar_List().Count() - 1 then m.barIdx = m.barIdx + 1
        Watch_ShowBar()
        return true
    else if key = "OK"
        if m.barZone = "line"
            if Watch_RemindKey() then return true
            if Watch_ReplayKey() then return true
            Watch_ShowBar()
            return true
        end if
        Bar_Do(Bar_List()[m.barIdx].id)
        return true
    else if key = "back"
        Watch_HideBar()
        return true
    end if
    ' The other buttons of the remote work as without the bar.
    m.full = false
    done = Watch_Key(key)
    return done
end function

sub Bar_Do(id as string)
    c = Watch_BarChan()
    if id = "guide"
        m.tab = "guide"
        m.nRows = m.gridRows
        Watch_Leave()
    else if id = "channels"
        Overlay_Show()
    else if id = "backups" and c <> invalid
        items = []
        alts = Live_Alts(c)
        for i = 0 to alts.Count() - 1
            label = Str_Shown(Str_Of(alts[i].n), true)
            if label = "" then label = L("Opción {i} de {n}").Replace("{i}", (i + 1).ToStr()).Replace("{n}", alts.Count().ToStr())
            items.Push({ id: i.ToStr(), label: label, checked: i = ToInt(m.altIdx, 0) })
        end for
        m.top.event = { action: "backups", items: items, focus: ToInt(m.altIdx, 0) }
    else if id = "fav" and c <> invalid
        m.top.command = { action: "fav", key: c.k }
        Watch_ShowBar()
    else
        ev = Live_Options()
        if id <> "more" then ev.go = id
        m.top.event = ev
    end if
end sub

sub Bar_Backup(idx as integer)
    c = Live_PlayingChan()
    if m.mode <> "watch" or c = invalid then return
    m.zapTimer.control = "stop"
    m.altFails = 0
    m.reconnects = 0
    m.watchMsg.text = ""
    Live_PlayAlt(c, idx)
    Watch_ShowBar()
end sub

' The card beside the channel list: the program of the highlighted channel.
sub Overlay_Card()
    if m.ovCard = invalid
        k = { g: m.overlay.createChild("Group") }
        bg = Bar_Poster(k.g, "pkg:/images/sheet.9.png", 600, 30, 495, 560)
        bg.blendColor = "0x0D0D0DEB"
        k.artBg = Bar_Poster(k.g, "pkg:/images/card.9.png", 624, 54, 105, 158)
        k.artBg.blendColor = Mui_Color("raised")
        k.logo = Bar_Poster(k.g, "", 632, 98, 89, 70)
        k.art = Bar_Poster(k.g, "", 624, 54, 105, 158)
        k.art.loadDisplayMode = "scaleToZoom"
        k.chan = Bar_Label(k.g, 747, 50, 17, true, "dim")
        k.chan.width = 324
        k.title = Bar_Label(k.g, 747, 88, 27, true, "text")
        k.title.width = 324
        k.title.height = 72
        k.title.wrap = true
        k.title.maxLines = 2
        k.title.vertAlign = "top"
        k.when = Bar_Label(k.g, 747, 172, 20, false, "text")
        k.when.width = 324
        k.track = k.g.createChild("Rectangle")
        k.track.translation = [624, 228]
        k.track.width = 447
        k.track.height = 5
        k.track.color = Mui_Color("track")
        k.fill = k.g.createChild("Rectangle")
        k.fill.translation = [624, 228]
        k.fill.height = 5
        k.fill.color = m.accent
        k.desc = Bar_Label(k.g, 624, 248, 20, false, "dim")
        k.desc.width = 447
        k.desc.height = 176
        k.desc.wrap = true
        k.desc.maxLines = 6
        k.desc.vertAlign = "top"
        ln = k.g.createChild("Rectangle")
        ln.translation = [624, 440]
        ln.width = 447
        ln.height = 2
        ln.color = Mui_Color("line")
        k.next = []
        for i = 0 to 1
            t = Bar_Label(k.g, 624, 456 + i * 54, 20, false, "dim")
            t.width = 120
            n = Bar_Label(k.g, 750, 456 + i * 54, 20, false, "text")
            n.width = 321
            k.next.Push({ t: t, n: n })
        end for
        m.ovCard = k
    end if
    k = m.ovCard
    c = Live_Chan(m.ovSel)
    k.g.visible = c <> invalid and m.zone <> "groups"
    if c = invalid then return
    now = Live_Now()
    pr = Live_At(c, now)
    has = pr <> invalid
    k.track.visible = has
    k.fill.visible = has
    icon = ""
    if has
        Cjk_Text(k.chan, UCase(Live_Name(c)))
        Cjk_Text(k.title, Str_Of(pr.t))
        k.when.text = Live_Span(pr.a, pr.b)
        Cjk_Text(k.desc, Str_Of(pr.d))
        span = pr.b - pr.a
        if span < 1 then span = 1
        k.fill.width = Int(447 * (now - pr.a) / span)
        icon = Str_Of(pr.i)
        art = Live_ArtFor(Str_Of(pr.t), Live_Name(c))
        if art <> invalid and Str_Of(art.p) <> "" then icon = Str_Of(art.p)
    else
        Cjk_Text(k.chan, UCase(Str_Group(Str_Of(c.g))))
        Cjk_Text(k.title, Live_Name(c))
        k.when.text = ""
        Cjk_Text(k.desc, L("Este canal no tiene guía."))
    end if
    if icon <> "" and m.artBad.DoesExist(icon) then icon = ""
    k.logo.uri = Str_Of(c.l)
    k.logo.visible = icon = ""
    k.art.uri = icon
    k.art.visible = icon <> ""
    at = now
    if has then at = pr.b
    for i = 0 to 1
        nx = Live_After(c, at)
        k.next[i].t.text = ""
        nextName = ""
        if nx <> invalid
            k.next[i].t.text = Live_Clock(nx.a)
            nextName = Str_Of(nx.t)
            at = nx.b
        end if
        Cjk_Text(k.next[i].n, nextName)
    end for
end sub
