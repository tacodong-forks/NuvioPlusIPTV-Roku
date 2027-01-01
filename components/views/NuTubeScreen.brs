' NuTube's pages: the tabs of the start page, search, channel and playlist. Each
' page is a small record in m.pages; Back returns to the one before.
sub init()
    for each id in ["backdrop", "title", "note", "clip", "chips", "actions", "lower", "pinned", "extra", "rows", "rail", "busy", "status", "avatar", "avatarMask", "clock", "clockTick", "brandingDelay"]
        m[id] = m.top.findNode(id)
    end for
    m.backdrop.color = Mui_Color("bg")
    m.note.color = Mui_Color("dim")
    m.pinned.color = "0xB3B3B3FF"
    m.pinned.text = L("Listas fijadas")
    m.pinned.font.size = 25
    m.status.color = "0xB3B3B3FF"
    Mask_Apply(m.avatarMask, 64, 64)
    m.brandingCache = {}
    m.brandingDelay.observeField("fire", "NuS_BrandingStart")
    m.top.observeField("focusedChild", "NuS_BrandingFocus")
    m.clockTick.observeField("fire", "onNuClock")
    m.top.observeField("visible", "onNuClockVisible")
    m.rail.observeField("itemSelected", "onRail")
    m.title.font.size = 38
    m.note.font.size = 24
    m.status.font.size = 30
    m.busy.poster.uri = "pkg:/images/c/spinner56.png"
    m.busy.poster.width = 56
    m.busy.poster.height = 56
    m.rows.rowLabelFont.size = 30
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
    m.subChannels = []
    m.previews = Bool_Of(NuSt_Prefs().previews, false)
    m.keywords = NuSt_Prefs().keywords
    m.hideShorts = Bool_Of(NuSt_Prefs().hideShorts, false)
    NuS_WatchedPrefs()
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
    if c.act = "dispose"
        NuS_BrandingStop()
        NuS_StopTask()
    else if c.act = "shorts"
        list = []
        if m.rows.content <> invalid
            for each row in m.rows.content.getChildren(m.rows.content.getChildCount(), 0)
                for each card in row.getChildren(row.getChildCount(), 0)
                    if card.hasField("nu") and card.nu.short = true then list.Push(card.nu)
                end for
            end for
        end if
        return Nu_ShortsQueue(list, c.item)
    else if c.act = "home"
        if m.pages.Count() = 0
            tabId = "home"
            p = NuSt_Prefs()
            if Bool_Of(p.rememberTab, true) and Str_Of(p.lastTab) <> "" then tabId = p.lastTab
            NuS_Push({ kind: "home", id: "", tab: Nu_VisibleTab(tabId, p) })
            onNuClockVisible()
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
    else if c.act = "region"
        m.tabs = {}
        if NuS_Page() <> invalid and NuS_Page().kind = "home" then NuS_Tab(true)
    else if c.act = "played" or c.act = "changed"
        ' History or followed channels may be different now.
        NuS_BrandingStop()
        m.previews = Bool_Of(NuSt_Prefs().previews, false)
        m.keywords = NuSt_Prefs().keywords
        m.hideShorts = Bool_Of(NuSt_Prefs().hideShorts, false)
        NuS_WatchedPrefs()
        onNuClockVisible()
        m.blocked = NuSt_List("Blocked")
        page = NuS_Page()
        if page <> invalid
            if page.kind = "home"
                tabId = Nu_VisibleTab(page.tab, NuSt_Prefs())
                if tabId <> page.tab
                    page.tab = tabId
                    page.chip = 0
                    m.zone = "chips"
                    NuS_Tab(false)
                else
                    NuS_Home()
                end if
            else
                NuS_Load()
            end if
        end if
    else if c.act = "account"
        ' Signed in or out: the tabs are someone else's now.
        m.acc = invalid
        m.tabs = {}
        m.subChannels = []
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
    page.extra = 0
    page.tries = 0
    page.message = ""
    old = NuS_Page()
    if old <> invalid
        old.focus = m.rows.rowItemFocused
        old.zone = m.zone
        if old.kind <> "home" then old.content = m.rows.content
    end if
    if page.split = true and old <> invalid then page.chip = old.chip
    m.pages.Push(page)
    ' Every page keeps its cards: forget the oldest ones, but not the start page.
    if m.pages.Count() > m.depth then m.pages.Delete(1)
    m.zone = "chips"
    if page.split = true then m.zone = "rail"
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
    NuS_Ask({ kind: "tab", tab: page.tab, region: Str_Of(NuSt_Prefs().region), own: own, pid: NuS_Pid(), key: NuS_Acc().key })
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
    if (m.zone = "chips" or m.zone = "extra") and r.kind <> "more" and page.items.Count() > 0 and m.top.isInFocusChain()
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

