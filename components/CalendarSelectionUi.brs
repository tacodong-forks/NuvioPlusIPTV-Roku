sub Cal_ApplyReceived(who as object, incoming as object)
    if not SSC_Current(SSync_Now(), who) then return
    if incoming.follows = invalid and incoming.hidden = invalid then return
    saved = Cal_Selections(who.pid)
    before = FormatJson(saved)
    base = Cal_SelectionMap(saved.received[who.uid])
    for each kind in ["follows", "hidden"]
        if incoming[kind] = invalid then continue for
        r = Cal_SelectionMerge(saved[kind], base[kind], incoming[kind])
        saved[kind] = r.local
        base[kind] = r.base
    end for
    saved.received[who.uid] = base
    if before = FormatJson(saved) then return
    if not SCR_Fits({ follows: saved.follows, hidden: saved.hidden }, St_Get("calendarSelections_" + who.pid, invalid)) then return
    Cal_SaveSelections(who.pid, saved)
    if m.page = "calendar" then Cal_Load(false)
end sub

sub Cal_SelectionMenu(item as dynamic)
    pid = Str_Of(St_ActiveProfile().id)
    saved = Cal_Selections(pid)
    menu = [{ id: "refresh", label: L("Actualizar") }]
    if item <> invalid
        if saved.follows.DoesExist(item.id)
            menu.Push({ id: "unfollow", label: L("Dejar de seguir") })
        else
            menu.Push({ id: "follow", label: L("Seguir") })
        end if
        menu.Push({ id: "hide", label: L("Ocultar de Calendario") })
    end if
    menu.Push({ id: "manage", label: L("Selecciones de Calendario") })
    Sheet_Open({ title: L("Calendario"), items: menu, side: true }, "calSelection", { pid: pid, item: item })
end sub

function Cal_SelectionSheet(handler as string, choice as string, data as dynamic) as boolean
    if handler <> "calSelection" and handler <> "calManage" then return false
    if data.pid = Str_Of(St_ActiveProfile().id)
        saved = Cal_Selections(data.pid)
        if choice = "manage" and handler = "calSelection"
            rows = []
            for each id in saved.hidden
                rows.Push({ id: "h:" + id, label: L("Mostrar en Calendario") + ": " + saved.hidden[id].name })
            end for
            for each id in saved.follows
                rows.Push({ id: "f:" + id, label: L("Dejar de seguir") + ": " + saved.follows[id].name })
            end for
            if rows.Count() = 0 then rows.Push({ id: "", label: L("No hay selecciones de Calendario") })
            Sheet_Open({ title: L("Selecciones de Calendario"), items: rows, side: true }, "calManage", { pid: data.pid })
            return true
        end if
        before = FormatJson(saved)
        if handler = "calManage"
            if Left(choice, 2) = "h:" then Cal_SelectionEdit(saved, "hidden", Mid(choice, 3), invalid)
            if Left(choice, 2) = "f:" then Cal_SelectionEdit(saved, "follows", Mid(choice, 3), invalid)
        else if choice = "refresh"
            Cal_Load(true)
        else if data.item <> invalid
            e = data.item
            if choice = "follow" then Cal_SelectionEdit(saved, "follows", e.id, { id: e.id, name: e.name, poster: e.poster, kind: e.kind })
            if choice = "unfollow" then Cal_SelectionEdit(saved, "follows", e.id, invalid)
            if choice = "hide" then Cal_SelectionEdit(saved, "hidden", e.id, { id: e.id, name: e.name })
        end if
        if before <> FormatJson(saved)
            Cal_SaveSelections(data.pid, saved)
            Cal_Load(false)
        end if
    end if
    focusCurrent()
    return true
end function
