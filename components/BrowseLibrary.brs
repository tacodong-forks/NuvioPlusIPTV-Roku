sub BrowseLib_Init()
    m.libHeader = m.top.findNode("browseLibHeader")
    m.libBar = m.top.findNode("browseLibBar")
    m.libBar.observeField("event", "onBrowseLibEvent")
    m.libraryRows.observeField("rowItemFocused", "onBrowseLibFocused")
    m.libTitle = m.top.findNode("browseLibTitle")
    m.libTitle.text = L("Biblioteca")
end sub

sub buildLibrary()
    if m.libTask <> invalid then m.libTask.unobserveField("result")
    pid = St_ActiveProfile().id
    if m.libPid <> pid
        m.libPid = pid
        m.libState = { mode: "saved", list: "", kind: "", sort: "", watched: "", genre: "", year: "" }
        m.libWasGrid = false
        m.libData = invalid
        m.libraryRows.content = invalid
    end if
    BrowseLib_Render(false)
    m.libTask = CreateObject("roSGNode", "BrowseLibraryTask")
    m.libTask.observeField("result", "onBrowseLibData")
    m.libTask.control = "RUN"
end sub

sub onBrowseLibData(event as object)
    if m.libTask = invalid or not event.getRoSGNode().isSameNode(m.libTask) then return
    m.libTask = invalid
    data = event.getData()
    if m.page <> "library" or data.pid <> m.libPid then return
    m.libData = data
    if Bool_Of(data.missing, false)
        ' A sync already running may have passed the library: look again when it ends.
        if m.accountTask = invalid and Str_Of(m.libAsked) <> data.pid
            m.libAsked = data.pid
            startQuietSync(true)
        end if
    else if data.waiting = true
        if Str_Of(m.libAsked) <> data.pid
            m.libAsked = data.pid
            m.libRefresh = true
            m.progressFails = 0
            onProgressTimer()
        end if
    else
        m.libAsked = ""
    end if
    clock = CreateObject("roTimespan")
    BrowseLib_Render(true)
    Dbg_Log("library drawn " + clock.TotalMilliseconds().ToStr() + "ms")
end sub

