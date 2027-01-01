sub LivePlus_Group(ev as object)
    items = []
    kind = Str_Of(ev.kind)
    if kind = "list"
        lst = Source_Get(Str_Of(ev.src))
        if lst <> invalid and Iptv_Mine(lst)
            items.Push({ id: "playlistName", label: L("Cambiar nombre") })
            if lst.type = "addon"
                items.Push({ id: "addonGuide", label: L("Coincidencia de guía"), checked: Bool_Of(lst.guideMatch, true) })
                items.Push({ id: "addonUpdate", label: L("Actualizar ahora") })
            end if
        end if
    else if kind = "recent"
        items.Push({ id: "clearRecent", label: L("Borrar vistos recientemente"), danger: true })
    else if kind = "g"
        if ev.fav then items.Push({ id: "fav", label: L("Quitar de grupos favoritos") }) else items.Push({ id: "fav", label: L("Agregar a grupos favoritos") })
        items.Push({ id: "renameGroup", label: L("Cambiar nombre") })
        items.Push({ id: "up", label: L("Mover arriba") })
        items.Push({ id: "down", label: L("Mover abajo") })
        items.Push({ id: "top", label: L("Mover al principio") })
        items.Push({ id: "bottom", label: L("Mover al final") })
        Order_GroupItems(items, ev)
    end if
    if kind = "g" or kind = "all"
        items.Push({ id: "bulkFavorites", label: L("Elegir favoritos") })
        items.Push({ id: "bulkCopy", label: L("Copiar varios canales") })
    else if kind = "custom"
        items.Push({ id: "deleteCustom", label: L("Eliminar grupo"), danger: true })
    end if
    if kind <> "list"
        items.Push({ id: "newCustom", label: L("Nuevo grupo") })
        items.Push({ id: "sortGroups", label: L("Orden de categorías") })
        items.Push({ id: "manage", label: L("Gestionar visibilidad") })
        items.Push({ id: "mergeStations", label: L("Agrupar canales duplicados"), checked: Bool_Of(Iptv_Prefs().mergeStations, false) })
    end if
    if kind = "g"
        if ev.hasPin and not ev.auto
            if ev.locked then items.Push({ id: "lock", label: L("Quitar el bloqueo con PIN") }) else items.Push({ id: "lock", label: L("Bloquear con PIN") })
        end if
        items.Push({ id: "hide", label: L("Ocultar grupo") })
    end if
    items.Push({ id: "close", label: L("Cerrar") })
    title = Str_Of(ev.title)
    if title = "" then title = Str_Of(ev.group)
    Sheet_Open({ title: Str_Group(title), items: items, side: true }, "liveGroup", ev)
end sub

sub LivePlus_Visibility(data as object)
    items = []
    channels = Iptv_Store("Hidden")
    groups = Iptv_Store("HiddenGroups")
    if LiveAccess_HiddenCount(channels, groups) > 0 then items.Push({ id: "all", label: L("Mostrar todo") })
    for each entry in data.items
        items.Push({ id: "g:" + (items.Count()).ToStr(), label: entry.title, checked: entry.shown, group: entry })

    end for
    if data.items.Count() = 0
        for each key in groups
            if groups[key] = true
                entry = LiveAccess_HiddenItem(key)
                title = entry.group
                lst = Source_Get(entry.src)
                if lst <> invalid then title = title + "  ·  " + Str_Of(lst.name)
                items.Push({ id: "h:" + items.Count().ToStr(), label: title, stored: key, checked: false })
            end if
        end for
    end if
    names = Iptv_Store("Names")
    if type(data.names) = "roAssociativeArray" then names.Append(data.names)
    for each key in channels
        label = Str_Of(names[key])
        if label = "" then label = key
        items.Push({ id: "c:" + items.Count().ToStr(), label: label, stored: key, checked: false })
    end for
    items.Push({ id: "close", label: L("Listo") })
    focus = ToInt(data.at, 0)
    if focus >= items.Count() then focus = items.Count() - 1
    Sheet_Open({ title: L("Gestionar visibilidad"), items: items, focus: focus }, "liveVisibility", { items: items, live: data.live, names: data.names })
end sub

