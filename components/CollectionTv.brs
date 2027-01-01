sub ColTv_Task(command as object)
    if m.colTvTask <> invalid then return
    command.pid = St_ActiveProfile().id
    task = CreateObject("roSGNode", "BrowseLibraryTask")
    m.colTvTask = task
    task.collectionEdit = command
    task.observeField("result", "onColTvResult")
    task.control = "RUN"
end sub

sub onColTvResult(event as object)
    if m.colTvTask = invalid or not event.getRoSGNode().isSameNode(m.colTvTask) then return
    m.colTvTask = invalid
    result = event.getData()
    if result.pid <> St_ActiveProfile().id then return
    if result.saved then m.needsReload = true
    if not m.settingsOpen then return
    if result.lookup <> invalid
        if m.sheetHandler = "colTvLookupWait" then ColSearch_Show(result.lookup, result.matches, result.error)
        return
    end if
    if result.error <> ""
        showMessage(L("Colecciones"), result.error)
        return
    end if
    m.colTvRaw = result.raw
    if result.saved then refreshSettings()
    ColTv_Show(Str_Of(result.col), Str_Of(result.folder))
end sub

sub ColTv_Show(cid as string, fid as string)
    items = []
    title = L("Colecciones")
    ci = ColTv_Find(m.colTvRaw, cid)
    if ci < 0
        for each col in m.colTvRaw
            if type(col) = "roAssociativeArray" and Str_Any(col.id) <> "" then items.Push({ id: "col:" + Str_Any(col.id), label: Str_Of(col.title) })
        end for
        items.Push({ id: "addCol", label: L("Nueva colección") })
    else
        col = m.colTvRaw[ci]
        title = Str_Of(col.title)
        fi = ColTv_Find(col.folders, fid)
        items.Push({ id: "rename", label: L("Cambiar nombre") })
        if fi < 0
            items.Push({ id: "pinCol", label: L("Fijar sobre los catálogos"), checked: Bool_Of(col.pinToTop, false) })
            items.Push({ id: "backdropImageUrl", label: L("Imagen de fondo") })
            if ci > 0 then items.Push({ id: "up", label: L("Subir") })
            if ci < m.colTvRaw.Count() - 1 then items.Push({ id: "down", label: L("Bajar") })
            if type(col.folders) = "roArray"
                for each f in col.folders
                    if type(f) = "roAssociativeArray" and Str_Any(f.id) <> "" then items.Push({ id: "folder:" + Str_Any(f.id), label: Str_Of(f.title) })
                end for
            end if
            items.Push({ id: "addFolder", label: L("Nueva carpeta") })
        else
            folder = col.folders[fi]
            title = Str_Of(folder.title)
            for each pair in ColTv_Fields()
                items.Push({ id: pair[0], label: pair[1] })
            end for
            items.Push({ id: "hideTitle", label: L("Ocultar título"), checked: Bool_Of(folder.hideTitle, false) })
            items.Push({ id: "focusGifEnabled", label: L("Animar al enfocar"), checked: Bool_Of(folder.focusGifEnabled, true) })
            items.Push({ id: "shape", label: L("Forma") + ": " + ColTv_Shape(folder.tileShape) })
            if fi > 0 then items.Push({ id: "up", label: L("Subir") })
            if fi < col.folders.Count() - 1 then items.Push({ id: "down", label: L("Bajar") })
            sources = ColTv_Sources(folder)
            for i = 0 to sources.Count() - 1
                src = sources[i]
                if type(src) = "roAssociativeArray"
                    label = Str_Of(src.title)
                    if label = "" then label = Str_Of(src.catalogName)
                    if label = "" then label = Str_Of(src.catalogId)
                    if label = "" then label = UCase(Str_Of(src.provider))
                    items.Push({ id: "src:" + i.ToStr(), label: label, badge: Str_Of(src.genre), chevron: true })
                end if
            end for
            integ = St_Integrations()
            if Key_TraktId(integ) <> "" then items.Push({ id: "addTrakt", label: "Trakt" })
            if Str_Of(integ.mdbKey) <> "" or Str_Of(integ.mdbRefresh) <> "" or Str_Of(integ.mdbAccess) <> "" then items.Push({ id: "addMdb", label: "MDBList" })
            if Key_Tmdb(integ) <> "" then items.Push({ id: "addTmdb", label: "TMDB" })
            if m.catalogs.Count() > 0 then items.Push({ id: "addSource", label: L("Añadir catálogo") })
        end if
        items.Push({ id: "delete", label: L("Eliminar"), danger: true })
        items.Push({ id: "upLevel", label: L("Volver") })
    end if
    Sheet_Open({ title: title, items: items, side: true, leftAction: "back" }, "colTv", { col: cid, folder: fid })
end sub