sub BrowseLib_Render(update as boolean)
    onGrid = m.libraryRows.hasFocus()
    m.libOptions = {}
    m.libNames = {}
    state = m.libState
    m.libItems = []
    m.libBuilt = 0
    buttons = [{ id: "saved", label: L("Guardados"), on: state.mode = "saved", w: 228 }]
    serverRoot = CreateObject("roSGNode", "ContentNode")
    Srv_LibraryTiles(serverRoot)
    if Personal_Available() then buttons.Push({ id: "manageLists", label: L("Administrar listas"), w: 360 })
    if Cloud_On() then buttons.Push({ id: "cloud", label: L("Biblioteca en la nube"), w: 300 })
    if serverRoot.getChildCount() > 0
        buttons.Push({ id: "servers", label: L("Tus servidores"), on: state.mode = "servers", w: 280 })
    else if state.mode = "servers"
        state.mode = "saved"
    end if
    root = CreateObject("roSGNode", "ContentNode")
    if state.mode = "servers"
        root = Grid_Wrap(serverRoot, false)
    else if m.libData <> invalid
        lists = []
        items = []
        for each row in m.libData.rows
            if type(row.items) = "roArray"
                lists.Push({ id: Str_Of(row.key), label: Str_Of(row.title) })
                if state.list = Str_Of(row.key) then items = row.items
            end if
        end for
        if lists.Count() > 0 and BrowseLib_Label(lists, state.list) = ""
            state.list = lists[0].id
            for each row in m.libData.rows
                if Str_Of(row.key) = state.list and type(row.items) = "roArray" then items = row.items
            end for
        end if
        if lists.Count() > 1 then BrowseLib_Selector(buttons, "list", L("Lista"), lists, 360)
        kinds = [{ id: "", label: L("Todos") }]
        seen = {}
        for each e in items
            k = LCase(Str_Of(e.kind))
            if k <> "" and not seen.DoesExist(k)
                kinds.Push({ id: k, label: TypePlural(k) })
                seen[k] = true
            end if
        end for
        if BrowseLib_Label(kinds, state.kind) = "" then state.kind = ""
        if kinds.Count() > 1 then BrowseLib_Selector(buttons, "kind", L("Tipo"), kinds, 320)
        if items.Count() > 1
            sorts = [{ id: "", label: L("Orden del proveedor") }, { id: "az", label: L("Título A-Z") }, { id: "za", label: L("Título Z-A") }]
            if m.libData.source = ""
                sorts[0].label = L("Añadidos ↓")
                sorts.Push({ id: "old", label: L("Añadidos ↑") })
            end if
            if m.libData.source = "mdblist"
                sorts.Push({ id: "released_desc", label: L("Estreno más reciente") })
                sorts.Push({ id: "released_asc", label: L("Estreno más antiguo") })
            end if
            if BrowseLib_Label(sorts, state.sort) = "" then state.sort = ""
            BrowseLib_Selector(buttons, "sort", L("Orden"), sorts, 400)
        end if
        if items.Count() > 0
            watches = [{ id: "", label: L("Todos") }, { id: "yes", label: L("Visto") }, { id: "no", label: L("No visto") }]
            BrowseLib_Selector(buttons, "watched", L("Visto"), watches, 320)
        end if
        dims = BrowseLib_Dimensions(items, state)
        if state.genre <> "" and not dims.genres.DoesExist(state.genre) then state.genre = ""
        if state.year <> "" and not dims.years.DoesExist(state.year) then state.year = ""
        dims = BrowseLib_Dimensions(items, state)
        BrowseLib_Dimension(buttons, "genre", L("Género"), dims.genres, false)
        BrowseLib_Dimension(buttons, "year", L("Año"), dims.years, true)
        m.libPattern = Poster_Pattern("library")
        m.libItems = BrowseLib_Filter(items, state.kind, state.watched, state.sort, state.genre, state.year)
        at = m.libraryRows.rowItemFocused
        keep = 0
        if update and type(at) = "roArray" and at.Count() > 0 then keep = at[0]
        BrowseLib_Append(root, BrowseLib_Target(keep, m.libItems.Count()))
    end if
    if m.libBar.cursor >= buttons.Count() then m.libBar.cursor = buttons.Count() - 1
    m.libBar.buttons = buttons
    at = m.libraryRows.rowItemFocused
    m.libraryRows.content = root
    m.libraryRows.translation = [148, 292]
    m.libraryRows.itemSize = [1732, 410]
    m.libraryRows.rowItemSize = [[252, 378]]
    m.libraryRows.rowItemSpacing = [[24, 0]]
    m.libraryRows.rowHeights = []
    m.libraryRows.showRowLabel = [false]
    m.libraryRows.rowFocusAnimationStyle = "floatingFocus"
    m.libraryRows.visible = root.getChildCount() > 0
    m.libraryEmpty.visible = not m.libraryRows.visible
    m.libraryEmpty.translation = [148, 324]
    m.libraryEmpty.text = L("Tu biblioteca está vacía. Abre cualquier título y elige Mi lista para guardarlo aquí.")
    if m.libData <> invalid and state.list <> "local" then m.libraryEmpty.text = L("No hay elementos para mostrar")
    if m.libData <> invalid and (state.kind <> "" or state.watched <> "" or state.genre <> "" or state.year <> "") then m.libraryEmpty.text = L("No hay elementos para mostrar")
    wait = m.libData = invalid
    ' The tracking service's list has not been fetched yet: that is not an empty one.
    if not wait and m.libData.waiting = true and state.mode <> "servers"
        wait = Bool_Of(m.libRefresh, false)
        if not wait then m.libraryEmpty.text = L("No se pudo sincronizar")
    end if
    if not wait and Bool_Of(m.libData.missing, false) and state.mode <> "servers"
        wait = m.accountTask <> invalid
        if not wait then m.libraryEmpty.text = L("No se pudo sincronizar")
    end if
    if wait then m.libraryEmpty.text = L("Cargando...")
    if m.libraryRows.visible
        if not update or getRowItem(m.libraryRows, at) = invalid then at = [0, 0]
        m.libraryRows.jumpToRowItem = at
    else if onGrid and not overlayOpen()
        m.libBar.setFocus(true)
    end if
end sub

