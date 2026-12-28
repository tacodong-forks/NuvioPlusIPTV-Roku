' NuTube's pages: start, search, channel and playlist. Each page is a small
' record in m.pages; Back returns to the one before.
sub init()
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.chips = m.top.findNode("chips")
    m.rows = m.top.findNode("rows")
    m.status = m.top.findNode("status")
    m.title.font.size = 38
    m.note.font.size = 24
    m.status.font.size = 30
    m.rows.rowLabelFont.size = 30
    m.note.text = L("* Opciones")
    m.rows.observeField("rowItemSelected", "onSelected")
    m.rows.observeField("rowItemFocused", "onFocused")
    m.zone = "chips"
    m.newest = { at: 0, ids: "", items: [] }
    m.pages = []
    m.limit = 400
    m.depth = 6
    if App_Lite()
        m.limit = 160
        m.depth = 3
    end if
end sub

function NuS_Page() as dynamic
    return m.pages.Peek()
end function

' The commands of the main scene.
function NuS_Do(c as object) as dynamic
    if c.act = "home"
        if m.pages.Count() = 0
            NuS_Push({ kind: "home", id: "", tab: "" })
        else if NuS_Page().kind = "home"
            NuS_Home()
        end if
    else if c.act = "search"
        NuSt_AddSearch(c.query)
        ' A new search replaces the one on screen.
        if NuS_Page() <> invalid and NuS_Page().kind = "search" then m.pages.Pop()
        NuS_Push({ kind: "search", id: "", query: c.query, tab: "all" })
    else if c.act = "channel" or c.act = "playlist"
        page = NuS_Page()
        if page <> invalid and page.kind = c.act and page.id = c.id then return invalid
        NuS_Push({ kind: c.act, id: c.id, title: Str_Of(c.title), pic: Str_Of(c.pic), tab: "videos" })
    else if c.act = "played" or c.act = "changed"
        ' History or followed channels may be different now.
        if NuS_Page() <> invalid and NuS_Page().kind = "home" then NuS_Home() else NuS_Chips()
    end if
    return invalid
end function

sub NuS_Push(page as object)
    page.items = []
    page.seen = {}
    page.more = ""
    page.from = ""
    page.focus = [0, 0]
    page.chip = 0
    page.message = ""
    old = NuS_Page()
    if old <> invalid
        old.focus = m.rows.rowItemFocused
        old.zone = m.zone
        if old.kind <> "home" then old.content = m.rows.content
    end if
    m.pages.Push(page)
    ' Every page keeps its cards: forget the oldest ones, but not the start page.
    if m.pages.Count() > m.depth then m.pages.Delete(1)
    m.zone = "chips"
    if page.kind = "home"
        NuS_Home()
    else
        NuS_Load()
    end if
end sub

function NuS_Back() as boolean
    if m.pages.Count() < 2 then return false
    NuS_StopTask()
    m.pages.Pop()
    page = NuS_Page()
    m.zone = Str_Of(page.zone)
    if page.kind = "home"
        NuS_Home()
        return true
    end if
    ' Its loading was stopped when another page opened.
    if page.items.Count() = 0
        NuS_Load()
        return true
    end if
    NuS_Layout(false)
    m.rows.content = page.content
    page.content = invalid
    if type(page.focus) = "roArray" and page.focus.Count() > 1 then m.rows.jumpToRowItem = page.focus
    NuS_Chips()
    NuS_Status()
    NuS_Focus()
    return true
end function

sub NuS_StopTask()
    if m.task = invalid then return
    ' So that the next page can be asked for again later.
    if m.asking <> invalid then m.asking.more = m.asking.pending
    m.asking = invalid
    m.task.unobserveField("result")
    m.task.control = "STOP"
    m.task = invalid
end sub

sub NuS_Ask(params as object)
    NuS_StopTask()
    m.task = CreateObject("roSGNode", "NuTubeTask")
    m.task.params = params
    m.task.observeField("result", "onResult")
    m.task.control = "RUN"
end sub

sub NuS_Load()
    page = NuS_Page()
    page.items = []
    page.seen = {}
    page.more = ""
    page.message = L("Cargando...")
    NuS_Layout(false)
    m.rows.content = CreateObject("roSGNode", "ContentNode")
    NuS_Chips()
    NuS_Status()
    NuS_Ask({ kind: page.kind, id: page.id, query: page.query, tab: page.tab })
    NuS_Focus()
