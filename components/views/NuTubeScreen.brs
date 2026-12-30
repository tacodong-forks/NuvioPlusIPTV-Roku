' NuTube's pages: the tabs of the start page, search, channel and playlist. Each
' page is a small record in m.pages; Back returns to the one before.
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
    m.headFont = m.rows.rowLabelFont
    m.headHan = false
    m.pid = Str_Of(St_ActiveProfile().id)
    m.zone = "chips"
    m.newest = { at: 0, ids: "", items: [] }
    m.logo = m.top.findNode("logo")
    m.find = m.top.findNode("find")
    m.find.observeField("event", "onFind")
    m.tabs = {}
    m.blocked = NuSt_List("Blocked")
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
            NuS_Push({ kind: "home", id: "", tab: "home" })
        else if NuS_Page().kind = "home"
            NuS_Tab(false)
        end if
    else if c.act = "search"
        NuSt_AddSearch(c.query)
        ' A new search replaces the one on screen.
        if NuS_Page() <> invalid and NuS_Page().kind = "search" then m.pages.Pop()
        NuS_Push({ kind: "search", id: "", query: c.query, tab: "all" })
    else if c.act = "channel" or c.act = "playlist"
        page = NuS_Page()
        if page <> invalid and page.kind = c.act and page.id = c.id then return invalid
        NuS_Push({ kind: c.act, id: c.id, title: Str_Of(c.title), pic: Str_Of(c.pic), tab: "videos", own: c.own = true })
    else if c.act = "played" or c.act = "changed"
        ' History or followed channels may be different now.
        m.blocked = NuSt_List("Blocked")
        if NuS_Page() <> invalid and NuS_Page().kind = "home" then NuS_Home() else NuS_Chips()
    else if c.act = "account"
        ' Signed in or out: the tabs are someone else's now.
        m.acc = invalid
        m.tabs = {}
        while m.pages.Count() > 1
            m.pages.Pop()
        end while
        if m.pages.Count() = 0 then return invalid
        m.zone = "chips"
        NuS_Page().chip = 0
        NuS_Tab(true)
    else if c.act = "where"
        page = NuS_Page()
        if page <> invalid then return m.pages.Count().ToStr() + page.kind + Str_Of(page.id) + Str_Of(page.query) + "/" + Str_Of(page.tab)
    else if c.act = "subs"
        NuS_Chips()
    else if c.act = "gone"
        ' A card YouTube was told about, or a deleted playlist.
        for each name in m.tabs
            saved = m.tabs[name]
            saved.items = Nu_Without(saved.items, c.id)
            for each s in saved.shelves
                s.items = Nu_Without(s.items, c.id)
            end for
        end for
        if NuS_Page() <> invalid and NuS_Page().kind = "home" then NuS_Home()
    else if c.act = "acted"
        ' A subscription or a playlist changed.
        m.tabs.Delete("subscriptions")
        m.tabs.Delete("playlists")
        NuS_Chips()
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
    page.tries = 0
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
        NuS_Tab(false)
    else
        NuS_Load()
    end if
end sub

' ---- The account ----

' The profile this screen was made for, also just after another one was chosen.
function NuS_Pid() as string
    return m.pid
end function

' { on, name, pic } of the signed-in account.
function NuS_Acc() as object
    if m.acc = invalid
        acc = NuA_Get(NuS_Pid())
        m.acc = { on: acc <> invalid, name: "", pic: "", key: "" }
        if acc <> invalid
            m.acc.name = Str_Of(acc.name)
            m.acc.pic = Str_Of(acc.pic)
            m.acc.key = Str_Of(acc.key)
        end if
    end if
    return m.acc
end function

function NuS_OwnTab(id as string) as boolean
    return id = "subscriptions" or id = "history" or id = "playlists"
end function

