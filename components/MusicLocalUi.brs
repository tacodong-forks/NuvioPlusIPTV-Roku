sub Music_LocalMenu(it as object)
    lists = MuSt_List("Playlists")
    items = []
    if it.kind = "local"
        items = [{ id: "rename", label: L("Cambiar nombre") }, { id: "up", label: L("Mover arriba") }, { id: "down", label: L("Mover abajo") }, { id: "delete", label: L("Eliminar la lista"), danger: true }]
    else
        for each list in lists
            items.Push({ id: "add:" + list.id, label: list.t })
        end for
        items.Push({ id: "new", label: L("Nueva lista de reproducción") })
        if Str_Of(it.localId) <> ""
            items.Push({ id: "songUp", label: L("Mover arriba") })
            items.Push({ id: "songDown", label: L("Mover abajo") })
            items.Push({ id: "remove", label: L("Quitar de la lista"), danger: true })
        end if
    end if
    Sheet_Open({ title: L("Tus listas de reproducción"), side: true, items: items }, "musicLocal", { item: it, pid: m.musicFor })
end sub

sub Music_LocalSaved(lists as object)
    if not MuSt_SavePlaylists(lists)
        Toast_Show(L("No hay espacio para guardar la lista."))
        return
    end if
    if m.music <> invalid then m.music.callFunc("MuS_Do", { act: "localChanged" })
end sub

function Music_LocalSheet(handler as string, choice as string, data as object) as boolean
    if data.pid <> Str_Of(St_ActiveProfile().id) then return false
    it = data.item
    lists = MuSt_List("Playlists")
    if choice = "new" or choice = "rename"
        m.musicLocalEdit = { pid: data.pid, item: it, edit: choice }
        title = L("Nueva lista de reproducción")
        text = ""
        if choice = "rename"
            title = L("Cambiar nombre")
            text = it.t
        end if
        showKeyboard("musicLocal", title, text, {})
        return true
    else if choice = "delete" or choice = "remove"
        label = L("Eliminar la lista")
        if choice = "remove" then label = L("Quitar de la lista")
        Sheet_Open({ title: label, side: true, focus: 0, items: [{ id: "cancel", label: L("Cancelar") }, { id: "yes:" + choice, label: label, danger: true }] }, "musicLocalConfirm", data)
        return true
    else if Left(choice, 4) = "add:"
        at = Nu_IndexOf(lists, Mid(choice, 5))
        if at >= 0 and Nu_IndexOf(lists[at].songs, it.id) < 0
            lists[at].songs.Push(Mu_LocalSong(it))
            Music_LocalSaved(lists)
        end if
    else if it.kind = "local"
        at = Nu_IndexOf(lists, it.id)
        if at < 0 then return false
        changed = false
        if choice = "up" then changed = Mu_LocalMove(lists, at, -1)
        if choice = "down" then changed = Mu_LocalMove(lists, at, 1)
        if handler = "musicLocalConfirm" and choice = "yes:delete"
            lists.Delete(at)
            changed = true
        end if
        if changed then Music_LocalSaved(lists)
    else if Str_Of(it.localId) <> ""
        at = Nu_IndexOf(lists, it.localId)
        if at < 0 then return false
        songs = lists[at].songs
        index = Nu_IndexOf(songs, it.id)
        changed = false
        if choice = "songUp" then changed = Mu_LocalMove(songs, index, -1)
        if choice = "songDown" then changed = Mu_LocalMove(songs, index, 1)
        if handler = "musicLocalConfirm" and choice = "yes:remove" and index >= 0
            songs.Delete(index)
            changed = true
        end if
        if changed then Music_LocalSaved(lists)
    end if
    return false
end function

sub Music_LocalKeyboard(text as string)
    edit = m.musicLocalEdit
    m.musicLocalEdit = invalid
    if edit = invalid or edit.pid <> Str_Of(St_ActiveProfile().id) or text.Trim() = "" then return
    lists = MuSt_List("Playlists")
    name = Left(text.Trim(), 64)
    if edit.edit = "rename"
        at = Nu_IndexOf(lists, edit.item.id)
        if at < 0 then return
        lists[at].t = name
    else
        list = { id: CreateObject("roDeviceInfo").GetRandomUUID(), t: name, songs: [] }
        if edit.item.kind = "song" then list.songs.Push(Mu_LocalSong(edit.item))
        lists.Push(list)
    end if
    Music_LocalSaved(lists)
end sub
