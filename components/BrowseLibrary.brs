sub BrowseLib_Init()
    m.libHeader = m.top.findNode("browseLibHeader")
    m.libBar = m.top.findNode("browseLibBar")
    m.libBar.observeField("event", "onBrowseLibEvent")
    m.libPick = Cjk_List(m.top.findNode("browseLibPick"))
    m.libPick.observeField("itemSelected", "onBrowseLibPick")
    m.libTitle = m.top.findNode("browseLibTitle")
    m.libTitle.text = L("Biblioteca")
end sub

sub buildLibrary()
    if m.libTask <> invalid then m.libTask.unobserveField("result")
    pid = St_ActiveProfile().id
    if m.libPid <> pid
        m.libPid = pid
        m.libState = { mode: "saved", list: "", kind: "", sort: "", watched: "" }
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
    BrowseLib_Render(true)
end sub

sub BrowseLib_Render(update as boolean)
    onGrid = m.libraryRows.hasFocus()
    m.libOptions = {}
    state = m.libState
    buttons = [{ id: "saved", label: L("Guardados"), on: state.mode = "saved", w: 228 }]
    serverRoot = CreateObject("roSGNode", "ContentNode")
    Srv_LibraryTiles(serverRoot)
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
        if lists.Count() > 1 then BrowseLib_Selector(buttons, "list", L("Lista"), lists, 0, 62, 360)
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
        if kinds.Count() > 1 then BrowseLib_Selector(buttons, "kind", L("Tipo"), kinds, 376, 62, 320)
        if items.Count() > 1
            sorts = [{ id: "", label: L("Orden del proveedor") }, { id: "az", label: L("Título A-Z") }, { id: "za", label: L("Título Z-A") }]
            if m.libData.source = ""
                sorts[0].label = L("Añadidos ↓")
                sorts.Push({ id: "old", label: L("Añadidos ↑") })
            end if
            if BrowseLib_Label(sorts, state.sort) = "" then state.sort = ""
            BrowseLib_Selector(buttons, "sort", L("Orden"), sorts, 712, 62, 400)
        end if
        if items.Count() > 0
            watches = [{ id: "", label: L("Todos") }, { id: "yes", label: L("Visto") }, { id: "no", label: L("No visto") }]
            BrowseLib_Selector(buttons, "watched", L("Visto"), watches, 0, 124, 360)
        end if
        pattern = Poster_Pattern("library")
        filtered = BrowseLib_Filter(items, state.kind, state.watched, state.sort)
        for i = 0 to filtered.Count() - 1
            if i mod 6 = 0 then row = root.createChild("ContentNode")
            e = filtered[i]
            poster = Str_Of(e.poster)
            fallback = ""
            if pattern <> ""
                custom = Poster_Custom(pattern, Str_Of(e.id), "", Str_Of(e.kind))
                if custom <> ""
                    fallback = poster
                    poster = custom
                end if
            end if
            Content_Item(row, { title: Str_Of(e.name), poster: poster, fallback: fallback, kind: Str_Of(e.kind), metaId: Str_Of(e.id), metaLine: TypeLabel(Str_Of(e.kind)), watched: e.browseWatched })
        end for
    end if
    if m.libBar.cursor >= buttons.Count() then m.libBar.cursor = buttons.Count() - 1
    m.libBar.buttons = buttons
    at = m.libraryRows.rowItemFocused
    m.libraryRows.content = root
    m.libraryRows.translation = [148, 300]
    m.libraryRows.itemSize = [1732, 410]
    m.libraryRows.rowItemSize = [[252, 378]]
    m.libraryRows.rowItemSpacing = [[24, 0]]
    m.libraryRows.rowHeights = []
    m.libraryRows.showRowLabel = [false]
    m.libraryRows.rowFocusAnimationStyle = "floatingFocus"
    m.libraryRows.visible = root.getChildCount() > 0
    m.libraryEmpty.visible = not m.libraryRows.visible
    m.libraryEmpty.translation = [148, 332]
    m.libraryEmpty.text = L("Tu biblioteca está vacía. Abre cualquier título y elige Mi lista para guardarlo aquí.")
    if m.libData <> invalid and state.list <> "local" then m.libraryEmpty.text = L("No hay elementos para mostrar")
    if m.libData <> invalid and (state.kind <> "" or state.watched <> "") then m.libraryEmpty.text = L("No hay elementos para mostrar")
    if m.libData = invalid then m.libraryEmpty.text = L("Cargando...")
    if m.libraryRows.visible
        if not update or getRowItem(m.libraryRows, at) = invalid then at = [0, 0]
        m.libraryRows.jumpToRowItem = at
    else if onGrid and not overlayOpen()
        m.libBar.setFocus(true)
    end if
end sub

function BrowseLib_Label(options as object, id as string) as string
    for each opt in options
        if opt.id = id then return opt.label
    end for
    return ""
end function

sub BrowseLib_Selector(buttons as object, id as string, title as string, options as object, x as integer, y as integer, w as integer)
    m.libOptions[id] = options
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
    else if id = "cloud"
        Cloud_Open()
    else if m.libOptions.DoesExist(id)
        m.libChoosing = id
        spec = m.libBar.buttons[m.libBar.cursor]
        root = CreateObject("roSGNode", "ContentNode")
        at = 0
        for each opt in m.libOptions[id]
            child = root.createChild("ContentNode")
            child.title = opt.label
            if opt.id = m.libState[id] then at = root.getChildCount() - 1
        end for
        m.libPick.translation = [spec.x, spec.y + 56]
        m.libPick.content = root
        n = root.getChildCount()
        if n > 7 then n = 7
        m.libPick.numRows = n
        m.libPick.jumpToItem = at
        m.libPick.visible = true
        m.libPick.setFocus(true)
    end if
end sub

sub onBrowseLibPick()
    if not m.libPick.visible then return
    id = m.libChoosing
    opt = m.libOptions[id][m.libPick.itemSelected]
    m.libState[id] = opt.id
    if id = "list" then m.libState.kind = ""
    m.libPick.visible = false
    BrowseLib_Render(false)
    m.libBar.setFocus(true)
end sub

function BrowseLib_Key(key as string) as boolean
    if m.libPick.visible
        if key = "back" or key = "left"
            m.libPick.visible = false
            m.libBar.setFocus(true)
            return true
        end if
    else if m.libraryRows.hasFocus()
        at = m.libraryRows.rowItemFocused
        if key = "back" or (key = "up" and at[0] = 0)
            m.libWasGrid = false
            m.libBar.setFocus(true)
            return true
        end if
    end if
    return false
end function
