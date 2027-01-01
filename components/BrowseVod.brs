' On Demand, as in our Android TV app: the focused title at the top, like Home, and
' a row for each of the playlist's categories. "See all" opens one as a grid.

sub BrowseVod_Init()
    m.vodPage = m.top.findNode("browseVodPage")
    m.vodBar = m.top.findNode("browseVodBar")
    m.vodGridBar = m.top.findNode("browseVodGridBar")
    m.vodHome = m.top.findNode("browseVodHome")
    m.vodGrid = m.top.findNode("browseVodGrid")
    m.vodGridBack = m.top.findNode("browseVodBack")
    m.vodTitle = m.top.findNode("browseVodTitle")
    m.vodStatus = m.top.findNode("browseVodStatus")
    m.vodHint = m.top.findNode("browseVodHint")
    m.vodBar.observeField("event", "onBrowseVodBar")
    m.vodGridBar.observeField("event", "onBrowseVodGridBar")
    for each rows in [m.vodHome, m.vodGrid]
        rows.rowLabelFont.size = 32
        rows.observeField("rowItemSelected", "onRowSelected")
        rows.observeField("rowItemFocused", "onBrowseVodFocus")
    end for
    m.vodGroups = []
    BrowseVod_Reset()
end sub

sub BrowseVod_Reset()
    m.vodKind = "movie"
    m.vodList = ""
    m.vodQuery = ""
    m.vodGroups = []
    m.vodHasLocked = false
    m.vodChoices = []
    m.vodCat = invalid
    m.vodAt = 0
    m.vodEnd = false
    m.vodOn = "rows"
    m.vodSig = ""
    m.vodRestored = false
    m.vodTried = false
    m.vodPending = false
    m.vodHome.content = invalid
    m.vodGrid.content = invalid
end sub

' Seed from a per-profile flag, regardless of edition or whether the cache survived.
sub BrowseVod_Profile()
    pid = Str_Of(St_ActiveProfile().id)
    if m.vodPid = pid then return
    if m.global.hasField("vodUnlocked") then m.global.vodUnlocked = ""
    m.vodPid = pid
    BrowseVod_Reset()
    m.vodList = Str_Of(St_Get("vodShow_" + pid, ""))
    m.nav.vod = m.nav.live and St_Get("vodSeen_" + pid, false) = true
    if m.nav.live then BrowseVod_ReadGroups()
end sub

sub BrowseVod_ReadGroups()
    if m.vodMenuTask <> invalid then m.vodMenuTask.unobserveField("result")
    m.vodMenuTask = CreateObject("roSGNode", "BrowseVodTask")
    m.vodMenuTask.groupsProfile = m.vodPid
    m.vodMenuTask.observeField("result", "onBrowseVodGroups")
    m.vodMenuTask.control = "RUN"
end sub

sub onBrowseVodGroups(event as object)
    if m.vodMenuTask = invalid or not event.getRoSGNode().isSameNode(m.vodMenuTask) then return
    m.vodMenuTask = invalid
    data = event.getData()
    if data.pid <> m.vodPid or data.pid <> Str_Of(St_ActiveProfile().id) then return
    m.vodHasLocked = Bool_Of(data.locked, false)
    if data.groups.Count() = 0
        m.vodGroups = []
        if m.vodHasLocked or Bool_Of(data.cached, false)
            if m.vodHasLocked then BrowseVod_SetMenu(true)
            m.vodSig = ""
            if m.page = "vod" then BrowseVod_Show()
            return
        end if
        ' A cache miss is not proof that the provider has no titles.
        if m.page = "vod" and m.vodGroups.Count() = 0
            if m.nav.vod and not m.vodPending and not m.vodTried
                ' Once each time the page is opened: a provider that's down isn't asked again and again.
                m.vodTried = true
                m.vodPending = true
                m.livePage.command = { action: "restore" }
            end if
            BrowseVod_Status()
        end if
        return
    end if
    m.vodGroups = data.groups
    BrowseVod_MarkSame(m.vodGroups)
    m.vodSig = ""
    BrowseVod_SetMenu(true)
    if m.page = "vod" then BrowseVod_Show()
end sub

sub BrowseVod_SetMenu(has as boolean)
    key = "vodSeen_" + m.vodPid
    if (St_Get(key, false) = true) <> has then St_Set(key, has)
    if m.nav.vod <> has then m.nav.vod = has
end sub

sub BrowseVod_None()
    if m.vodMenuTask <> invalid then m.vodMenuTask.unobserveField("result")
    m.vodMenuTask = invalid
    m.vodGroups = []
    m.vodPending = false
    m.vodSig = ""
    BrowseVod_SetMenu(false)
    if m.page = "vod" then BrowseVod_Show()
