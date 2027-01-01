' Search inside Live TV: opened from the top of the groups or from the * menu.
' LiveSearchTask does the work; this only shows the results.

function LiveSearch_Label(parent as object, x as integer, y as integer, w as integer, h as integer, size as integer, bold as boolean) as object
    lb = parent.createChild("Label")
    lb.translation = [x, y]
    lb.width = w
    lb.height = h
    lb.vertAlign = "center"
    lb.maxLines = 1
    Iptv_SetFont(lb, size, bold)
    return lb
end function

sub LiveSearch_Build()
    s = { hits: [], sel: 0, first: 0, n: 7, query: "", slots: [], done: true }
    g = m.top.createChild("Group")
    s.g = g
    bg = g.createChild("Rectangle")
    bg.width = 1920
    bg.height = 1080
    bg.color = "0x0B0B0EFF"
    title = LiveSearch_Label(g, 112, 56, 640, 56, 38, true)
    title.text = L("Buscar canales y programas")
    s.note = LiveSearch_Label(g, 1220, 56, 604, 56, 25, false)
    s.note.horizAlign = "right"
    s.note.color = "0x9A9AAAFF"
    s.kb = g.createChild("MiniKeyboard")
    if s.kb = invalid then s.kb = g.createChild("Keyboard")
    s.kb.translation = [96, 150]
    if s.kb.hasField("textEditBox") and s.kb.textEditBox <> invalid then s.kb.textEditBox.maxTextLength = 100
    s.kb.observeField("text", "onLiveSearchText")
    s.list = g.createChild("Group")
    s.list.translation = [760, 150]
    s.list.focusable = true
    for i = 0 to s.n - 1
        row = s.list.createChild("Group")
        row.translation = [0, i * 126]
        slot = { g: row, bg: row.createChild("Poster"), logo: row.createChild("Poster"), bell: row.createChild("Poster") }
        slot.bg.uri = "pkg:/images/card.9.png"
        slot.bg.width = 1064
        slot.bg.height = 116
        slot.logo.translation = [24, 24]
        slot.logo.width = 120
        slot.logo.height = 68
        slot.logo.loadWidth = 240
        slot.logo.loadHeight = 136
        slot.logo.loadDisplayMode = "scaleToFit"
        slot.bell.uri = "pkg:/images/ic_bell.png"
        slot.bell.translation = [1016, 20]
        slot.bell.width = 24
        slot.bell.height = 24
        slot.title = LiveSearch_Label(row, 168, 14, 830, 46, 29, true)
        slot.line = LiveSearch_Label(row, 168, 60, 870, 40, 24, false)
        slot.short = LiveSearch_Label(row, 24, 24, 120, 68, 32, true)
        slot.short.horizAlign = "center"
        slot.short.color = "0x8E8E9CFF"
        slot.tags = Marks_Tags(row)
        s.slots.Push(slot)
    end for
    s.status = g.createChild("Label")
    s.status.translation = [800, 420]
    s.status.width = 984
    s.status.horizAlign = "center"
    s.status.wrap = true
    s.status.color = "0x9A9AAAFF"
    Iptv_SetFont(s.status, 28, false)
    s.timer = g.createChild("Timer")
    s.timer.duration = 0.8
    s.timer.observeField("fire", "onLiveSearchTimer")
    m.ls = s
end sub

function LiveSearch_Group() as object
    return { id: "search", label: L("Buscar canales y programas"), count: 0 }
end function

sub LiveSearch_Open()
    if not m.loaded or m.zone = "search" then return
    if m.ls = invalid then LiveSearch_Build()
    m.previewTimer.control = "stop"
    if m.mode = "watch" then Overlay_Hide() else Live_StopVideo()
    m.groupPanel.visible = false
    m.gridBody.translation = [0, 0]
    m.caps.visible = false
    m.zone = "search"
    m.ls.g.visible = true
    m.ls.onList = false
    m.top.event = { action: "panel", on: true }
    LiveSearch_Paint()
    LiveSearch_Focus()
end sub

sub LiveSearch_Stop()
    m.ls.timer.control = "stop"
    if m.ls.task = invalid then return
    m.ls.task.unobserveField("result")
    m.ls.task.control = "STOP"
    m.ls.task = invalid
    m.ls.done = true
end sub