' Shows the open tab from memory, and asks for it when that's old or missing.
sub NuS_Tab(fresh as boolean)
    page = NuS_Page()
    signed = NuS_Acc().on
    saved = m.tabs[page.tab]
    NuS_StopTask()
    page.message = ""
    page.tries = 0
    if NuS_OwnTab(page.tab) and not signed
        page.message = L("Inicia sesión con tu cuenta de YouTube para ver tus suscripciones, historial y listas. Elige Iniciar sesión arriba.")
        NuS_Home()
        return
    end if
    age = 1800
    if signed then age = 600
    now = CreateObject("roDateTime").AsSeconds()
    old = saved = invalid
    if not old then old = now - saved.at > age
    NuS_Home()
    if not old and not fresh
        NuS_Newest()
        return
    end if
    own = signed and (page.tab = "home" or NuS_OwnTab(page.tab))
    if saved = invalid
        page.message = L("Cargando...")
        NuS_Status()
    end if
    m.parts = []
    NuS_Ask({ kind: "tab", tab: page.tab, own: own, pid: NuS_Pid(), key: NuS_Acc().key })
end sub

function NuS_Back() as boolean
    if m.pages.Count() < 2 then return false
    NuS_StopTask()
    m.pages.Pop()
    page = NuS_Page()
    m.zone = Str_Of(page.zone)
    m.toTop = false
    if page.kind = "home"
        NuS_Tab(false)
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
    page.tries = 0
    page.message = L("Cargando...")
    NuS_Layout(false)
    m.rows.content = CreateObject("roSGNode", "ContentNode")
    NuS_Chips()
    NuS_Status()
    NuS_Ask({ kind: page.kind, id: page.id, query: page.query, tab: page.tab, own: page.own, pid: NuS_Pid(), key: NuS_Acc().key })
    NuS_Focus()
end sub

sub onResult(event as object)
    m.global.setField("uiAct", "NuTubeScreen.onResult")
    task = event.getRoSGNode()
    if m.task = invalid or not task.isSameNode(m.task) then return
    r = event.getData()
    page = NuS_Page()
    if r.kind = "tab"
        NuS_TabResult(page, r)
        return
    end if
    m.task = invalid
    ' After an error the same part can be asked for again.
    if m.asking <> invalid and r.error <> "" then m.asking.more = m.asking.pending
    m.asking = invalid
    if r.kind = "newest"
        m.newest.items = r.items
        m.newest.at = CreateObject("roDateTime").AsSeconds()
        if page.kind = "home" then NuS_Home()
        return
    end if
    if r.signedOut = true
        m.top.event = { action: "signedOut", text: r.error }
        return
    end if
    if page.kind = "home"
        NuS_TabMore(page, r)
        return
    end if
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
    had = page.items.Count()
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
    NuS_Fill(page, page.items.Count() > had)
end sub

sub NuS_More(page as object)
    own = page.own = true or (page.kind = "home" and NuS_Acc().on)
    NuS_Ask({ kind: "more", from: page.from, token: page.more, own: own, pid: NuS_Pid(), key: NuS_Acc().key })
    page.pending = page.more
    page.more = ""
    m.asking = page
end sub

' A part can hold only things NuTube leaves out. Then nothing new gets the focus,
' which is what asks for the next part, so it's asked for here, three times at most.
sub NuS_Fill(page as object, added as boolean)
    if added
        page.tries = 0
        return
    end if
    if page.more = "" or page.tries >= 3 or m.task <> invalid then return
    page.tries = page.tries + 1
    page.message = L("Cargando...")
    NuS_Status()
    NuS_More(page)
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
        if not NuS_Blocked(it) and not page.seen.DoesExist(it.kind + it.id)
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

function NuS_Blocked(it as object) as boolean
    for each b in m.blocked
        if Str_Of(it.ci) <> "" and it.ci = b.id then return true
        ' The account's pages only have the channel's name.
        if Str_Of(it.ci) = "" and Str_Of(it.c) <> "" and it.c = b.t then return true
    end for
    return false
end function

' A tab's answer. Without an account, Home arrives in parts.
sub NuS_TabResult(page as object, r as object)
    if r.part <> true then m.task = invalid
    if r.signedOut = true
        m.top.event = { action: "signedOut", text: r.error }
        return
    end if
    if r.part = true
        for each s in r.shelves
            m.parts.Push(s)
        end for
        ' Parts only fill an empty page: they never replace the one on screen.
        if m.tabs[r.tab] = invalid or m.tabs[r.tab].part = true
            m.tabs[r.tab] = { at: 0, part: true, shelves: m.parts, items: [], channels: [], more: "" }
            page.message = ""
            NuS_Home()
        end if
        return
    end if
    if r.error <> ""
        if m.tabs[r.tab] = invalid
            page.message = r.error
            NuS_Home()
        else
            m.top.event = { action: "toast", text: r.error }
        end if
        return
    end if
    shown = { at: CreateObject("roDateTime").AsSeconds(), shelves: r.shelves, items: r.items, channels: [], more: Str_Of(r.more) }
    if type(r.channels) = "roArray" then shown.channels = r.channels
    m.tabs[r.tab] = shown
    page.message = ""
    NuS_Home()
    NuS_Fill(page, m.rows.content.getChildCount() > 0)
    if r.tab = "home" then NuS_Newest()