end sub

' The titles couldn't be read this time.
sub BrowseVod_Failed()
    if m.page = "vod" and m.vodGroups.Count() = 0 then BrowseVod_Status()
end sub

sub BrowseVod_Enter()
    m.vodTried = false
    if m.vodGroups.Count() = 0 and not m.vodHasLocked and m.nav.vod and m.vodMenuTask = invalid and not m.vodPending then BrowseVod_ReadGroups()
    BrowseVod_Show()
end sub

' Keeps the rows and the place in them when nothing has changed.
sub BrowseVod_Show()
    counts = BrowseVod_Counts(m.vodGroups)
    lst = m.vodList
    if not counts.DoesExist(lst) then lst = ""
    m.vodShown = lst
    movies = BrowseVod_Pick(m.vodGroups, "movie", lst).Count() > 0
    series = BrowseVod_Pick(m.vodGroups, "series", lst).Count() > 0
    if not movies and series then m.vodKind = "series"
    if not series and movies then m.vodKind = "movie"
    m.vodChoices = BrowseVod_Pick(m.vodGroups, m.vodKind, lst)
    BrowseVod_Bar(counts, movies and series)
    sig = lst + "|" + m.vodKind + "|" + m.vodQuery + "|" + m.vodGroups.Count().ToStr()
    if m.vodSig <> sig
        m.vodSig = sig
        BrowseVod_Stop()
        m.vodCat = invalid
        m.vodGrid.content = invalid
        m.vodAt = 0
        m.vodHome.content = invalid
        m.vodOn = "rows"
        BrowseVod_Load()
    else if m.vodTask = invalid and m.vodCat = invalid and m.vodHome.content = invalid
        m.vodAt = 0
        BrowseVod_Load()
    end if
    BrowseVod_Place()
end sub

sub BrowseVod_Bar(counts as object, both as boolean)
    bar = []
    if counts.Count() > 1
        name = L("Todas las listas")
        if m.vodShown <> "" then name = Str_Of(BrowseVod_Names()[m.vodShown])
        if Len(name) > 24 then name = Left(name, 23).Trim() + "..."
        bar.Push(BrowseVod_Button("list", name))
    end if
    if both
        for each kind in ["movie", "series"]
            b = BrowseVod_Button(kind, TypePlural(kind))
            b.on = m.vodKind = kind and m.vodQuery = ""
            bar.Push(b)
        end for
    end if
    if m.vodChoices.Count() > 0 or m.vodHasLocked then bar.Push(BrowseVod_Button("cats", L("Categorías")))
    if m.vodChoices.Count() > 0 then bar.Push(BrowseVod_Button("search", L("Buscar")))
    if m.vodQuery <> "" then bar.Push(BrowseVod_Button("clear", L("Borrar búsqueda") + ": " + Left(m.vodQuery, 18)))
    if m.vodBar.cursor >= bar.Count() then m.vodBar.cursor = 0
    m.vodBar.buttons = bar
end sub

function BrowseVod_Button(id as string, label as string) as object
    w = 64 + Len(label) * 15
    for i = 1 to Len(label)
        if Asc(Mid(label, i, 1)) > 11903 then w = w + 11
    end for
    if w < 140 then w = 140
    return { id: id, label: label, w: w }
end function

function BrowseVod_Names() as object
    names = {}
    for each lst in Iptv_Lists()
        names[Str_Of(lst.id)] = Str_Of(lst.name)
    end for
    return names
end function

' The rows with the title at the top, or one category's grid.
sub BrowseVod_Place()
    if m.page <> "vod" then return
    grid = m.vodCat <> invalid
    has = m.vodHome.content <> invalid and m.vodHome.content.getChildCount() > 0
    m.vodGridBack.visible = grid
    m.vodTitle.visible = grid
    m.vodGridBar.visible = grid
    m.vodGrid.visible = grid and m.vodGrid.content <> invalid and m.vodGrid.content.getChildCount() > 0
    m.vodBar.visible = not grid
    m.vodHome.visible = has and not grid
    m.hero.visible = has and not grid
    if m.hero.visible
        at = m.vodHome.rowItemFocused
        if type(at) <> "roArray" or at.Count() < 2 then at = [0, 0]
        showHeroFor(getRowItem(m.vodHome, at))
    end if
    BrowseVod_Status()
end sub