' leave: going on to another part of Live TV, so not back to what was open before
sub LiveSearch_Close(leave = false as boolean)
    if m.zone <> "search" then return
    LiveSearch_Stop()
    m.ls.g.visible = false
    m.zone = "grid"
    m.top.event = { action: "panel", on: false, leave: leave }
    if not m.top.active then return
    m.top.setFocus(true)
    if leave then return
    if m.mode = "watch"
        Watch_ShowBar()
    else
        Tabs_Show()
        Live_Render()
        Live_SchedulePreview()
    end if
end sub

sub LiveSearch_Focus()
    if m.ls.onList then m.ls.list.setFocus(true) else m.ls.kb.setFocus(true)
end sub

sub onLiveSearchText()
    LiveSearch_Stop()
    if Len(m.ls.kb.text.Trim()) < 2
        m.ls.query = ""
        m.ls.hits = []
        LiveSearch_Paint()
        return
    end if
    m.ls.timer.control = "start"
end sub

sub onLiveSearchTimer()
    s = m.ls
    q = s.kb.text.Trim()
    if m.zone <> "search" or Len(q) < 2 then return
    LiveSearch_Stop()
    s.query = q
    s.hits = []
    s.sel = 0
    s.first = 0
    s.done = false
    s.task = CreateObject("roSGNode", "LiveSearchTask")
    s.task.params = { query: q }
    s.task.observeField("result", "onLiveSearchResult")
    s.task.control = "RUN"
    LiveSearch_Paint()
end sub

sub onLiveSearchResult(event as object)
    s = m.ls
    task = event.getRoSGNode()
    if s.task = invalid or not task.isSameNode(s.task) then return
    r = task.result
    keep = ""
    if s.sel < s.hits.Count() then keep = s.hits[s.sel].k
    s.hits = r.names
    s.hits.Append(r.programs)
    s.done = r.done
    s.sel = 0
    for i = 0 to s.hits.Count() - 1
        if s.hits[i].k = keep then s.sel = i
    end for
    if s.done then s.task = invalid
    LiveSearch_Paint()
end sub

sub LiveSearch_Paint()
    s = m.ls
    now = Live_Now()
    if s.hits.Count() = 0 and s.onList
        s.onList = false
        LiveSearch_Focus()
    end if
    if s.sel < s.first then s.first = s.sel
    if s.sel > s.first + s.n - 1 then s.first = s.sel - s.n + 1
    s.note.text = ""
    Cjk_Text(s.status, "")
    if s.query = ""
        Cjk_Text(s.status, L("Escribe el nombre de un canal o de un programa. También busca en la guía de las próximas 24 horas."))
    else if not s.done
        if s.hits.Count() = 0 then Cjk_Text(s.status, L("Buscando ") + Chr(34) + s.query + Chr(34) + "...") else s.note.text = L("Buscando en la guía...")
    else if s.hits.Count() = 0
        Cjk_Text(s.status, L("Sin resultados para ") + Chr(34) + s.query + Chr(34) + ".")
    end if
    for i = 0 to s.n - 1
        slot = s.slots[i]
        at = s.first + i
        slot.g.visible = at < s.hits.Count()
        if slot.g.visible then LiveSearch_Row(slot, s.hits[at], s.onList and at = s.sel, now)
    end for
end sub

' "US: Fox News HD" is "FN", for a channel without a logo
function LiveSearch_Initials(name as string) as string
    out = ""
    for each sep in [":", "|"]
        parts = name.Split(sep)
        name = parts[parts.Count() - 1]
    end for
    for each w in name.Replace("-", " ").Replace("_", " ").Split(" ")
        if Len(out) < 2 and CreateObject("roRegex", "^[0-9A-Za-z]|^[^\x00-\x7f]", "").IsMatch(w) then out = out + UCase(Left(w, 1))
    end for
    return out
end function