end sub

' The next part of a tab goes under what's there.
sub NuS_TabMore(page as object, r as object)
    if r.error <> ""
        m.top.event = { action: "toast", text: r.error }
        return
    end if
    saved = m.tabs[page.tab]
    if saved = invalid or m.rows.content = invalid then return
    saved.more = Str_Of(r.more)
    page.more = saved.more
    page.from = "browse"
    root = m.rows.content
    had = root.getChildCount()
    count = saved.items.Count() + saved.shelves.Count()
    for each s in r.shelves
        saved.shelves.Push(s)
        NuS_HomeRow(root, s.t, s.items)
    end for
    ' A part can repeat what an earlier one had.
    known = {}
    for each it in saved.items
        known[it.kind + it.id] = true
    end for
    fresh = []
    for each it in r.items
        if not known.DoesExist(it.kind + it.id)
            saved.items.Push(it)
            fresh.Push(it)
        end if
    end for
    NuS_Grid(root, "", fresh)
    if saved.items.Count() > m.limit or saved.shelves.Count() > 40
        page.more = ""
        saved.more = ""
    end if
    NuS_Heights()
    page.message = ""
    if root.getChildCount() = 0 then page.message = L("No se encontró nada.")
    NuS_Status()
    ' Cards that only fill the last row don't give the focus a new row to go to.
    if root.getChildCount() > had then page.tries = 0
    if saved.items.Count() + saved.shelves.Count() > count and page.tries > 0 then page.tries = page.tries - 1
    NuS_Fill(page, root.getChildCount() > had)
end sub

' The rows of the open tab. What this Roku keeps comes first on Home.
sub NuS_Home()
    page = NuS_Page()
    keep = m.rows.rowItemFocused
    if page.zone <> invalid
        keep = page.focus
        page.zone = invalid
    end if
    root = CreateObject("roSGNode", "ContentNode")
    signed = NuS_Acc().on
    saved = m.tabs[page.tab]
    if NuS_OwnTab(page.tab) and not signed then saved = invalid
    if page.tab = "home"
        pins = []
        for each p in NuSt_List("Pins")
            pins.Push({ kind: "playlist", id: p.id, t: Str_Of(p.t), p: Str_Of(p.p), c: "", n: "", l: "", live: false, own: p.own = true })
        end for
        NuS_HomeRow(root, L("Listas fijadas"), pins)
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
        ' Signed in, the Subscriptions tab has these.
        if not signed
            channels = []
            for each c in NuSt_List("Channels")
                channels.Push({ kind: "channel", id: c.id, t: Str_Of(c.t), p: Str_Of(c.p), c: "", n: "", l: "", live: false })
            end for
            NuS_HomeRow(root, L("Videos nuevos de tus canales"), m.newest.items)
            NuS_HomeRow(root, L("Canales que sigues"), channels)
        end if
    end if
    page.more = ""
    if saved <> invalid
        NuS_HomeRow(root, L("Canales que sigues"), saved.channels)
        for each s in saved.shelves
            NuS_HomeRow(root, s.t, s.items)
        end for
        title = ""
        if page.tab = "subscriptions" then title = L("Lo más reciente")
        NuS_Grid(root, title, saved.items)
        page.more = saved.more
        page.from = "browse"
    end if
    NuS_Layout(true)
    ' In a page of cards the focus moves along the row. In titled rows the row moves.
    style = "fixedFocus"
    if root.getChildCount() > 0
        if root.getChild(0).hasField("grid") and root.getChild(0).title = "" then style = "floatingFocus"
    end if
    m.rows.rowFocusAnimationStyle = style
    m.rows.content = root
    NuS_Heights()
    if root.getChildCount() = 0 and page.message = "" and saved <> invalid
        if saved.part <> true then page.message = L("No se encontró nada.")
    end if
    if root.getChildCount() = 0
        m.zone = "chips"
    else
        ' A pressed tab starts at its top, also when its rows come later.
        if m.toTop = true then keep = [0, 0]
        m.toTop = false
        if type(keep) = "roArray" and keep.Count() > 1 and keep[0] >= 0 and keep[0] < root.getChildCount() then m.rows.jumpToRowItem = keep
    end if
    NuS_Chips()
    NuS_Status()
    if m.top.isInFocusChain() then NuS_Focus()
