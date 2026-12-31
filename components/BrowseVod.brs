sub BrowseVod_Init()
    m.vodPage = m.top.findNode("browseVodPage")
    m.vodBar = m.top.findNode("browseVodBar")
    m.vodCats = Cjk_List(m.top.findNode("browseVodCategories"))
    m.vodRows = m.top.findNode("browseVodRows")
    m.vodStatus = m.top.findNode("browseVodStatus")
    m.vodCaption = m.top.findNode("browseVodCaption")
    m.vodButtons = m.top.findNode("browseVodButtons")
    m.top.findNode("browseVodTitle").text = L("Bajo demanda")
    m.vodBar.observeField("event", "onBrowseVodBar")
    m.vodButtons.observeField("event", "onBrowseVodButtons")
    m.vodCats.observeField("itemSelected", "onBrowseVodCategory")
    m.vodRows.observeField("rowItemSelected", "onRowSelected")
    m.vodKind = "movie"
    m.vodGroupKey = ""
    m.vodQuery = ""
    m.vodGroups = []
    m.vodRestored = false
    m.vodTried = false
end sub

' Seed from a per-profile flag, regardless of edition or whether the cache survived.
sub BrowseVod_Profile()
    pid = Str_Of(St_ActiveProfile().id)
    if m.vodPid = pid then return
    m.vodPid = pid
    m.vodRestored = false
    m.vodPending = false
    m.vodGroups = []
    m.vodKind = "movie"
    m.vodGroupKey = ""
    m.vodQuery = ""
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
    if data.groups.Count() = 0
        ' A cache miss is not proof that the provider has no titles.
        if m.page = "vod" and m.vodGroups.Count() = 0 and m.nav.vod and not m.vodPending and not m.vodTried
            ' Once each time the page is opened: a provider that's down isn't asked again and again.
            m.vodTried = true
            m.vodPending = true
            m.livePage.command = { action: "restore" }
            BrowseVod_Request(0)
        else if m.page = "vod" and m.vodGroups.Count() = 0
            BrowseVod_Request(0)
        end if
        return
    end if
    m.vodGroups = data.groups
    BrowseVod_SetMenu(true)
    if m.page = "vod"
        BrowseVod_Categories()
        BrowseVod_Request(0)
    end if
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
    BrowseVod_SetMenu(false)
    if m.page = "vod"
        BrowseVod_Categories()
        BrowseVod_Request(0)
    end if
end sub

sub BrowseVod_Enter()
    m.vodTried = false
    m.vodOn = "bar"
    if m.vodGroups.Count() = 0 and m.nav.vod and m.vodMenuTask = invalid and not m.vodPending then BrowseVod_ReadGroups()
    BrowseVod_Categories()
    BrowseVod_Request(0)
end sub

sub BrowseVod_Categories()
    movies = false
    series = false
    for each cat in m.vodGroups
        if cat.kind = "movie" then movies = true
        if cat.kind = "series" then series = true
    end for
    if not movies and series then m.vodKind = "series"
    if not series and movies then m.vodKind = "movie"
    bar = []
    if movies and series
        bar.Push({ id: "movie", label: TypePlural("movie"), on: m.vodKind = "movie", w: 215 })
        bar.Push({ id: "series", label: TypePlural("series"), on: m.vodKind = "series", w: 215 })
    end if
    if movies or series then bar.Push({ id: "search", label: L("Buscar"), w: 226 })
    if m.vodQuery <> "" then bar.Push({ id: "clear", label: L("Borrar búsqueda"), w: 270 })
    if m.vodBar.cursor >= bar.Count() then m.vodBar.cursor = 0
    m.vodBar.buttons = bar
    root = CreateObject("roSGNode", "ContentNode")
    m.vodChoices = []
    m.vodGroupAt = 0
    for each cat in m.vodGroups
        if cat.kind = m.vodKind
            if cat.key = m.vodGroupKey then m.vodGroupAt = m.vodChoices.Count()
            m.vodChoices.Push(cat)
            row = root.createChild("ContentNode")
            row.title = BrowseVod_Name(cat)
        end if
    end for
    m.vodCats.content = root
    m.vodCats.jumpToItem = m.vodGroupAt
    m.vodCats.visible = root.getChildCount() > 0
end sub

function BrowseVod_Name(cat as object) as string
    if Left(cat.name, 7) = "IPTV - " then return Mid(cat.name, 8)
    return cat.name
end function

sub BrowseVod_Request(offset as integer)
    BrowseVod_Stop()
    m.vodRows.content = invalid
    m.vodRows.visible = false
    m.vodStatus.visible = true
    m.vodButtons.visible = false
    Cjk_Text(m.vodCaption, m.vodQuery)
    if m.vodChoices.Count() = 0
        m.vodStatus.text = L("No hay elementos para mostrar")
        if m.vodPending or m.vodMenuTask <> invalid then m.vodStatus.text = L("Cargando...")
        return
    end if
    group = m.vodChoices[m.vodGroupAt]
    m.vodGroupKey = group.key
    if m.vodQuery = "" then Cjk_Text(m.vodCaption, BrowseVod_Name(group))
    m.vodStatus.text = L("Cargando...")
    m.vodTask = CreateObject("roSGNode", "BrowseVodTask")
    m.vodTask.gid = ToInt(group.id, -1)
    m.vodTask.offset = offset
    m.vodTask.kind = m.vodKind
    m.vodTask.query = m.vodQuery
    m.vodTask.observeField("result", "onBrowseVodPage")
    m.vodTask.control = "RUN"