sub LiveSearch_Row(slot as object, c as object, on as boolean, now as integer)
    logo = Str_Of(c.l)
    if logo = "" and Key_Has(c.k) then logo = Str_Of(Live_Rec(Key_At(c.k)).l)
    slot.logo.uri = logo
    initials = ""
    if logo = "" then initials = LiveSearch_Initials(c.n)
    Cjk_Text(slot.short, initials)
    show = c.show
    onNow = show <> invalid and show.a <= now and show.b > now
    live = false
    isNew = false
    slot.bell.visible = false
    if show <> invalid
        live = onNow or show.live
        isNew = show.isNew
        slot.bell.visible = m.remind.DoesExist(c.k + "|" + show.a.ToStr())
    end if
    if c.byShow = true
        Cjk_Text(slot.title, show.t)
        if onNow then Cjk_Text(slot.line, c.n + "  ·  " + L("Ahora") + "  ·  " + Live_Left(show.b, now)) else Cjk_Text(slot.line, c.n + "  ·  " + Live_DayWord(show.a) + "  " + Live_Span(show.a, show.b))
    else
        Cjk_Text(slot.title, c.n)
        if onNow then Cjk_Text(slot.line, L("Ahora") + ": " + show.t) else Cjk_Text(slot.line, Str_Of(c.g))
    end if
    room = Marks_Place(slot.tags, live, isNew, 168, 24)
    slot.title.translation = [168 + room, 14]
    slot.title.width = 830 - room
    if on
        slot.bg.blendColor = "0xF2F2F7FF"
        slot.title.color = "0x111114FF"
        slot.line.color = "0x3A3A44FF"
        slot.bell.blendColor = "0x111114FF"
    else
        slot.bg.blendColor = "0x1A1A21FF"
        slot.title.color = "0xFFFFFFFF"
        slot.line.color = "0xA9A9B8FF"
        slot.bell.blendColor = "0xFFC94DFF"
    end if
end sub

function LiveSearch_Key(key as string) as boolean
    s = m.ls
    if key = "back"
        LiveSearch_Close()
        return true
    end if
    if not s.kb.isInFocusChain() and not s.list.isInFocusChain()
        LiveSearch_Focus()
        return true
    end if
    if not s.onList
        if key = "right" and s.hits.Count() > 0
            s.onList = true
            LiveSearch_Focus()
            LiveSearch_Paint()
        end if
        return true
    end if
    last = s.hits.Count() - 1
    if key = "left"
        s.onList = false
        LiveSearch_Focus()
    else if key = "up"
        s.sel = s.sel - 1
    else if key = "down"
        s.sel = s.sel + 1
    else if key = "rewind"
        s.sel = s.sel - s.n
    else if key = "fastforward"
        s.sel = s.sel + s.n
    else if key = "OK" or key = "play"
        LiveSearch_Pick(s.hits[s.sel])
        return true
    end if
    if s.sel > last then s.sel = last
    if s.sel < 0 then s.sel = 0
    LiveSearch_Paint()
    return true
end function

sub LiveSearch_Pick(c as object)
    if c.byShow = true and c.show.a > Live_Now()
        LiveSearch_Find(c.k, c.show.a)
    else
        LiveSearch_Close(true)
        Live_PlayKey(c.k)
    end if
end sub

' Goes to a program in the guide, where OK offers its reminder
sub LiveSearch_Find(key as string, at as integer)
    if not m.loaded
        m.pendingFind = { key: key, at: at }
        if not m.loading then Live_Load(false)
        return
    end if
    LiveSearch_Close(true)
    if m.mode = "watch" then Watch_Leave()
    if not Key_Has(key) then return
    vp = LiveSearch_Pos(Key_At(key))
    if vp < 0 and (m.viewBuild <> invalid or m.groupIdx <> Groups_Find("all"))
        if m.groupIdx <> Groups_Find("all")
            m.groupIdx = Groups_Find("all")
            Live_ApplyGroup(false)
        end if
        if m.viewBuild <> invalid then m.liveViewRequest = { kind: "find", key: key, at: at }
        return
    end if
    if vp < 0 then return
    m.zone = "grid"
    m.tab = "guide"
    m.nRows = m.gridRows
    Tabs_Show()
    m.sel = vp
    Live_ClampTop()
    m.winStart = at - (at mod 1800)
    m.focusT = at
    Live_AskGuide()
    Live_Render()
    Live_SchedulePreview()
end sub

function LiveSearch_Pos(idx as integer) as integer
    return LiveView_Pos(idx)
end function

function LiveSearch_Pending() as boolean
    if m.pendingFind = invalid then return false
    f = m.pendingFind
    m.pendingFind = invalid
    LiveSearch_Find(f.key, f.at)
    return true
end function