' Fills the last grid row first.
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
            if row = invalid or row.getChildCount() >= NuS_Columns() then row = root.createChild("ContentNode")
            NuS_Card(row, it)
        end if
    end for
end sub

sub NuS_Card(row as object, it as object)
    c = row.createChild("ContentNode")
    c.addFields({ nu: it, branding: NuS_BrandingOf(it), previewEnabled: m.previews and Nu_CanPreview(it) })
end sub

function NuS_Blocked(it as object) as boolean
    if NuS_Page().tab <> "history" and Nu_KeywordBlocked(it, m.keywords) then return true
    if m.hideShorts and it.short = true and NuS_Page().tab <> "history" then return true
    if m.hideWatched and it.kind = "video" and NuS_Page().tab <> "history"
        if Nu_MostlyWatched(it.at, it.d) or m.watched.DoesExist(it.id) then return true
    end if
    for each b in m.blocked
        if it.kind = "channel" and it.id = b.id then return true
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
    if r.tab = "subscriptions" then m.subChannels = shown.channels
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
        if m.zone = "rows" then m.zone = "chips"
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

' Only the first grid row has a title.
sub NuS_Grid(root as object, title as string, items as object)
    row = invalid
    if root.getChildCount() > 0
        last = root.getChild(root.getChildCount() - 1)
        if last.hasField("grid") then row = last
    end if
    for each it in items
        if not NuS_Blocked(it)
            if row = invalid or row.getChildCount() >= NuS_Columns()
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
        if named then heights.Push(314) else heights.Push(267)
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
        m.rows.itemSize = [1700, 314]
        m.rows.showRowLabel = [true]
        m.rows.rowFocusAnimationStyle = "fixedFocus"
    else
        m.rows.itemSize = [1700, 267]
        m.rows.showRowLabel = [false]
        m.rows.rowFocusAnimationStyle = "floatingFocus"
    end if
end sub

sub NuS_Status()
    page = NuS_Page()
    loading = page.message = L("Cargando...")
    m.busy.visible = loading and (m.rows.content = invalid or m.rows.content.getChildCount() = 0)
    m.status.color = "0xB3B3B3FF"
    if NuS_OwnTab(page.tab) and page.kind = "home" and not NuS_Acc().on then m.status.color = Mui_Color("accent")
    m.status.visible = page.items.Count() = 0 and page.message <> ""
    ' The start page can have rows of its own above the message.
    y = 520
    if page.kind = "home" and m.rows.content <> invalid and m.rows.content.getChildCount() > 0 then y = 700
    if page.kind = "home" and m.rows.content <> invalid and m.rows.content.getChildCount() > 1 then m.status.visible = false
    m.status.translation = [300, y]
    Cjk_Text(m.status, Str_Glyphs(page.message, true))
end sub

' ---- The buttons at the top ----

function NuS_HasRail() as boolean
    page = NuS_Page()
    return page.split = true or (page.kind = "home" and page.tab = "subscriptions" and NuS_Acc().on)
end function

function NuS_Columns() as integer
    return Nu_PosterColumns(NuSt_Prefs().posterColumns, NuS_HasRail())
end function

