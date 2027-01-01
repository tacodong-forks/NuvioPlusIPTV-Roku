sub Personal_Task(req as object, state as object)
    if m.personalTask <> invalid then return
    source = Track_LibSource(St_Integrations())
    if source <> "trakt" and source <> "mdblist" then return
    req.source = source
    req.pid = St_ActiveProfile().id
    task = CreateObject("roSGNode", "BrowseLibraryTask")
    m.personalTask = task
    m.personalState = state
    task.personalLists = req
    task.observeField("result", "onPersonalLists")
    Sheet_Open({ title: L("Administrar listas"), subtitle: L("Cargando..."), items: [{ id: "close", label: L("Cancelar") }], side: true }, "personalLoading", state)
    task.control = "RUN"
end sub

sub onPersonalLists(event as object)
    if m.personalTask = invalid or not event.getRoSGNode().isSameNode(m.personalTask) then return
    m.personalTask = invalid
    result = event.getData()
    if result.pid <> St_ActiveProfile().id then return
    if not m.sheet.visible or m.sheetHandler <> "personalLoading" then return
    state = m.personalState
    if result.saved = true then Progress_Soon()
    if m.page <> "library" and (not m.detailsOpen and m.page <> state.page) then return
    if state.fromDetails = true and (not m.detailsOpen or m.ctx.metaId <> state.titleId) then return
    if result.ok <> true
        showMessage(L("Administrar listas"), L("No se pudo sincronizar"))
        return
    end if
    state.lists = result.rows
    state.source = result.source
    state.memberships = result.memberships
    Personal_Show(state)
end sub

sub Personal_Show(state as object)
    items = []
    draft = state.draft
    if type(draft) = "roAssociativeArray"
        name = Str_Of(draft.name)
        if name = "" then name = L("Nombre de la lista")
        items.Push({ id: "name", label: name })
        for each privacy in [["private", L("Privada")], ["public", L("Pública")], ["friends", L("Solo amigos")]]
            if privacy[0] <> "friends" or state.source = "trakt" then items.Push({ id: "p:" + privacy[0], label: privacy[1], checked: draft.privacy = privacy[0] })
        end for
        if Str_Of(draft.name).Trim() <> "" then items.Push({ id: "save", label: L("Guardar") })
        if draft.id > 0 and state.source = "trakt"
            at = Personal_Index(state.lists, draft.id)
            if at > 0 then items.Push({ id: "up", label: L("Subir") })
            if at >= 0 and at < state.lists.Count() - 1 then items.Push({ id: "down", label: L("Bajar") })
        end if
        if draft.id > 0 then items.Push({ id: "delete", label: L("Eliminar"), danger: true })
        items.Push({ id: "parent", label: L("Volver") })
    else
        for each lst in state.lists
            key = lst.id.ToStr()
            checked = state.entry <> invalid and state.memberships[key] = true
            if state.entry <> invalid and not state.memberships.DoesExist(key)
                items.Push({ id: "unknown", label: lst.name, badge: L("Desconocido") })
            else
                items.Push({ id: "l:" + key, label: lst.name, checked: checked })
            end if
        end for
        if state.entry = invalid then items.Push({ id: "create", label: L("Nueva lista personal") })
        items.Push({ id: "close", label: L("Cerrar") })
    end if
    Sheet_Open({ title: L("Administrar listas"), items: items, side: true }, "personalLists", state)
end sub

function Personal_Index(rows as object, id as integer) as integer
    for i = 0 to rows.Count() - 1
        if rows[i].id = id then return i
    end for
    return -1
end function

function Personal_Choose(handler as string, choice as string, state as dynamic) as boolean
    if handler = "personalLoading"
        Personal_Cancel()
        focusCurrent()
        return true
    end if
    if handler <> "personalLists" and handler <> "personalDelete" and handler <> "personalRemove" then return false
    if handler = "personalRemove"
        if choice = "yes" then Personal_Task({ action: "member", id: state.removeId, add: false, entry: state.entry }, state) else Personal_Show(state)
    else if handler = "personalDelete"
        if choice = "yes"
            id = state.draft.id
            state.Delete("draft")
            Personal_Task({ action: "delete", id: id }, state)
        else
            Personal_Show(state)
        end if
    else if Left(choice, 2) = "l:"
        id = Mid(choice, 3).ToInt()
        if state.entry <> invalid
            if state.memberships[id.ToStr()] = true
                state.removeId = id
                Sheet_Open({ title: L("Administrar listas"), items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Eliminar"), danger: true }], side: true }, "personalRemove", state)
            else
                Personal_Task({ action: "member", id: id, add: true, entry: state.entry }, state)
            end if
        else
            at = Personal_Index(state.lists, id)
            if at >= 0
                state.draft = {}
                state.draft.Append(state.lists[at])
                Personal_Show(state)
            end if
        end if
    else if choice = "unknown"
        Personal_Show(state)
    else if choice = "create"
        state.draft = { id: 0, name: "", description: "", privacy: "private" }
        Personal_Show(state)
    else if choice = "name"
        showKeyboard("personalListName", L("Nombre de la lista"), Str_Of(state.draft.name), state)
    else if Left(choice, 2) = "p:"
        state.draft.privacy = Mid(choice, 3)
        Personal_Show(state)
    else if choice = "save"
        req = { action: "save" }
        req.Append(state.draft)
        state.Delete("draft")
        Personal_Task(req, state)
    else if choice = "delete"
        Sheet_Open({ title: state.draft.name, items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Eliminar"), danger: true }], side: true }, "personalDelete", state)
    else if choice = "up" or choice = "down"
        at = Personal_Index(state.lists, state.draft.id)
        other = at + 1
        if choice = "up" then other = at - 1
        if at >= 0 and other >= 0 and other < state.lists.Count()
            rank = []
            for each lst in state.lists
                rank.Push(lst.id)
            end for
            rank[at] = rank[other]
            rank[other] = state.draft.id
            Personal_Task({ action: "rank", rank: rank }, state)
        end if
    else if choice = "parent"
        state.Delete("draft")
        Personal_Show(state)
    else
        focusCurrent()
    end if
    return true
end function

function Personal_Available() as boolean
    source = Track_LibSource(St_Integrations())
    return source = "trakt" or source = "mdblist"
end function

sub Personal_Open(id as string, kind as string)
    entry = { id: id, kind: kind }
    Personal_Task({ action: "read", entry: entry }, { page: m.page, titleId: id, fromDetails: m.detailsOpen, entry: entry })
end sub

sub Personal_Cancel()
    if m.personalTask = invalid then return
    m.personalTask.unobserveField("result")
    m.personalTask.control = "STOP"
    m.personalTask = invalid
end sub