function ColTv_Fields() as object
    return [["coverImageUrl", L("Imagen de portada")], ["coverEmoji", L("Emoji de portada")], ["focusGifUrl", L("GIF al enfocar")], ["heroBackdropUrl", L("Imagen de fondo")], ["heroVideoUrl", L("Video de fondo")], ["titleLogoUrl", L("Logo del título")]]
end function

function ColTv_Shape(value as dynamic) as string
    shape = UCase(Str_Of(value))
    if shape = "POSTER" then return L("Vertical")
    if shape = "LANDSCAPE" or shape = "WIDE" then return L("Horizontal")
    return L("Cuadrado")
end function

function ColTv_Choose(handler as string, choice as string, data as dynamic) as boolean
    if Left(handler, 5) <> "colTv" then return false
    if ColSearch_Choose(handler, choice, data) then return true
    cid = Str_Of(data.col)
    fid = Str_Of(data.folder)
    ci = ColTv_Find(m.colTvRaw, cid)
    col = invalid
    folder = invalid
    if ci >= 0
        col = m.colTvRaw[ci]
        fi = ColTv_Find(col.folders, fid)
        if fi >= 0 then folder = col.folders[fi]
    end if
    if choice = "__back__" or choice = "upLevel" or choice = "no"
        if choice = "no"
            ColTv_Show(cid, fid)
        else if fid <> ""
            ColTv_Show(cid, "")
        else if cid <> ""
            ColTv_Show("", "")
        else
            focusCurrent()
        end if
    else if handler = "colTvDelete"
        if choice = "yes"
            op = "delCol"
            if folder <> invalid then op = "delFolder"
            ColTv_Task({ col: cid, folder: fid, op: op })
        end if
    else if handler = "colTvSource" and Left(choice, 2) = "c:"
        idx = Mid(choice, 3).ToInt()
        if idx >= 0 and idx < m.catalogs.Count()
            cat = m.catalogs[idx]
            data.cat = idx
            items = []
            if cat.needsExtra <> true then items.Push({ id: "g:0", label: L("Todos") })
            if type(cat.genres) = "roArray" and Str_Of(cat.filter) = "genre"
                for i = 0 to cat.genres.Count() - 1
                    items.Push({ id: "g:" + (i + 1).ToStr(), label: cat.genres[i] })
                end for
            end if
            items.Push({ id: "no", label: L("Volver") })
            Sheet_Open({ title: cat.name, items: items, side: true }, "colTvGenre", data)
        end if
    else if handler = "colTvGenre" and Left(choice, 2) = "g:"
        cat = m.catalogs[data.cat]
        genre = ""
        g = Mid(choice, 3).ToInt()
        if g > 0 then genre = cat.genres[g - 1]
        parts = cat.key.Split("|")
        if parts.Count() >= 3
            source = { "provider": "addon", "addonId": parts[0], "addonBaseUrl": cat.base, "type": cat.kind, "catalogId": cat.id, "catalogName": cat.name, "genre": genre }
            ColTv_Task({ col: cid, folder: fid, op: "tvSource", source: source })
        end if
    else if handler = "colTvTmdb"
        data.sourceType = choice
        if choice = "DISCOVER"
            data.field = "discoverTitle"
            showKeyboard("colTv", L("Cambiar nombre"), "", data)
        else
            ColSearch_Input(data)
        end if
    else if handler = "colTvSourceDelete"
        if choice = "yes" then ColTv_SourceEdit(data, "remove")
    else if handler = "colTvSourceEdit"
        if choice = "rename"
            data.field = "sourceTitle"
            showKeyboard("colTv", L("Cambiar nombre"), data.title, data)
        else if choice = "delete"
            Sheet_Open({ title: data.title, items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Eliminar"), danger: true }], side: true }, "colTvSourceDelete", data)
        else if choice = "up" or choice = "down"
            data.delta = 1
            if choice = "up" then data.delta = -1
            ColTv_SourceEdit(data, "move")
        end if
    else if choice = "addTrakt" or choice = "addMdb"
        data.sourceType = "TRAKT"
        if choice = "addMdb" then data.sourceType = "MDBLIST"
        ColSearch_Input(data)
    else if choice = "addTmdb"
        items = []
        for each mode in [["LIST", L("Lista")], ["COLLECTION", L("Colecciones")], ["PERSON", L("Reparto")], ["DIRECTOR", L("Director")], ["NETWORK", L("Series")], ["COMPANY", L("Productora")], ["DISCOVER", L("Personalizado")]]
            items.Push({ id: mode[0], label: mode[1] })
        end for
        items.Push({ id: "no", label: L("Volver") })
        Sheet_Open({ title: "TMDB", items: items, side: true }, "colTvTmdb", data)
    else if Left(choice, 4) = "src:" and folder <> invalid
        sources = ColTv_Sources(folder)
        at = Mid(choice, 5).ToInt()
        if at >= 0 and at < sources.Count()
            src = sources[at]
            data.index = at
            data.key = ColTv_SourceKey(src)
            data.title = Str_Of(src.title)
            items = [{ id: "rename", label: L("Cambiar nombre") }]
            if at > 0 then items.Push({ id: "up", label: L("Subir") })
            if at < sources.Count() - 1 then items.Push({ id: "down", label: L("Bajar") })
            items.Push({ id: "delete", label: L("Eliminar"), danger: true })
            items.Push({ id: "no", label: L("Volver") })
            Sheet_Open({ title: L("Fuentes"), items: items, side: true }, "colTvSourceEdit", data)
        end if
    else if Left(choice, 4) = "col:"
        ColTv_Show(Mid(choice, 5), "")
    else if Left(choice, 7) = "folder:"
        ColTv_Show(cid, Mid(choice, 8))
    else if choice = "delete"
        title = Str_Of(col.title)
        if folder <> invalid then title = Str_Of(folder.title)
        Sheet_Open({ title: title, items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Eliminar"), danger: true }], side: true }, "colTvDelete", data)
    else if choice = "addSource" and folder <> invalid
        items = []
        for i = 0 to m.catalogs.Count() - 1
            c = m.catalogs[i]
            if c.needsExtra <> true or (Str_Of(c.filter) = "genre" and type(c.genres) = "roArray" and c.genres.Count() > 0) then items.Push({ id: "c:" + i.ToStr(), label: c.name + "  ·  " + c.addon })
        end for
        items.Push({ id: "no", label: L("Volver") })
        Sheet_Open({ title: L("Catálogos"), items: items, side: true }, "colTvSource", data)
    else if choice = "pinCol" or choice = "hideTitle" or choice = "focusGifEnabled" or choice = "shape"
        value = invalid
        field = choice
        if choice = "pinCol"
            field = "pinToTop"
            value = not Bool_Of(col.pinToTop, false)
        else if choice = "shape"
            field = "tileShape"
            value = "POSTER"
            if UCase(Str_Of(folder.tileShape)) = "POSTER" then value = "LANDSCAPE"
            if UCase(Str_Of(folder.tileShape)) = "LANDSCAPE" or UCase(Str_Of(folder.tileShape)) = "WIDE" then value = "SQUARE"
        else
            value = not Bool_Of(folder[choice], choice = "focusGifEnabled")
        end if
        ColTv_Task({ col: cid, folder: fid, op: "tvField", field: field, value: value })
    else if choice = "up" or choice = "down"
        delta = 1
        if choice = "up" then delta = -1
        op = "moveCol"
        if folder <> invalid then op = "moveFolder"
        ColTv_Task({ col: cid, folder: fid, op: op, delta: delta })
    else
        key = choice
        label = ""
        text = ""
        if choice = "addCol" then label = L("Nueva colección")
        if choice = "addFolder" then label = L("Nueva carpeta")
        if choice = "rename"
            label = L("Cambiar nombre")
            key = "title"
        end if
        if choice = "backdropImageUrl" then label = L("Imagen de fondo")
        for each pair in ColTv_Fields()
            if choice = pair[0] then label = pair[1]
        end for
        if folder <> invalid then text = Str_Of(folder[key]) else if col <> invalid then text = Str_Of(col[key])
        if label <> "" then showKeyboard("colTv", label, text, { col: cid, folder: fid, field: key })
    end if
    return true
end function

sub ColTv_Keyboard(text as string, data as object)
    if data.field = "lookup"
        ColSearch_Query(text, data)
        return
    else if data.field = "discoverTitle"
        data.title = text.Trim()
        if data.title = "" then ColTv_Show(data.col, data.folder) else ColSearch_Custom(data)
        return
    else if data.field = "filter"
        data.filters[data.filter] = text.Trim()
        ColSearch_Custom(data)
        return
    else if data.field = "sourceTitle"
        data.value = text
        ColTv_SourceEdit(data, "title")
        return
    end if
    op = "tvField"
    if data.field = "addCol" or data.field = "addFolder" then op = data.field
    ColTv_Task({ col: data.col, folder: data.folder, op: op, field: data.field, title: text.Trim(), value: text.Trim() })
end sub

function ColTv_Find(list as dynamic, id as string) as integer
    if type(list) <> "roArray" or id = "" then return -1
    for i = 0 to list.Count() - 1
        if type(list[i]) = "roAssociativeArray" and Str_Any(list[i].id) = id then return i
    end for
    return -1
end function

function ColTv_Sources(folder as object) as object
    if type(folder.sources) = "roArray" and folder.sources.Count() > 0 then return folder.sources
    if type(folder.catalogSources) = "roArray" then return folder.catalogSources
    return []
end function

sub ColTv_SourceEdit(data as object, action as string)
    ColTv_Task({ col: data.col, folder: data.folder, op: "tvSourceEdit", action: action, index: data.index, key: data.key, value: data.value, delta: data.delta })
end sub