function NuS_ChipList(page as object) as object
    out = []
    if page.kind = "home" or page.split = true
        active = page.tab
        if page.split = true then active = "subscriptions"
        p = NuSt_Prefs()
        for each entry in Nu_TabOrder(p.tabOrder, p.hiddenTabs)
            out.Push({ id: "t:" + entry.id, t: entry.t, on: active = entry.id })
        end for
    end if
    search = L("Buscar")
    if page.kind = "search" then search = page.query
    out.Push({ id: "search", t: search, icon: "ic_search", named: page.kind = "search" })
    text = L("Iniciar sesión")
    acc = NuS_Acc()
    if acc.on
        text = acc.name
        if text = "" then text = L("Cuenta")
    end if
    out.Push({ id: "account", t: text, icon: "ic_profile", named: true })
    out.Push({ id: "settings", t: L("Ajustes"), icon: "ic_settings" })
    return out
end function

function NuS_Extra(page as object) as object
    out = []
    if page.kind = "home" or page.split = true
        for each p in NuSt_List("Pins")
            out.Push({ id: "pin", t: Str_Of(p.t), icon: "ic_library", item: p })
        end for
    else if page.kind = "search"
        for each c in [["all", L("Todos")], ["videos", L("Videos")], ["channels", L("Canales")], ["live", L("En vivo")], ["playlists", L("Listas")]]
            out.Push({ id: "t:" + c[0], t: c[1], on: page.tab = c[0] })
        end for
    else if page.kind = "channel"
        for each c in [["videos", L("Videos")], ["live", L("En vivo")], ["playlists", L("Listas")]]
            out.Push({ id: "t:" + c[0], t: c[1], on: page.tab = c[0] })
        end for
        if NuS_Acc().on
            text = L("Suscribirse")
            if NuA_Subscribed(m.global.nutubeSubs, NuS_Acc().key, page.id) then text = L("Cancelar suscripción")
            out.Push({ id: "subscribe", t: text })
        else
            text = L("Seguir en este Roku")
            if NuSt_Follows(page.id) then text = L("Dejar de seguir")
            out.Push({ id: "follow", t: text })
        end if
    else
        out.Push({ id: "playall", t: L("Reproducir todo"), icon: "ic_play" })
    end if
    return out
end function

sub NuS_Chips()
    page = NuS_Page()
    if page = invalid then return
    text = ""
    pic = ""
    about = ""
    m.logo.visible = page.kind = "home" or page.split = true
    if page.kind <> "search" and not m.logo.visible
        text = Str_Of(page.title)
        pic = Str_Of(page.pic)
        about = Str_Of(page.about)
    end if
    m.avatarMask.visible = pic <> ""
    m.avatar.uri = pic
    x = 160
    if pic <> "" then x = 242
    m.title.translation = [x, 46]
    m.note.translation = [x, 90]
    Cjk_Text(m.title, Str_Glyphs(text, true))
    Cjk_Text(m.note, Str_Glyphs(about, true))
    for each parent in [m.chips, m.actions, m.extra]
        parent.removeChildrenIndex(parent.getChildCount(), 0)
    end for
    m.chipList = NuS_ChipList(page)
    m.extraList = NuS_Extra(page)
    for each c in m.chipList
        parent = m.chips
        if c.icon <> invalid then parent = m.actions
        c.button = NuS_Button(parent, c, 62)
    end for
    for each c in m.extraList
        h = 60
        if page.kind = "search" then h = 72
        c.button = NuS_Button(m.extra, c, h)
    end for
    m.pinned.visible = (page.kind = "home" or page.split = true) and m.extraList.Count() > 0
    start = 152
    if m.pinned.visible then start = 314
    m.lower.translation = [start, 124]
    m.lower.clippingRect = [0, 0, 1864 - start, 88]
    NuS_Rail()
    y = 144
    if m.extraList.Count() > 0 then y = 222
    x = 152
    m.rows.translation = [x, y]
    m.rows.itemSize = [1864 - x, m.rows.itemSize[1]]
    m.rail.translation = [152, y + 6]
    m.rail.numRows = Int((1060 - y) / 65)
    NuS_RailWidth()
    NuS_PaintChips()
end sub

function NuS_Button(parent as object, c as object, h as integer) as object
    uri = ""
    if c.icon <> invalid then uri = "pkg:/images/" + c.icon + ".png"
    b = Mui_Button(parent, uri, "", h)
    if uri = "" then b.s = 0
    Cjk_Text(b.label, Str_Glyphs(c.t, true))
    b.tw = Int(b.label.boundingRect().width)
    if b.tw > 250 then b.tw = 250
    b.label.width = b.tw + 3
    b.label.maxLines = 1
    return b