end sub

sub onResult(event as object)
    m.global.setField("uiAct", "NuTubeScreen.onResult")
    task = event.getRoSGNode()
    if m.task = invalid or not task.isSameNode(m.task) then return
    r = event.getData()
    m.task = invalid
    m.asking = invalid
    if r.kind = "newest"
        m.newest.items = r.items
        m.newest.at = CreateObject("roDateTime").AsSeconds()
        if NuS_Page().kind = "home" then NuS_Home()
        return
    end if
    page = NuS_Page()
    if r.error <> "" and page.items.Count() > 0
        m.top.event = { action: "toast", text: r.error }
        return
    end if
    page.more = Str_Of(r.more)
    page.from = Str_Of(r.from)
    if r.head <> invalid
        if r.head.t <> "" then page.title = r.head.t
        if r.head.p <> "" then page.pic = r.head.p
        page.about = r.head.n
    end if
    NuS_Append(page, r.items)
    page.message = r.error
    if page.items.Count() = 0
        ' A page can hold only things NuTube leaves out, such as Shorts.
        if r.error = "" then page.message = L("No se encontró nada.")
    end if
    NuS_Chips()
    NuS_Status()
    if m.zone = "chips" and r.kind <> "more" and page.items.Count() > 0 and m.top.isInFocusChain()
        m.zone = "rows"
        NuS_Focus()
    end if
end sub

' Adds cards in rows of four, filling the last one first.
sub NuS_Append(page as object, items as object)
    root = m.rows.content
    row = root.getChild(root.getChildCount() - 1)
    for each it in items
        if page.items.Count() >= m.limit
            page.more = ""
            exit for
        end if
        if not page.seen.DoesExist(it.kind + it.id)
            page.seen[it.kind + it.id] = true
            page.items.Push(it)
            if row = invalid or row.getChildCount() >= 4 then row = root.createChild("ContentNode")
            NuS_Card(row, it)
        end if
    end for
end sub

sub NuS_Card(row as object, it as object)
    c = row.createChild("ContentNode")
    c.addFields({ nu: it })
end sub

' The start page: what was watched, the followed channels and their new videos.
sub NuS_Home()
    page = NuS_Page()
    keep = m.rows.rowItemFocused
    if page.zone <> invalid
        keep = page.focus
        page.zone = invalid
    end if
    root = CreateObject("roSGNode", "ContentNode")
    seen = []
    for each h in NuSt_VisibleHistory()
        if seen.Count() < 20 and Str_Of(h.id) <> ""
            h.kind = "video"
            h.p = Nu_Thumb(h.id)
            h.n = ""
            seen.Push(h)
        end if
    end for
    NuS_HomeRow(root, L("Vistos recientemente"), seen)
    ids = []
    channels = []
    for each c in NuSt_List("Channels")
        ids.Push(c.id)
        channels.Push({ kind: "channel", id: c.id, t: Str_Of(c.t), p: Str_Of(c.p), c: "", n: "", l: "", live: false })
    end for
    if m.newest.ids <> ids.Join(",")
        m.newest = { at: 0, ids: ids.Join(","), items: [] }
    end if
    NuS_HomeRow(root, L("Videos nuevos de tus canales"), m.newest.items)
    NuS_HomeRow(root, L("Canales que sigues"), channels)
    NuS_Layout(true)
    m.rows.content = root
    page.message = ""
    if root.getChildCount() = 0
        page.message = L("Elige Buscar para encontrar videos, canales y listas. Los canales que sigas y lo que veas aparecerán aquí, sin iniciar sesión.")
        m.zone = "chips"
    else if type(keep) = "roArray" and keep.Count() > 1 and keep[0] >= 0 and keep[0] < root.getChildCount()
        m.rows.jumpToRowItem = keep
    end if
    NuS_Chips()
    NuS_Status()
    if m.top.isInFocusChain() then NuS_Focus()
    ' Their feeds are read again after half an hour at the earliest.
    now = CreateObject("roDateTime").AsSeconds()
    if ids.Count() > 0 and now - m.newest.at > 1800 and m.task = invalid
        m.newest.at = now
        while ids.Count() > 20
            ids.Pop()
        end while
        NuS_Ask({ kind: "newest", ids: ids })
    end if
end sub

