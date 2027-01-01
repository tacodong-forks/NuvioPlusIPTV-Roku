sub LiveMembership_Ask(data as object, kind as string)
    m.liveBulk = { kind: kind, edits: {}, pid: Iptv_Pid() }
    m.livePage.command = { action: "membershipPage", kind: data.kind, group: Str_Of(data.group), src: Str_Of(data.src), offset: 0 }
end sub

sub LiveMembership_SheetPage(ev as object)
    if m.liveBulk = invalid or m.liveBulk.pid <> Iptv_Pid() then return
    items = []
    for i = 0 to ev.items.Count() - 1
        row = ev.items[i]
        checked = row.fav and m.liveBulk.kind = "favorites"
        if m.liveBulk.edits.DoesExist(row.key) then checked = m.liveBulk.edits[row.key]
        items.Push({ id: "c:" + i.ToStr(), label: row.title, checked: checked })
    end for
    if ToInt(ev.cmd.offset, 0) > 0 then items.Push({ id: "previous", label: L("Anterior") })
    if ev.more then items.Push({ id: "next", label: L("Siguiente") })
    items.Push({ id: "save", label: L("Guardar") })
    title = L("Elegir favoritos")
    if m.liveBulk.kind = "copy" then title = L("Copiar varios canales")
    Sheet_Open({ title: title, items: items, focus: ToInt(ev.focus, 0) }, "liveBulk", ev)
end sub

sub LiveMembership_Target(keys as object)
    items = [{ id: "new", label: L("Nuevo grupo") }]
    groups = Iptv_Store("CustomGroups")
    for each id in groups
        items.Push({ id: id, label: Str_Of(groups[id].name) })
    end for
    Sheet_Open({ title: L("Copiar a grupo"), items: items, side: true }, "liveCopyTarget", { keys: keys, pid: Iptv_Pid() })
end sub

sub LiveMembership_Save(data as object, id as string, name as string)
    if Iptv_Pid() <> data.pid then return
    groups = Iptv_Store("CustomGroups")
    if id = ""
        if name.Trim() = "" then return
        id = "custom:" + CreateObject("roDeviceInfo").GetRandomUUID()
        groups[id] = { name: name.Trim(), keys: [] }
    end if
    if groups[id] = invalid then return
    groups[id].keys = LiveMembership_Append(groups[id].keys, data.keys)
    Order_SaveCustom(groups)
end sub

sub Order_SaveCustom(groups as object)
    SCR_LocalMembership(Iptv_Pid(), "groups", groups)
    Iptv_SaveStore("CustomGroups", groups)
    if m.livePage <> invalid then m.livePage.command = { action: "customChanged" }
end sub

function LiveMembership_Choice(handler as string, choice as string, data as dynamic) as boolean
    if handler = "liveBulk"
        if m.liveBulk = invalid or Iptv_Pid() <> m.liveBulk.pid then return true
        if Left(choice, 2) = "c:"
            idx = Mid(choice, 3).ToInt()
            row = data.items[idx]
            selected = row.fav and m.liveBulk.kind = "favorites"
            if m.liveBulk.edits.DoesExist(row.key) then selected = m.liveBulk.edits[row.key]
            m.liveBulk.edits[row.key] = not selected
            data.focus = idx
            LiveMembership_SheetPage(data)
            return true
        else if choice = "next" or choice = "previous"
            offset = ToInt(data.cmd.offset, 0) + 40
            if choice = "previous" then offset = offset - 80
            data.cmd.offset = offset
            m.livePage.command = data.cmd
            return true
        else if choice = "save"
            if m.liveBulk.kind = "favorites"
                m.livePage.command = { action: "bulkFavorites", edits: m.liveBulk.edits }
            else
                keys = []
                for each key in m.liveBulk.edits
                    if m.liveBulk.edits[key] then keys.Push(key)
                end for
                LiveMembership_Target(keys)
                return true
            end if
        end if
    else if handler = "liveCopyTarget"
        if choice = "new"
            showKeyboard("liveCustomName", L("Nuevo grupo"), "", data)
            return true
        else if choice <> ""
            LiveMembership_Save(data, choice, "")
        end if
    else if handler = "liveDeleteCustom"
        if choice = "yes" and Iptv_Pid() = data.pid
            groups = Iptv_Store("CustomGroups")
            groups.Delete(data.id)
            Order_SaveCustom(groups)
        end if
    else
        return false
    end if
    Live_FocusBack()
    return true
end function