end function

sub NuS_PaintChips()
    page = NuS_Page()
    if page = invalid or m.chipList = invalid then return
    focus = m.top.isInFocusChain() and not m.find.visible
    if page.chip >= m.chipList.Count() then page.chip = 0
    if page.extra >= m.extraList.Count() then page.extra = 0
    x = 1856
    if m.clock.visible then x = 1700
    for i = m.chipList.Count() - 1 to 0 step -1
        c = m.chipList[i]
        if c.icon = invalid then exit for
        w = Mui_PaintButton(c.button, c.on = true, focus and m.zone = "chips" and i = page.chip, c.named = true)
        x = x - w
        c.button.g.translation = [x, 0]
        x = x - 16
    end for
    m.title.width = x - m.title.translation[0]
    m.note.width = m.title.width
    w = x - 400
    m.clip.clippingRect = [0, 0, w, 82]
    NuS_PaintRow(m.chips, m.chipList, page.chip, w, focus and m.zone = "chips")
    NuS_PaintRow(m.extra, m.extraList, page.extra, 1864 - Int(m.lower.translation[0]), focus and m.zone = "extra")
end sub

sub NuS_PaintRow(group as object, list as object, at as integer, width as integer, focused as boolean)
    x = 0
    left = 0
    right = 0
    for i = 0 to list.Count() - 1
        c = list[i]
        if not c.button.g.getParent().isSameNode(group) then exit for
        w = Mui_PaintButton(c.button, c.on = true, focused and i = at, true)
        c.button.g.translation = [x, 0]
        if i = at
            left = x
            right = x + w
        end if
        x = x + w + 18
    end for
    scroll = Int(8 - group.translation[0])
    if left < scroll then scroll = left
    if right > scroll + width - 16 then scroll = right - width + 16
    if scroll > x - width then scroll = x - width
    if scroll < 0 then scroll = 0
    group.translation = [8 - scroll, 8]
end sub

sub NuS_RailWidth()
    x = 152
    if m.rail.visible
        x = 224
        if m.zone = "rail" then x = 456
    end if
    m.rows.translation = [x, m.rows.translation[1]]
    m.rows.itemSize = [1864 - x, m.rows.itemSize[1]]
    n = NuS_Columns()
    size = Int((1856 - x - 28 * (n - 1)) / n)
    if size > 428 then size = 428
    m.rows.rowItemSize = [[size, 264]]
end sub

sub NuS_Rail()
    page = NuS_Page()
    shown = NuS_HasRail()
    m.rail.visible = shown
    if not shown then return
    channels = [{ id: "", t: L("Todos") }]
    for each c in m.subChannels
        if not NuS_Blocked(c) then channels.Push(c)
    end for
    key = ""
    if page.split = true then key = page.id
    root = CreateObject("roSGNode", "ContentNode")
    at = 0
    for each c in channels
        if c.id = key then at = root.getChildCount()
        node = root.createChild("ContentNode")
        node.title = c.t
        node.addFields({ pic: Str_Of(c.p), chosen: c.id = key })
    end for
    here = ""
    if m.zone = "rail" and m.channels <> invalid
        n = m.rail.itemFocused
        if n >= 0 and n < m.channels.Count() then here = m.channels[n].id
    end if
    m.channels = channels
    m.rail.content = root
    if here <> ""
        for i = 0 to channels.Count() - 1
            if channels[i].id = here then at = i
        end for
    end if
    m.rail.jumpToItem = at
end sub

sub onRail()
    at = m.rail.itemSelected
    if at < 0 or at >= m.channels.Count() then return
    c = m.channels[at]
    page = NuS_Page()
    if page.split = true
        if c.id = page.id then return
        NuS_Back()
    end if
    if c.id = "" then return
    NuS_Push({ kind: "channel", id: c.id, title: c.t, pic: Str_Of(c.p), tab: "videos", split: true })
end sub