sub NuS_HomeRow(root as object, title as string, items as object)
    if items.Count() = 0 then return
    row = root.createChild("ContentNode")
    row.title = title
    for each it in items
        NuS_Card(row, it)
    end for
end sub

sub NuS_Layout(home as boolean)
    if m.isHome <> invalid and m.isHome = home then return
    m.isHome = home
    m.rows.content = invalid
    if home
        m.rows.itemSize = [1720, 400]
        m.rows.showRowLabel = [true]
        m.rows.rowFocusAnimationStyle = "fixedFocus"
    else
        m.rows.itemSize = [1720, 345]
        m.rows.showRowLabel = [false]
        m.rows.rowFocusAnimationStyle = "floatingFocus"
    end if
end sub

sub NuS_Status()
    page = NuS_Page()
    m.status.visible = page.items.Count() = 0 and page.message <> ""
    m.status.text = Str_Glyphs(page.message)
end sub

' ---- The buttons at the top ----

function NuS_ChipList(page as object) as object
    out = []
    if page.kind = "home"
        out.Push({ id: "search", t: L("Buscar") })
        for each q in NuSt_List("Searches")
            if IsStr(q) and out.Count() < 7 then out.Push({ id: "q:" + q, t: q })
        end for
    else if page.kind = "search"
        out.Push({ id: "search", t: L("Buscar") })
        for each c in [["all", L("Todos")], ["videos", L("Videos")], ["channels", L("Canales")], ["playlists", L("Listas de reproducción")], ["live", L("En vivo")]]
            out.Push({ id: "t:" + c[0], t: c[1], on: page.tab = c[0] })
        end for
    else if page.kind = "channel"
        text = L("Seguir en este Roku")
        if NuSt_Follows(page.id) then text = L("Dejar de seguir")
        out.Push({ id: "follow", t: text })
        for each c in [["videos", L("Videos")], ["live", L("En vivo")], ["playlists", L("Listas de reproducción")]]
            out.Push({ id: "t:" + c[0], t: c[1], on: page.tab = c[0] })
        end for
    else
        out.Push({ id: "playall", t: L("Reproducir todo") })
    end if
    return out
end function

sub NuS_Chips()
    page = NuS_Page()
    if page = invalid then return
    text = "NuTube"
    if page.kind = "search"
        text = Chr(34) + page.query + Chr(34)
    else if page.kind <> "home"
        text = Str_Of(page.title)
        if Str_Of(page.about) <> "" then text = text + "  ·  " + page.about
    end if
    m.title.text = Str_Glyphs(text)
    list = NuS_ChipList(page)
    m.chips.removeChildrenIndex(m.chips.getChildCount(), 0)
    m.chipList = []
    x = 0
    for each c in list
        g = m.chips.createChild("Group")
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/pill.9.png"
        bg.height = 60
        lb = g.createChild("Label")
        lb.font = "font:SmallBoldSystemFont"
        lb.font.size = 26
        lb.height = 60
        lb.vertAlign = "center"
        lb.text = Str_Glyphs(c.t)
        w = lb.boundingRect().width
        if w > 340 then w = 340
        lb.width = w + 4
        lb.maxLines = 1
        lb.translation = [30, 0]
        bg.width = w + 64
        ' Searches that don't fit are left out.
        if x + w + 64 > 1690
            m.chips.removeChild(g)
            exit for
        end if
        g.translation = [x, 0]
        x = x + w + 78
        c.bg = bg
        c.lb = lb
        m.chipList.Push(c)
    end for
    NuS_PaintChips()
end sub

sub NuS_PaintChips()
    page = NuS_Page()
    if page = invalid or m.chipList = invalid then return
    if page.chip > m.chipList.Count() - 1 then page.chip = 0
    here = m.zone = "chips" and m.top.isInFocusChain()
    for i = 0 to m.chipList.Count() - 1
        c = m.chipList[i]
        if here and i = page.chip
            c.bg.blendColor = "0xFFFFFFFF"
            c.lb.color = "0x0C0C0FFF"
        else if c.on = true
            c.bg.blendColor = "0x3A3A46FF"
            c.lb.color = "0xFFFFFFFF"
        else
            c.bg.blendColor = "0x1C1C22FF"
            c.lb.color = "0xC9C9D6FF"
        end if
    end for
end sub