sub BrowseVod_Status()
    text = ""
    hint = ""
    if not m.vodHome.visible and not m.vodGrid.visible
        if m.vodTask <> invalid or m.vodPending or m.vodMenuTask <> invalid
            if Bool_Of(Iptv_Prefs().updateBanners, true) then text = L("Cargando...")
        else if m.vodQuery <> ""
            text = L("No hay elementos para mostrar")
        else
            text = L("Todavía no hay nada que mostrar")
            hint = L("Aquí aparecen las películas y series que traen tus listas.")
        end if
    end if
    m.vodStatus.text = text
    m.vodHint.text = hint
end sub

' ---- Reading ----

sub BrowseVod_Load()
    if m.vodTask <> invalid then return
    p = {}
    if m.vodShown = "" then p.names = BrowseVod_Names()
    if m.vodCat <> invalid
        p.mode = "grid"
        p.gid = ToInt(m.vodCat.id, -1)
        p.offset = m.vodAt
        p.sort = BrowseVod_Sort()
    else if m.vodQuery <> ""
        if m.vodAt > 0 then return
        p.mode = "search"
        p.query = m.vodQuery
        if m.vodShown <> ""
            p.only = {}
            for each cat in m.vodGroups
                if Str_Of(cat.lst) = m.vodShown then p.only[Str_Of(cat.id)] = true
            end for
        end if
    else
        shown = 0
        focused = 0
        if m.vodHome.content <> invalid
            shown = m.vodHome.content.getChildCount()
            at = m.vodHome.rowItemFocused
            if type(at) = "roArray" and at.Count() > 0 then focused = at[0]
        end if
        p.mode = "rows"
        p.cats = BrowseVod_Next(m.vodChoices, m.vodAt, focused, shown)
        if p.cats.Count() = 0 then return
    end if
    m.vodTask = CreateObject("roSGNode", "BrowseVodTask")
    m.vodTask.params = p
    m.vodTask.observeField("result", "onBrowseVodRead")
    m.vodTask.control = "RUN"
end sub

sub BrowseVod_Stop()
    if m.vodTask = invalid then return
    m.vodTask.unobserveField("result")
    m.vodTask.control = "STOP"
    m.vodTask = invalid
end sub

sub onBrowseVodRead(event as object)
    m.lastAct = "onBrowseVodRead"
    task = event.getRoSGNode()
    if m.vodTask = invalid or not task.isSameNode(m.vodTask) then return
    m.vodTask = invalid
    p = task.params
    fresh = []
    if task.content <> invalid then fresh = task.content.getChildren(-1, 0)
    ' The cards look at this when they're made.
    for each row in fresh
        if p.mode <> "grid" then row.addFields({ labels: Bool_Of(St_Pref("posterLabels"), false) })
    end for
    rows = m.vodHome
    if p.mode = "grid"
        rows = m.vodGrid
        m.vodAt = m.vodAt + event.getData().count
        m.vodEnd = event.getData().count < BrowseVod_Limit()
    else if p.mode = "rows"
        m.vodAt = m.vodAt + p.cats.Count()
    else
        m.vodAt = 1
    end if
    first = rows.content = invalid
    if first
        if p.mode = "rows" then BrowseVod_Continue(fresh)
        root = CreateObject("roSGNode", "ContentNode")
        root.appendChildren(fresh)
        if p.mode <> "grid" or fresh.Count() > 0
            rows.content = root
            rows.jumpToRowItem = [0, 0]
        end if
    else
        rows.content.appendChildren(fresh)
    end if
    if p.mode <> "grid" then applyRowSizes(rows)
    if fresh.Count() > 0
        m.vodRestored = false
    else if p.mode = "rows" and m.vodAt < m.vodChoices.Count()
        ' Categories without anything to show: on to the next ones.
        BrowseVod_Load()
    else if (p.mode = "rows" and rows.content.getChildCount() = 0 or p.mode = "grid" and p.offset = 0) and not m.vodRestored and m.livePage <> invalid
        ' A Roku can empty the app's cache folder at any time, and the titles with it.
        m.vodRestored = true
        m.vodPending = true
        rows.content = invalid
        m.livePage.command = { action: "restore" }
    end if
    if m.page <> "vod" then return
    if first or fresh.Count() = 0 then BrowseVod_Place()
    if first and m.area = "page" and not overlayOpen() then BrowseVod_Focus()
end sub

' What was started here, in front, as in our Android TV app.
sub BrowseVod_Continue(fresh as object)
    if not Bool_Of(St_Prefs().continueWatching, true) then return
    for each row in Content_ContinueRows()
        for i = row.getChildCount() - 1 to 0 step -1
            if Left(Str_Of(row.getChild(i).metaId), 4) <> "iptv" then row.removeChildIndex(i)
        end for
        if row.getChildCount() > 0
            fresh.Unshift(row)
            return
        end if
    end for