sub NuS_ChipPressed()
    page = NuS_Page()
    if m.zone = "extra"
        if m.extraList.Count() = 0 then return
        c = m.extraList[page.extra]
    else
        c = m.chipList[page.chip]
    end if
    kind = Left(c.id, 2)
    if c.id = "search"
        m.find.callFunc("NuF_Do", { act: "open", query: Str_Of(page.query) })
    else if c.id = "account" or c.id = "settings"
        m.top.event = { action: c.id }
    else if c.id = "pin"
        p = c.item
        NuS_Do({ act: "playlist", id: p.id, title: p.t, pic: p.p, own: p.own })
    else if c.id = "subscribe"
        act = "subscribe"
        if NuA_Subscribed(m.global.nutubeSubs, NuS_Acc().key, page.id) then act = "unsubscribe"
        m.top.event = { action: "do", act: act, id: page.id, title: Str_Of(page.title) }
    else if kind = "t:"
        if page.split = true
            NuS_Back()
            page = NuS_Page()
            m.zone = "chips"
            for i = 0 to m.chipList.Count() - 1
                if m.chipList[i].id = c.id then page.chip = i
            end for
        end if
        same = page.tab = Mid(c.id, 3)
        page.tab = Mid(c.id, 3)
        if Bool_Of(NuSt_Prefs().rememberTab, true) then NuSt_SetPref("lastTab", page.tab)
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
    NuS_BrandingStop()
    card.previewEnabled = false
    it = card.nu
    if it.kind <> "video"
        NuS_Do({ act: it.kind, id: it.id, title: it.t, pic: it.p, own: it.own })
    else if NuS_Page().kind = "playlist"
        NuS_Play(at[0] * NuS_Columns() + at[1])
    else
        m.top.event = { action: "play", item: it, queue: [] }
    end if
end sub

sub onFocused()
    NuS_BrandingFocus()
    at = m.rows.rowItemFocused
    if m.rows.content <> invalid and type(at) = "roArray" and at.Count() >= 2 and at[0] >= 0 and at[1] >= 0
        row = m.rows.content.getChild(at[0])
        if row <> invalid
            card = row.getChild(at[1])
            if card <> invalid then card.previewEnabled = m.previews and Nu_CanPreview(card.nu)
        end if
    end if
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
    else if m.zone = "rail" and m.rail.visible
        m.rail.setFocus(true)
    else
        if m.zone <> "extra" or m.extraList.Count() = 0 then m.zone = "chips"
        m.rows.setFocus(false)
        m.top.setFocus(true)
    end if
    NuS_RailWidth()
    NuS_PaintChips()
    NuS_BrandingFocus()
    return invalid
end function

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NuTubeScreen.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    page = NuS_Page()
    if page = invalid then return false
    if key = "back"
        if (m.zone = "rows" or m.zone = "rail" or m.zone = "extra") and page.kind = "home"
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
        if m.zone = "extra" and m.extraList[page.extra].id = "pin"
            p = m.extraList[page.extra].item
            ev.item = { kind: "playlist", id: p.id, t: p.t, p: p.p, own: p.own }
        end if
        if m.zone = "rail" and m.rail.itemFocused > 0 and m.rail.itemFocused < m.channels.Count()
            c = m.channels[m.rail.itemFocused]
            ev.item = { kind: "channel", id: c.id, t: c.t, p: c.p }
        end if
        m.top.event = ev
        return true
    end if
    if m.zone = "rail"
        if key = "right"
            m.zone = "rows"
        else if key = "up"
            m.zone = "extra"
        else if key = "left"
            NuS_Leave()
            return true
        else
            return false
        end if
        NuS_Focus()
        return true
    end if
    if m.zone = "rows"
        if key = "up"
            m.zone = "extra"
            NuS_Focus()
            return true
        else if key = "left"
            if m.rail.visible
                m.zone = "rail"
                NuS_Focus()
            else
                NuS_Leave()
            end if
            return true
        else if key = "play"
            it = NuS_Focused()
            if it <> invalid and it.kind = "video" then m.top.event = { action: "play", item: it, queue: [] }
            return true
        end if
        return key = "right" or key = "down"
    end if
    if key = "left" or key = "right"
        by = 1
        if key = "left" then by = -1
        if m.zone = "extra"
            at = page.extra + by
            if at >= 0 and at < m.extraList.Count() then page.extra = at
        else
            at = page.chip + by
            if at < 0
                NuS_Leave()
            else if at < m.chipList.Count()
                page.chip = at
            end if
        end if
        NuS_PaintChips()
    else if key = "up" and m.zone = "extra"
        m.zone = "chips"
        NuS_Focus()
    else if key = "down"
        if m.zone = "chips" and m.extraList.Count() > 0
            m.zone = "extra"
        else if m.rail.visible
            m.zone = "rail"
        else
            m.zone = "rows"
        end if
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