end sub

' Cards four across, filling the last such row first. Only the first row has a title.
sub NuS_Grid(root as object, title as string, items as object)
    row = invalid
    if root.getChildCount() > 0
        last = root.getChild(root.getChildCount() - 1)
        if last.hasField("grid") then row = last
    end if
    for each it in items
        if not NuS_Blocked(it)
            if row = invalid or row.getChildCount() >= 4
                row = root.createChild("ContentNode")
                row.addFields({ grid: true })
                row.title = Str_Glyphs(title, true)
                title = ""
            end if
            NuS_Card(row, it)
        end if
    end for
end sub

' Rows without a title are lower.
sub NuS_Heights()
    heights = []
    labels = []
    han = false
    root = m.rows.content
    for i = 0 to root.getChildCount() - 1
        named = root.getChild(i).title <> ""
        if named and not han then han = Cjk_HasHan(root.getChild(i).title)
        if named then heights.Push(400) else heights.Push(345)
        labels.Push(named)
    end for
    if heights.Count() = 0 then return
    m.rows.rowHeights = heights
    m.rows.showRowLabel = labels
    ' One font for all the titles: the row list can't have one for each.
    han = han and Cjk_Available()
    if han = m.headHan then return
    m.headHan = han
    font = m.headFont
    if han
        font = CreateObject("roSGNode", "Font")
        font.setFields({ uri: "pkg:/fonts/cjk.ttf", size: 30, fallbackGlyph: "u0020" })
    end if
    m.rows.rowLabelFont = font
end sub

' The followed channels' feeds, without an account. Read again after half an hour
' at the earliest.
sub NuS_Newest()
    if NuS_Page().tab <> "home" or NuS_Acc().on or m.task <> invalid then return
    ids = []
    for each c in NuSt_List("Channels")
        if ids.Count() < 20 then ids.Push(c.id)
    end for
    if m.newest.ids <> ids.Join(",") then m.newest = { at: 0, ids: ids.Join(","), items: [] }
    now = CreateObject("roDateTime").AsSeconds()
    if ids.Count() = 0 or now - m.newest.at < 1800 then return
    m.newest.at = now
    NuS_Ask({ kind: "newest", ids: ids })
end sub

sub NuS_HomeRow(root as object, title as string, items as object)
    row = invalid
    for each it in items
        if not NuS_Blocked(it)
            if row = invalid
                row = root.createChild("ContentNode")
                row.title = Str_Glyphs(title, true)
            end if
            NuS_Card(row, it)
        end if
    end for
end sub

sub NuS_Layout(home as boolean)
    if m.isHome <> invalid and m.isHome = home then return
    m.isHome = home
    m.rows.content = invalid
    m.rows.rowHeights = []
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
    ' The start page can have rows of its own above the message.
    y = 520
    if page.kind = "home" and m.rows.content <> invalid and m.rows.content.getChildCount() > 0 then y = 700
    if page.kind = "home" and m.rows.content <> invalid and m.rows.content.getChildCount() > 1 then m.status.visible = false
    m.status.translation = [300, y]
    Cjk_Text(m.status, Str_Glyphs(page.message, true))
end sub

' ---- The buttons at the top ----