end sub

sub onBrowseVodFocus(event as object)
    rows = event.getRoSGNode()
    at = rows.rowItemFocused
    if type(at) <> "roArray" or at.Count() < 2 or rows.content = invalid or m.page <> "vod" then return
    if rows.isSameNode(m.vodHome)
        if m.vodCat <> invalid then return
        onRowFocused(event)
        BrowseVod_Load()
    else if m.vodCat <> invalid and not m.vodEnd and at[0] >= rows.content.getChildCount() - 4
        BrowseVod_Load()
    end if
end sub

' ---- See all ----

function BrowseVod_Sort() as string
    sorts = Iptv_Store("VodGroupSort")
    if m.vodCat <> invalid and sorts.DoesExist(Str_Of(m.vodCat.hiddenKey)) then return Str_Of(sorts[m.vodCat.hiddenKey])
    return Str_Of(St_Get("vodSort_" + m.vodPid, Iptv_Prefs().vodDefaultSort))
end function

sub BrowseVod_Open(key as string)
    for each cat in m.vodGroups
        if cat.key = key
            BrowseVod_Stop()
            hideExpanded()
            m.vodRowsAt = m.vodAt
            m.vodCat = cat
            BrowseVod_GridStart()
            if m.area = "page" and not overlayOpen() then BrowseVod_Focus()
            return
        end if
    end for
end sub

sub BrowseVod_GridStart()
    BrowseVod_Stop()
    m.vodAt = 0
    m.vodEnd = false
    m.vodGrid.content = invalid
    name = BrowseVod_Name(m.vodCat)
    if Bool_Of(m.vodCat.same, false) and m.vodShown = "" then name = name + "   ·   " + Str_Of(BrowseVod_Names()[Str_Of(m.vodCat.lst)])
    Cjk_Text(m.vodTitle, name + "   ·   " + Str_Count(ToInt(m.vodCat.count, 0)))
    labels = BrowseVod_SortNames()
    b = BrowseVod_Button("sort", L("Orden") + ": " + labels[BrowseVod_Sort()])
    h = BrowseVod_Button("hide", L("Ocultar grupo"))
    h.x = 1732 - h.w
    b.x = h.x - b.w - 20
    m.vodGridBar.buttons = [b, h]
    m.vodOn = "grid"
    BrowseVod_Load()
    BrowseVod_Place()
end sub

function BrowseVod_SortNames() as object
    names = {}
    names[""] = L("Orden de la lista")
    names["az"] = L("De la A a la Z")
    names["new"] = L("Más nuevas primero")
    names["za"] = L("De la Z a la A")
    names["old"] = L("Más antiguas primero")
    return names
end function

sub BrowseVod_CloseGrid()
    BrowseVod_Stop()
    m.vodCat = invalid
    m.vodGrid.content = invalid
    m.vodOn = "rows"
    m.vodAt = 0
    if m.vodHome.content <> invalid then m.vodAt = m.vodRowsAt
    if m.vodHome.content = invalid then BrowseVod_Load()
    BrowseVod_Place()
    BrowseVod_Focus()
end sub

' ---- Keys ----

sub BrowseVod_Focus()
    if m.vodOn = "bar" or (not m.vodHome.visible and m.vodCat = invalid)
        if m.vodBar.buttons <> invalid and m.vodBar.buttons.Count() > 0
            m.vodBar.setFocus(true)
        else
            Focus_Scene()
        end if
    else if m.vodCat <> invalid
        if m.vodOn = "sort" or not m.vodGrid.visible then m.vodGridBar.setFocus(true) else m.vodGrid.setFocus(true)
    else
        m.vodHome.setFocus(true)
    end if
end sub