end sub

sub BrowseVod_Stop()
    if m.vodTask = invalid then return
    m.vodTask.unobserveField("result")
    m.vodTask.control = "STOP"
    m.vodTask = invalid
end sub

sub onBrowseVodPage(event as object)
    if m.vodTask = invalid or not event.getRoSGNode().isSameNode(m.vodTask) then return
    m.vodTask = invalid
    if m.page <> "vod" then return
    data = event.getData()
    root = event.getRoSGNode().content
    m.vodRows.content = root
    m.vodRows.jumpToRowItem = [0, 0]
    m.vodRows.visible = root <> invalid and root.getChildCount() > 0
    m.vodStatus.visible = not m.vodRows.visible
    m.vodStatus.text = L("No hay elementos para mostrar")
    if m.vodRows.visible
        m.vodRestored = false
    else if m.vodQuery = "" and not m.vodRestored and m.livePage <> invalid
        ' A Roku can empty the app's cache folder at any time, and the titles with it.
        m.vodRestored = true
        m.vodStatus.text = L("Cargando...")
        m.livePage.command = { action: "restore" }
    end if
    buttons = []
    m.vodWindow = data.window
    if m.vodWindow <> invalid
        info = m.vodWindow
        if info.prev then buttons.Push({ id: "prev", label: L("Página anterior"), w: 242 })
        if info.more then buttons.Push({ id: "next", label: L("Página siguiente"), w: 252 })
        if info.pages > 1 then m.vodCaption.text = m.vodCaption.text + "   ·   " + info.page.ToStr() + " / " + info.pages.ToStr()
    end if
    m.vodButtons.cursor = 0
    m.vodButtons.buttons = buttons
    m.vodButtons.visible = buttons.Count() > 0
    if m.area = "page" and not overlayOpen() and (m.vodOn = "grid" or m.vodOn = "paging") then BrowseVod_Focus()
end sub

sub BrowseVod_Focus()
    if m.vodOn = "grid" and m.vodRows.visible
        m.vodRows.setFocus(true)
    else if m.vodOn = "paging" and m.vodButtons.visible
        m.vodButtons.setFocus(true)
    else if m.vodOn = "cats" and m.vodCats.visible
        m.vodCats.setFocus(true)
    else
        m.vodBar.setFocus(true)
    end if
end sub

sub onBrowseVodBar()
    id = m.vodBar.event
    if id = "down"
        if m.vodQuery <> "" and m.vodRows.visible then m.vodOn = "grid" else m.vodOn = "cats"
        BrowseVod_Focus()
    else if id = "search"
        showKeyboard("browseVodSearch", L("Buscar bajo demanda"), m.vodQuery, {})
    else if id = "clear"
        BrowseVod_Search("")
    else if id = "movie" or id = "series"
        if m.vodKind = id then return
        m.vodKind = id
        BrowseVod_Categories()
        BrowseVod_Request(0)
    end if
end sub

sub BrowseVod_Search(query as string)
    if query <> "" and Len(query.Trim()) < 2 then return
    m.vodQuery = query.Trim()
    m.vodOn = "bar"
    BrowseVod_Categories()
    BrowseVod_Request(0)
    if not overlayOpen() then BrowseVod_Focus()
end sub

sub onBrowseVodCategory()
    if not m.vodCats.hasFocus() then return
    m.vodGroupAt = m.vodCats.itemSelected
    if m.vodGroupAt < 0 or m.vodGroupAt >= m.vodChoices.Count() then return
    m.vodQuery = ""
    m.vodGroupKey = m.vodChoices[m.vodGroupAt].key
    BrowseVod_Categories()
    m.vodOn = "grid"
    BrowseVod_Request(0)
end sub

sub onBrowseVodButtons()
    id = m.vodButtons.event
    if id = "up"
        m.vodOn = "grid"
        BrowseVod_Focus()
    else if id = "prev" or id = "next"
        delta = BrowseVod_Limit()
        if id = "prev" then delta = -delta
        m.vodOn = "grid"
        BrowseVod_Request(m.vodWindow.offset + delta)
    end if
end sub

function BrowseVod_Key(key as string) as boolean
    if m.vodCats.hasFocus()
        if key = "up" or key = "back"
            m.vodOn = "bar"
        else if key = "right" and m.vodRows.visible
            m.vodOn = "grid"
        else
            return false
        end if
    else if m.vodRows.hasFocus()
        at = m.vodRows.rowItemFocused
        if key = "up" and at[0] = 0
            m.vodOn = "bar"
        else if key = "down" and m.vodButtons.visible and at[0] = m.vodRows.content.getChildCount() - 1
            m.vodOn = "paging"
        else if key = "left" or key = "back"
            m.vodOn = "cats"
        else
            return false
        end if
    else if m.vodButtons.hasFocus() and key = "back"
        m.vodOn = "grid"
    else
        return false
    end if
    BrowseVod_Focus()
    return true
end function