function NuS_ChipList(page as object) as object
    out = []
    if page.kind = "home"
        for each c in [["home", L("Inicio")], ["subscriptions", L("Suscripciones")], ["history", L("Historial")], ["playlists", L("Listas de reproducción")]]
            out.Push({ id: "t:" + c[0], t: c[1], on: page.tab = c[0] })
        end for
        for each topic in Nu_Topics()
            out.Push({ id: "t:" + topic.id, t: topic.t, on: page.tab = topic.id })
        end for
        out.Push({ id: "search", t: L("Buscar") })
        text = L("Iniciar sesión")
        if NuS_Acc().on
            text = NuS_Acc().name
            if text = "" then text = L("Cuenta")
        end if
        out.Push({ id: "account", t: text })
        out.Push({ id: "settings", t: L("Ajustes") })
    else if page.kind = "search"
        out.Push({ id: "search", t: L("Buscar") })
        for each c in [["all", L("Todos")], ["videos", L("Videos")], ["channels", L("Canales")], ["playlists", L("Listas de reproducción")], ["live", L("En vivo")]]
            out.Push({ id: "t:" + c[0], t: c[1], on: page.tab = c[0] })
        end for
    else if page.kind = "channel"
        if NuS_Acc().on
            text = L("Suscribirse")
            if NuA_Subscribed(m.global.nutubeSubs, NuS_Acc().key, page.id) then text = L("Cancelar suscripción")
            out.Push({ id: "subscribe", t: text })
        else
            text = L("Seguir en este Roku")
            if NuSt_Follows(page.id) then text = L("Dejar de seguir")
            out.Push({ id: "follow", t: text })
        end if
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
    text = ""
    m.logo.visible = page.kind = "home"
    if page.kind = "search"
        text = Chr(34) + page.query + Chr(34)
    else if page.kind <> "home"
        text = Str_Of(page.title)
        if Str_Of(page.about) <> "" then text = text + "  ·  " + page.about
    end if
    Cjk_Text(m.title, Str_Glyphs(text, true))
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
        Cjk_Text(lb, Str_Glyphs(c.t, true))
        w = lb.boundingRect().width
        if w > 340 then w = 340
        lb.width = w + 4
        lb.maxLines = 1
        lb.translation = [30, 0]
        bg.width = w + 64
        g.translation = [x, 0]
        c.x = x
        c.w = w + 64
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
    ' The row moves when the button with the focus doesn't fit.
    if m.chipList.Count() > 0
        c = m.chipList[page.chip]
        left = 8 - m.chips.translation[0]
        if c.x - 60 < left then left = c.x - 60
        if c.x + c.w + 60 > left + 1740 then left = c.x + c.w + 60 - 1740
        last = m.chipList.Peek()
        if left > last.x + last.w - 1740 then left = last.x + last.w - 1740
        if left < 0 then left = 0
        m.chips.translation = [8 - left, 8]
    end if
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
        m.find.callFunc("NuF_Do", { act: "open", query: Str_Of(page.query) })
    else if c.id = "account" or c.id = "settings"
        m.top.event = { action: c.id }
    else if c.id = "subscribe"
        act = "subscribe"
        if NuA_Subscribed(m.global.nutubeSubs, NuS_Acc().key, page.id) then act = "unsubscribe"
        m.top.event = { action: "do", act: act, id: page.id, title: Str_Of(page.title) }
    else if kind = "t:"
        same = page.tab = Mid(c.id, 3)
        page.tab = Mid(c.id, 3)
        if page.kind = "home"
            if not same then m.rows.content = invalid
            m.toTop = true
            ' Pressed again: read it again.
            NuS_Tab(same)
        else
            NuS_Load()
        end if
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
        NuS_Do({ act: it.kind, id: it.id, title: it.t, pic: it.p, own: it.own })
    else if NuS_Page().kind = "playlist"
        NuS_Play(at[0] * 4 + at[1])
    else
        m.top.event = { action: "play", item: it, queue: [] }
    end if
end sub

sub onFocused()
    page = NuS_Page()
    if page = invalid or page.more = "" or m.task <> invalid then return
    at = m.rows.rowItemFocused
    if type(at) <> "roArray" or at.Count() < 2 then return
    if at[0] < m.rows.content.getChildCount() - 3 then return
    NuS_More(page)
end sub

function NuS_Focus(unused = invalid as dynamic) as dynamic
    if m.find.visible
        m.find.callFunc("NuF_Do", { act: "focus" })
        return invalid
    end if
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

' The search closed, with something to look for or without.
sub onFind(event as object)
    m.global.setField("uiAct", "NuTubeScreen.onFind")
    ev = event.getData()
    if ev.act = "search" then NuS_Do({ act: "search", query: ev.query })
    NuS_Focus()
end sub

sub NuS_Leave()
    m.top.event = { action: "nav" }
    NuS_PaintChips()
end sub