sub onBrowseVodBar()
    id = m.vodBar.event
    if id = "down"
        if not m.vodHome.visible then return
        m.vodOn = "rows"
        BrowseVod_Focus()
    else if id = "list"
        items = []
        counts = BrowseVod_Counts(m.vodGroups)
        total = 0
        for each key in counts
            total = total + counts[key]
        end for
        items.Push({ id: "all", label: L("Todas las listas"), badge: Str_Count(total), checked: m.vodShown = "" })
        focus = 0
        for each lst in Iptv_Lists()
            key = Str_Of(lst.id)
            if counts.DoesExist(key)
                if key = m.vodShown then focus = items.Count()
                items.Push({ id: "p:" + key, label: Str_Of(lst.name), badge: Str_Count(counts[key]), checked: key = m.vodShown })
            end if
        end for
        Sheet_Open({ title: L("Mostrar títulos de"), subtitle: L("Bajo demanda"), items: items, focus: focus, side: true }, "vodList", {})
    else if id = "cats"
        items = []
        names = BrowseVod_Names()
        for each cat in m.vodChoices
            label = BrowseVod_Name(cat)
            if m.vodShown = "" and Bool_Of(cat.same, false) then label = label + "  ·  " + Str_Of(names[Str_Of(cat.lst)])
            items.Push({ id: cat.key, label: label, badge: Str_Count(ToInt(cat.count, 0)) })
        end for
        if m.vodHasLocked then items.Push({ id: "unlockAdult", label: L("Desbloquear contenido para adultos") })
        Sheet_Open({ title: L("Categorías"), subtitle: TypePlural(m.vodKind), items: items, side: true }, "vodCats", {})
    else if id = "search"
        showKeyboard("browseVodSearch", L("Buscar bajo demanda"), m.vodQuery, {})
    else if id = "clear"
        BrowseVod_Search("")
    else if id = "movie" or id = "series"
        if m.vodKind = id and m.vodQuery = "" then return
        m.vodKind = id
        m.vodQuery = ""
        BrowseVod_Show()
        m.vodOn = "bar"
    end if
end sub

sub onBrowseVodGridBar()
    id = m.vodGridBar.event
    if id = "down" and m.vodGrid.visible
        m.vodOn = "grid"
        BrowseVod_Focus()
    else if id = "hide" and m.vodCat <> invalid
        LivePlus_Confirm(BrowseVod_Name(m.vodCat), L("Ocultar grupo"), "liveVodHide", { key: m.vodCat.hiddenKey, pid: m.vodPid })
    else if id = "sort"
        items = []
        names = BrowseVod_SortNames()
        for each key in ["", "az", "za", "new", "old"]
            items.Push({ id: "s:" + key, label: names[key], checked: key = BrowseVod_Sort() })
        end for
        Sheet_Open({ title: L("Orden"), subtitle: BrowseVod_Name(m.vodCat), items: items, side: true }, "vodSort", {})
    end if
end sub

' The choice made in one of this page's panels.
function BrowseVod_Sheet(handler as string, choice as string) as boolean
    if handler <> "vodList" and handler <> "vodCats" and handler <> "vodSort" then return false
    if choice <> "" and m.page = "vod"
        if handler = "vodList"
            m.vodList = ""
            if Left(choice, 2) = "p:" then m.vodList = Mid(choice, 3)
            St_Set("vodShow_" + m.vodPid, m.vodList)
            BrowseVod_Show()
        else if handler = "vodCats"
            if choice = "unlockAdult"
                Live_PinAsk(L("Contenido para adultos"), { action: "vodAdult", pid: m.vodPid })
                return true
            end if
            BrowseVod_Open(choice)
        else if m.vodCat <> invalid
            sorts = Iptv_Store("VodGroupSort")
            sorts[m.vodCat.hiddenKey] = Mid(choice, 3)
            Iptv_SaveStore("VodGroupSort", sorts)
            BrowseVod_GridStart()
        end if
    end if
    focusCurrent()
    return true
end function

sub BrowseVod_Search(query as string)
    if query <> "" and Len(query.Trim()) < 2 then return
    m.vodQuery = query.Trim()
    BrowseVod_Show()
    if not overlayOpen() then BrowseVod_Focus()
end sub

function BrowseVod_Key(key as string) as boolean
    if m.vodCat <> invalid
        if key = "back"
            BrowseVod_CloseGrid()
            return true
        end if
        if key = "up" and m.vodGrid.isInFocusChain()
            m.vodOn = "sort"
            BrowseVod_Focus()
            return true
        end if
        return false
    end if
    ' Back leaves the search before it leaves the page.
    if key = "back" and m.vodQuery <> ""
        BrowseVod_Search("")
        return true
    end if
    if not m.vodHome.isInFocusChain() then return false
    if key = "up"
        m.vodOn = "bar"
        BrowseVod_Focus()
        return true
    end if
    at = m.vodHome.rowItemFocused
    if key = "back" and type(at) = "roArray" and at.Count() > 1 and at[1] > 0
        hideExpanded()
        m.vodHome.jumpToRowItem = [at[0], 0]
        return true
    end if
    ' From far down, Back goes to the top first.
    if key = "back" and type(at) = "roArray" and at.Count() > 0 and at[0] > 0
        hideExpanded()
        m.vodHome.jumpToRowItem = [0, 0]
        m.vodOn = "bar"
        BrowseVod_Focus()
        return true
    end if
    return false
end function