sub onBrowseLibFocused(event as object)
    if m.page <> "library" or m.libItems = invalid or m.libBuilt >= m.libItems.Count() then return
    if not m.libraryRows.hasFocus() then return
    at = event.getData()
    if type(at) <> "roArray" or at.Count() = 0 then return
    BrowseLib_Append(m.libraryRows.content, BrowseLib_Target(at[0], m.libItems.Count()))
end sub

sub BrowseLib_Append(root as object, target as integer)
    if root = invalid or m.libBuilt >= target then return
    start = m.libBuilt
    m.libBuilt = target
    for i = start to target - 1
        if i mod 6 = 0 then row = root.createChild("ContentNode")
        e = m.libItems[i]
        poster = Str_Of(e.poster)
        fallback = ""
        if m.libPattern <> ""
            custom = Poster_Custom(m.libPattern, Str_Of(e.id), "", Str_Of(e.kind))
            if custom <> ""
                fallback = poster
                poster = custom
            end if
        end if
        Content_Item(row, { title: Str_Of(e.name), poster: poster, fallback: fallback, kind: Str_Of(e.kind), metaId: Str_Of(e.id), metaLine: TypeLabel(Str_Of(e.kind)), watched: e.browseWatched })
    end for
end sub

function BrowseLib_Label(options as object, id as string) as string
    for each opt in options
        if opt.id = id then return opt.label
    end for
    return ""
end function

sub BrowseLib_Selector(buttons as object, id as string, title as string, options as object, w as integer)
    m.libOptions[id] = options
    m.libNames[id] = title
    ' All in one line, each after the one before.
    x = 0
    y = 62
    last = buttons.Peek()
    if last.y <> invalid
        x = last.x + last.w + 16
        y = last.y
        if x + w > 1732
            x = 0
            y = y + 62
        end if
    end if
    buttons.Push({ id: id, label: title + ": " + BrowseLib_Label(options, m.libState[id]), x: x, y: y, w: w })
end sub

sub onBrowseLibEvent()
    id = m.libBar.event
    if id = "down" and m.libraryRows.visible
        m.libWasGrid = true
        m.libraryRows.setFocus(true)
    else if id = "saved" or id = "servers"
        m.libState.mode = id
        m.libBar.cursor = 0
        BrowseLib_Render(false)
    else if id = "manageLists"
        Personal_Task({ action: "read" }, { page: "library" })
    else if id = "cloud"
        Cloud_Open()
    else if m.libOptions.DoesExist(id)
        items = []
        at = 0
        for each opt in m.libOptions[id]
            if opt.id = m.libState[id] then at = items.Count()
            items.Push({ id: "o:" + opt.id, label: BrowseLib_Plain(opt.label), checked: opt.id = m.libState[id] })
        end for
        Sheet_Open({ title: m.libNames[id], items: items, focus: at, side: true }, "libraryPick", id)
    end if
end sub

function BrowseLib_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler <> "libraryPick" then return false
    if Left(choice, 2) = "o:" and m.libOptions.DoesExist(data)
        m.libState[data] = Mid(choice, 3)
        if data = "list" then m.libState.kind = ""
        if data = "list" or data = "kind"
            m.libState.genre = ""
            m.libState.year = ""
        end if
        BrowseLib_Render(false)
    end if
    focusCurrent()
    return true
end function

function BrowseLib_Key(key as string) as boolean
    if m.libraryRows.hasFocus()
        at = m.libraryRows.rowItemFocused
        if key = "back" or (key = "up" and at[0] = 0)
            m.libWasGrid = false
            m.libBar.setFocus(true)
            return true
        end if
    end if
    return false
end function

' The menu leaves arrows out, so the two orders would read the same.
function BrowseLib_Plain(label as string) as string
    if label = L("Añadidos ↓") then return L("Los últimos añadidos primero")
    if label = L("Añadidos ↑") then return L("Los primeros añadidos primero")
    return label
end function

sub BrowseLib_Dimension(buttons as object, id as string, title as string, values as object, reverse as boolean)
    if values.Count() = 0 then return
    options = []
    for each key in values
        options.Push({ id: key, label: values[key] })
    end for
    if reverse then options.SortBy("label", "r") else options.SortBy("label", "i")
    options.Unshift({ id: "", label: L("Todos") })
    BrowseLib_Selector(buttons, id, title, options, 280)
end sub