sub NuS_WatchedPrefs()
    m.hideWatched = Bool_Of(NuSt_Prefs().hideWatched, false)
    m.watched = {}
    if not m.hideWatched then return
    for each it in NuSt_VisibleHistory()
        if Nu_MostlyWatched(it.at, it.d) then m.watched[it.id] = true
    end for
end sub

sub onNuClockVisible()
    if not m.top.visible then NuS_BrandingStop()
    m.clock.visible = m.top.visible and Bool_Of(NuSt_Prefs().clock, true)
    m.clockTick.control = "stop"
    if m.clock.visible
        onNuClock()
        m.clockTick.control = "start"
    end if
    if m.chipList <> invalid then NuS_PaintChips()
end sub

sub onNuClock()
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    m.clock.text = Fmt_Clock(dt)
end sub

function NuS_BrandingOf(it as object) as object
    out = { title: "", thumb: "" }
    if it.kind <> "video" or m.brandingCache[it.id] = invalid then return out
    p = NuSt_Prefs()
    found = m.brandingCache[it.id]
    if p.brandTitles = true then out.title = Str_Of(found.title)
    if p.brandThumbs = true then out.thumb = Str_Of(found.thumb)
    return out
end function

function NuS_BrandingCard() as dynamic
    if not m.top.visible or not m.rows.isInFocusChain() or m.rows.content = invalid then return invalid
    at = m.rows.rowItemFocused
    if type(at) <> "roArray" or at.Count() < 2 or at[0] < 0 or at[1] < 0 then return invalid
    row = m.rows.content.getChild(at[0])
    if row = invalid then return invalid
    return row.getChild(at[1])
end function

sub NuS_BrandingFocus()
    if m.brandingDelay = invalid then return
    card = NuS_BrandingCard()
    if card <> invalid and m.brandingCard <> invalid and card.isSameNode(m.brandingCard) then return
    NuS_BrandingStop()
    if card = invalid then return
    p = NuSt_Prefs()
    if p.brandTitles <> true and p.brandThumbs <> true then return
    it = card.nu
    if it.kind <> "video" or not Nu_BrandingId(it.id) then return
    if m.brandingCache[it.id] <> invalid
        card.branding = NuS_BrandingOf(it)
        return
    end if
    m.brandingCard = card
    m.brandingDelay.control = "start"
end sub

sub NuS_BrandingStart()
    card = NuS_BrandingCard()
    if card = invalid or m.brandingCard = invalid or not card.isSameNode(m.brandingCard) then return
    m.brandingTask = CreateObject("roSGNode", "NuTubeTask")
    m.brandingTask.params = { kind: "branding", id: card.nu.id }
    m.brandingTask.observeField("result", "NuS_BrandingReady")
    m.brandingTask.control = "RUN"
end sub

sub NuS_BrandingReady(event as object)
    if m.brandingTask = invalid or not event.getRoSGNode().isSameNode(m.brandingTask) then return
    m.brandingTask.unobserveField("result")
    m.brandingTask = invalid
    card = NuS_BrandingCard()
    if card = invalid or m.brandingCard = invalid or not card.isSameNode(m.brandingCard) then return
    if m.brandingCache.Count() >= 120 then m.brandingCache = {}
    m.brandingCache[card.nu.id] = event.getData()
    card.branding = NuS_BrandingOf(card.nu)
end sub

sub NuS_BrandingStop()
    m.brandingDelay.control = "stop"
    m.brandingCard = invalid
    if m.brandingTask <> invalid
        m.brandingTask.unobserveField("result")
        m.brandingTask.control = "STOP"
        m.brandingTask = invalid
    end if
end sub