sub LivePlus_Confirm(title as string, label as string, handler as string, data as object)
    Sheet_Open({ title: title, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes", label: label, danger: true }], focus: 0, side: true }, handler, data)
end sub

function LivePlus_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if LiveMembership_Choice(handler, choice, data) then return true
    if handler = "liveList" and (choice = "listUp" or choice = "listDown")
        lists = Live_Lists()
        delta = 1
        if choice = "listUp" then delta = -1
        for i = 0 to lists.Count() - 1
            if lists[i].id = data.id and Iptv_Mine(lists[i])
                j = i + delta
                if j >= 0 and j < lists.Count()
                    other = lists[j]
                    lists[j] = lists[i]
                    lists[i] = other
                    Live_SaveLists(lists)
                    refreshSettings()
                end if
                exit for
            end if
        end for
        focusCurrent()
    else if handler = "liveList" and choice = "remove"
        lst = Source_Get(Str_Of(data.id))
        if lst <> invalid and Iptv_Mine(lst)
            LivePlus_Confirm(Str_Of(lst.name), L("Quitar lista"), "liveRemoveConfirm", { id: lst.id, pid: Iptv_Pid() })
        else
            focusCurrent()
        end if
    else if handler = "liveRemoveConfirm"
        if choice = "yes" and Iptv_Pid() = data.pid
            lists = Live_Lists()
            for i = 0 to lists.Count() - 1
                lst = lists[i]
                if lst.id = data.id and Iptv_Mine(lst)
                    SSync_NoteRemoved(lst)
                    lists.Delete(i)
                    Live_SaveLists(lists)
                    refreshSettings()
                    exit for
                end if
            end for
        end if
        focusCurrent()
    else if handler = "liveGroup" and Left(choice, 5) <> "order"
        cmd = { action: "group", group: Str_Of(data.group), src: Str_Of(data.src), what: choice }
        if choice = "bulkFavorites" or choice = "bulkCopy"
            kind = "favorites"
            if choice = "bulkCopy" then kind = "copy"
            LiveMembership_Ask(data, kind)
            return true
        else if choice = "newCustom"
            showKeyboard("liveCustomName", L("Nuevo grupo"), "", { keys: [], pid: Iptv_Pid() })
            return true
        else if choice = "deleteCustom"
            LivePlus_Confirm(Str_Of(data.title), L("Eliminar grupo"), "liveDeleteCustom", { id: data.group, pid: Iptv_Pid() })
            return true
        else if choice = "renameGroup"
            showKeyboard("liveGroupName", L("Cambiar nombre"), Str_Of(data.title), cmd)
            return true
        else if choice = "addonGuide"
            lst = Source_Get(Str_Of(data.src))
            if lst <> invalid and Iptv_Mine(lst) then Source_Set(lst.id, "guideMatch", not Bool_Of(lst.guideMatch, true))
        else if choice = "addonUpdate"
            m.livePage.command = { action: "refresh" }
        else if choice = "mergeStations"
            Iptv_SetPref("mergeStations", not Bool_Of(Iptv_Prefs().mergeStations, false))
            m.livePage.command = { action: "refresh" }
        else if choice = "playlistName"
            showKeyboard("livePlaylistName", L("Cambiar nombre"), Str_Of(data.group), cmd)
            return true
        else if choice = "clearRecent"
            LivePlus_Confirm(L("Vistos recientemente"), L("Borrar vistos recientemente"), "liveClearRecent", { pid: Iptv_Pid() })
            return true
        else if choice = "sortGroups"
            LivePlus_Sort("liveGroupSort", L("Orden de categorías"), Str_Of(Iptv_Prefs().groupSort), ["", "az", "za"])
            return true
        else if choice = "lock" and data.locked
            Live_PinAsk(Str_Of(data.group), cmd)
            return true
        else if choice <> "close" and choice <> ""
            m.livePage.command = cmd
        end if
        Live_FocusBack()
    else if handler = "liveClearRecent"
        if choice = "yes" and Iptv_Pid() = data.pid then m.livePage.command = { action: "group", what: "clearRecent" }
        Live_FocusBack()
    else if handler = "liveVisibility"
        mode = Left(choice, 2)
        if mode = "g:"
            i = Mid(choice, 3).ToInt()
            it = data.items[i].group
            if m.livePage <> invalid then m.livePage.command = { action: "group", what: "hide", group: it.group, src: it.src, manage: true, at: i }
        else if mode = "h:" or mode = "c:" or choice = "all"
            channels = Iptv_Store("Hidden")
            groups = Iptv_Store("HiddenGroups")
            index = Mid(choice, 3).ToInt()
            if choice = "all"
                LiveAccess_Restore(channels, groups, "all", "")
            else if mode = "c:"
                LiveAccess_Restore(channels, groups, "channel", data.items[index].stored)
            else
                LiveAccess_Restore(channels, groups, "group", data.items[index].stored)
            end if
            Iptv_SaveStore("Hidden", channels)
            Iptv_SaveStore("HiddenGroups", groups)
            if m.settingsOpen then refreshSettings()
            if m.livePage <> invalid then m.livePage.command = { action: "visibilityChanged", reopen: data.live, at: index }
            if data.live <> true then LivePlus_Visibility({ items: [], at: index, names: data.names })
            return true
        end if
        Live_FocusBack()
    else if handler = "liveGroupSort" or handler = "liveVodSort"
        if Left(choice, 2) = "s:"
            pref = "groupSort"
            if handler = "liveVodSort" then pref = "vodDefaultSort"
            Iptv_SetPref(pref, Mid(choice, 3))
            Live_PrefsChanged()
            if handler = "liveVodSort"
                St_Remove("vodSort_" + Iptv_Pid())
                LivePlus_VodChanged()
            end if
        end if
        Live_FocusBack()
    else if handler = "liveVodHide"
        if choice = "yes" and Iptv_Pid() = data.pid
            hidden = Iptv_Store("VodHidden")
            hidden[data.key] = true
            Iptv_SaveStore("VodHidden", hidden)
            LivePlus_VodChanged()
        end if
        focusCurrent()
    else if handler = "liveVodRestore"
        if choice = "yes"
            Iptv_SaveStore("VodHidden", {})
            LivePlus_VodChanged()
            refreshSettings()
        end if
        focusCurrent()
    else
        return false
    end if
    return true
end function

function LivePlus_Keyboard(kind as string, text as string, data as dynamic) as boolean
    if kind = "liveCustomName"
        LiveMembership_Save(data, "", text)
        Live_FocusBack()
        return true
    else if kind = "liveGroupName"
        data.what = "rename"
        data.name = text.Trim()
        m.livePage.command = data
        Live_FocusBack()
        return true
    else if kind = "livePlaylistName"
        if text.Trim() <> "" then Source_Set(Str_Of(data.src), "name", text.Trim())
        Live_FocusBack()
        return true
    end if
    return false
end function

sub LivePlus_Sort(handler as string, title as string, current as string, ids as object)
    names = BrowseVod_SortNames()
    items = []
    focus = 0
    for each id in ids
        if id = current then focus = items.Count()
        items.Push({ id: "s:" + id, label: names[id], checked: id = current })
    end for
    Sheet_Open({ title: title, items: items, focus: focus, side: true }, handler, {})
end sub

function LivePlus_VodGroup(pr as object, lists as object) as object
    rows = [Set_Row("liveVodRefresh", L("Actualizar películas y series ahora"), "", "")]
    for each lst in lists
        if Str_Of(lst.type) = "m3u" or Source_IsXtream(lst)
            if Iptv_Mine(lst) and not Source_SportsOnly(lst)
                label = L("Películas y series de {n}").Replace("{n}", Str_Of(lst.name))
                rows.Push(Set_Toggle("liveVodSource:" + lst.id, label, "", Source_ImportVod(lst)))
            end if
        end if
    end for
    names = BrowseVod_SortNames()
    rows.Push(Set_Row("liveVodSort", L("Orden predeterminado"), "", names[Str_Of(pr.vodDefaultSort)]))
    rows.Push(Set_Toggle("liveSet:vodMerge", L("Combinar duplicados"), "", Bool_Of(pr.vodMerge, true)))
    rows.Push(Set_Toggle("liveSet:vod_hide_non_english", L("Ocultar títulos que no están en inglés"), "", Bool_Of(pr.vod_hide_non_english, false)))
    rows.Push(Set_Toggle("liveSet:on_demand_play_direct", L("Reproducir directamente desde mi proveedor"), "", Bool_Of(pr.on_demand_play_direct, false)))
    rows.Push(Set_Toggle("liveSet:on_demand_addon_posters", L("Usar carteles de mis addons"), "", Bool_Of(pr.on_demand_addon_posters, true)))
    rows.Push(Set_Row("liveVodRestore", L("Mostrar categorías ocultas"), "", Iptv_Store("VodHidden").Count().ToStr()))
    return Set_Group("onDemand", L("Bajo demanda"), rows)
end function

function LivePlus_Row(row as string) as boolean
    if row = "liveVodRefresh"
        if m.livePage <> invalid then m.livePage.command = { action: "refresh" }
        if Bool_Of(Iptv_Prefs().updateBanners, true) then Toast_Show(L("Actualizando canales y guía..."))
    else if Left(row, 14) = "liveVodSource:"
        lst = Source_Get(Mid(row, 15))
        if lst <> invalid and Iptv_Mine(lst) then Source_Set(lst.id, "importVod", not Source_ImportVod(lst))
        LivePlus_VodChanged()
    else if row = "liveVodSort"
        LivePlus_Sort("liveVodSort", L("Orden predeterminado"), Str_Of(Iptv_Prefs().vodDefaultSort), ["", "az", "za", "new", "old"])
    else if row = "liveVodRestore"
        LivePlus_Confirm(L("Mostrar categorías ocultas"), L("Mostrar"), "liveVodRestore", {})
    else
        return false
    end if
    return true
end function

sub LivePlus_VodChanged()
    if not Live_On() or m.vodHome = invalid or m.vodGrid = invalid then return
    if Str_Of(m.vodPid) <> Iptv_Pid()
        BrowseVod_Profile()
        return
    end if
    m.vodSig = ""
    m.vodCat = invalid
    m.needsReload = true
    BrowseVod_Stop()
    m.vodGroups = []
    if m.vodHome <> invalid then m.vodHome.content = invalid
    if m.vodGrid <> invalid then m.vodGrid.content = invalid
    BrowseVod_ReadGroups()
end sub