sub NuS_ChipPressed()
    page = NuS_Page()
    if m.chipList.Count() = 0 then return
    c = m.chipList[page.chip]
    kind = Left(c.id, 2)
    if c.id = "search"
        m.top.event = { action: "search", text: Str_Of(page.query) }
    else if kind = "q:"
        NuS_Do({ act: "search", query: Mid(c.id, 3) })
    else if kind = "t:"
        page.tab = Mid(c.id, 3)
        NuS_Load()
    else if c.id = "follow"
        m.top.event = { action: "follow", id: page.id, title: Str_Of(page.title), pic: Str_Of(page.pic) }
    else if c.id = "playall"
        for i = 0 to page.items.Count() - 1
            if page.items[i].kind = "video"
                NuS_Play(i)
                exit for
            end if
        end for
    end if
end sub

' ---- The cards ----

sub NuS_Play(index as integer)
    page = NuS_Page()
    line = []
    ' A playlist goes on by itself.
    if page.kind = "playlist"
        for i = index + 1 to page.items.Count() - 1
            if page.items[i].kind = "video" then line.Push(page.items[i])
        end for
    end if
    m.top.event = { action: "play", item: page.items[index], queue: line }
end sub

function NuS_Focused() as dynamic
    at = m.rows.rowItemFocused
    if type(at) <> "roArray" or at.Count() < 2 or m.rows.content = invalid then return invalid
    row = m.rows.content.getChild(at[0])
    if row = invalid then return invalid
    card = row.getChild(at[1])
    if card = invalid then return invalid
    return card.nu
end function

sub onSelected()
    m.global.setField("uiAct", "NuTubeScreen.onSelected")
    at = m.rows.rowItemSelected
    row = m.rows.content.getChild(at[0])
    if row = invalid then return
    card = row.getChild(at[1])
    if card = invalid then return
    it = card.nu
    if it.kind <> "video"
        NuS_Do({ act: it.kind, id: it.id, title: it.t, pic: it.p })
    else if NuS_Page().kind = "playlist"
        NuS_Play(at[0] * 4 + at[1])
    else
        m.top.event = { action: "play", item: it, queue: [] }
    end if
end sub

sub onFocused()
    page = NuS_Page()
    if page = invalid or page.kind = "home" or page.more = "" or m.task <> invalid then return
    at = m.rows.rowItemFocused
    if type(at) <> "roArray" or at.Count() < 2 then return
    if at[0] < m.rows.content.getChildCount() - 3 then return
    NuS_Ask({ kind: "more", from: page.from, token: page.more })
    page.pending = page.more
    page.more = ""
    m.asking = page
end sub

function NuS_Focus(unused = invalid as dynamic) as dynamic
    has = m.rows.content <> invalid and m.rows.content.getChildCount() > 0
    if m.zone = "rows" and has
        m.rows.setFocus(true)
    else
        m.zone = "chips"
        m.rows.setFocus(false)
        m.top.setFocus(true)
    end if
    NuS_PaintChips()
    return invalid
end function

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NuTubeScreen.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    page = NuS_Page()
    if page = invalid then return false
    if key = "back"
        if m.zone = "rows" and page.kind = "home"
            m.zone = "chips"
            NuS_Focus()
        else if not NuS_Back()
            NuS_Leave()
        end if
        return true
    end if
    if key = "options"
        ev = { action: "options", kind: page.kind }
        if m.zone = "rows" then ev.item = NuS_Focused()
        m.top.event = ev
        return true
    end if
    if m.zone = "rows"
        if key = "up"
            m.zone = "chips"
            NuS_Focus()
            return true
        else if key = "left"
            NuS_Leave()
            return true
        else if key = "play"
            it = NuS_Focused()
            if it <> invalid and it.kind = "video" then m.top.event = { action: "play", item: it, queue: [] }
            return true
        end if
        return key = "right" or key = "down"
    end if
    if key = "left"
        if page.chip = 0
            NuS_Leave()
        else
            page.chip = page.chip - 1
            NuS_PaintChips()
        end if
    else if key = "right"
        if page.chip < m.chipList.Count() - 1 then page.chip = page.chip + 1
        NuS_PaintChips()
    else if key = "down"
        m.zone = "rows"
        NuS_Focus()
    else if key = "OK"
        NuS_ChipPressed()
    else
        return false
    end if
    return true
end function

sub NuS_Leave()
    m.top.event = { action: "nav" }
    NuS_PaintChips()
end sub
