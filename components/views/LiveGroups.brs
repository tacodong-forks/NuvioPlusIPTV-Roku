sub Groups_Init()
    m.groupPanel = m.top.findNode("groupPanel")
    m.gpTitle = m.top.findNode("gpTitle")
    m.gpHint = m.top.findNode("gpHint")
    m.gpRows = m.top.findNode("gpRows")
    m.gpTitle.text = L("Grupos")
    m.gpHint.text = L("OK elige  ·  * opciones del grupo")
    m.gpSel = 0
    m.gpTop = 0
    m.gpN = 8
    m.gpKind = ""
    m.gpNodes = []
    for r = 0 to 10
        g = m.gpRows.createChild("Group")
        ring = g.createChild("Poster")
        ring.uri = "pkg:/images/card.9.png"
        ring.translation = [-4, -4]
        ring.blendColor = m.accent
        bg = g.createChild("Poster")
        bg.uri = "pkg:/images/card.9.png"
        icon = g.createChild("Poster")
        icon.width = 26
        icon.height = 26
        lb = g.createChild("Label")
        lb.vertAlign = "center"
        lb.maxLines = 1
        Iptv_SetFont(lb, 24, false)
        cnt = g.createChild("Label")
        cnt.vertAlign = "center"
        cnt.horizAlign = "right"
        Iptv_SetFont(cnt, 22, false)
        m.gpNodes.Push({ g: g, ring: ring, bg: bg, icon: icon, lb: lb, cnt: cnt })
    end for
    Groups_Place("watch")
end sub

' "watch": a panel over the video. "guide": beside the listings, which move over.
' "channels": the first panel of the Channels page. Search stays in the first row
' of the last two.
sub Groups_Place(kind as string)
    if m.gpKind = kind then return
    m.gpKind = kind
    over = kind = "watch"
    for each id in ["gpBack", "gpTitle", "gpHint"]
        m.top.findNode(id).visible = over
    end for
    at = [45, 106]
    w = 345
    h = 66
    pitch = 80
    m.gpN = 11
    if kind = "guide"
        m.gpN = 8
        at = [151, 420]
        w = 424
        h = 79
        pitch = 91
    else if kind = "channels"
        at = [159, 235]
        w = 374
        h = 68
        pitch = 75
        m.gpN = 11
    end if
    m.gpRows.translation = at
    for r = 0 to m.gpNodes.Count() - 1
        n = m.gpNodes[r]
        y = r * pitch
        rh = h
        if not over then y = y - pitch
        if kind = "guide" and r = 0
            y = -66
            rh = 57
        end if
        n.g.translation = [0, y]
        n.ring.width = w + 8
        n.ring.height = rh + 8
        n.bg.width = w
        n.bg.height = rh
        n.icon.translation = [20, Int(rh / 2) - 13]
        n.lb.translation = [62, 0]
        n.lb.width = w - 160
        n.lb.height = rh
        n.cnt.translation = [w - 112, 0]
        n.cnt.width = 92
        n.cnt.height = rh
    end for
    m.gpTop = 0
end sub

sub Live_BuildGroups()
    Order_Stop()
    parts = Plist_Parts()
    total = 0
    for each p in parts
        p.total = p.to - p.from + 1
    end for
    for each k in m.hidden
        at = Key_At(k)
        p = invalid
        if at >= 0 then p = Plist_PartOf(parts, at)
        if p <> invalid
            g = m.allGroups[at]
            if g = invalid then g = ""
            if g = "" or not m.hiddenGroups.DoesExist(g) then p.total = p.total - 1
            if g <> "" and p.counts.DoesExist(g) then p.counts[g] = p.counts[g] - 1
        end if
    end for
    counts = {}
    order = []
    for each g in Order_Groups(m.gOrder)
        n = 0
        for each p in parts
            here = ToInt(p.counts[g], 0)
            n = n + here
            if m.hiddenGroups.DoesExist(g) then p.total = p.total - here
        end for
        if n > 0 and not m.hiddenGroups.DoesExist(g)
            counts[g] = n
            order.Push(g)
        end if
    end for
    for each p in parts
        total = total + p.total
    end for
    favCount = 0
    for each k in m.favOrder
        if Key_Has(k) and not m.hidden.DoesExist(k) then favCount = favCount + 1
    end for
    recentCount = 0
    for each k in Live_Recent()
        if Key_Has(k) and not m.hidden.DoesExist(k) then recentCount = recentCount + 1
    end for
    m.groups = [{ id: "fav", label: L("Favoritos"), count: favCount }, { id: "recent", label: L("Vistos recientemente"), count: recentCount }, { id: "all", label: L("Todos"), count: total }]
    m.groups.Unshift(LiveSearch_Group())
    for each g in order
        if m.favGroups.DoesExist(g) then m.groups.Push({ id: "g", label: g, count: counts[g], star: true, locked: m.locks.DoesExist(g) })
    end for
    for each p in parts
        shut = false
        src = ""
        if parts.Count() > 1
            src = p.id
            shut = m.plShut.DoesExist(src)
            m.groups.Push({ id: "list", src: src, label: Plist_Name(src), count: p.total, shut: shut })
        end if
        for each g in order
            ' The group on screen stays in a closed playlist.
            show = not shut or (g = Str_Of(m.groupLabel) and src = Str_Of(m.groupSrc))
            if show and ToInt(p.counts[g], 0) > 0 and not m.favGroups.DoesExist(g) then m.groups.Push({ id: "g", src: src, label: g, count: p.counts[g], star: false, locked: m.locks.DoesExist(g) })
        end for
    end for
    if m.groupLabel <> invalid
        m.groupIdx = Groups_FindLabel(m.groupLabel, Str_Of(m.groupSrc))
        if m.groupIdx < 0 then m.groupIdx = Groups_Find("all")
    end if
    if m.groupIdx >= m.groups.Count() then m.groupIdx = Groups_Find("all")
end sub

function Groups_Find(id as string) as integer
    for i = 0 to m.groups.Count() - 1
        if m.groups[i].id = id then return i
    end for
    return 0
end function

' Two playlists can have a group with the same name.
function Groups_FindLabel(label as string, src = "" as string) as integer
    first = -1
    for i = 0 to m.groups.Count() - 1
        grp = m.groups[i]
        if grp.label = label and grp.id <> "list"
            if Str_Of(grp.src) = src then return i
            if first < 0 then first = i
        end if
    end for
    return first
end function

function Groups_Initial() as integer
    if Bool_Of(m.prefs.lastGroup, true)
        last = Str_Of(St_Get("iptvLastGroup_" + St_ActiveProfile().id, ""))
        if last <> ""
            idx = Groups_FindLabel(last, Str_Of(St_Get("iptvLastSrc_" + St_ActiveProfile().id, "")))
            if idx >= 0 and not Bool_Of(m.groups[idx].locked, false) and m.groups[idx].count > 0 then return idx
        end if
    end if
    if m.favOrder.Count() > 0 then return Groups_Find("fav")
    return Groups_Find("all")
end function

sub Live_ApplyGroup(resetSel as boolean)
    Order_Stop()
    m.view = []
    if m.groups.Count() = 0 then Live_BuildGroups()
    if m.groupIdx >= m.groups.Count() then m.groupIdx = Groups_Find("all")
    grp = m.groups[m.groupIdx]
    m.groupLabel = grp.label
    m.groupSrc = Str_Of(grp.src)
    if grp.id = "fav"
        for each k in m.favOrder
            if Key_Has(k) and not m.hidden.DoesExist(k) then m.view.Push(Key_At(k))
        end for
    else if grp.id = "recent"
        for each k in Live_Recent()
            if Key_Has(k) and not m.hidden.DoesExist(k) then m.view.Push(Key_At(k))
        end for
    else
        hasHidden = m.hidden.Count() > 0
        keys = m.allKeys
        groups = m.allGroups
        if grp.id = "all"
            plain = not hasHidden and m.hiddenGroups.Count() = 0 and m.locks.Count() = 0
            first = 0
            last = m.all.Count() - 1 - Source_ExtraCount()
            now = Plist_Now()
            if now <> invalid
                first = now.from
                last = now.to
            end if
            for i = first to last
                if plain
                    m.view.Push(i)
                else if not (hasHidden and m.hidden.DoesExist(keys[i]))
                    g = groups[i]
                    if g = "" or (not m.hiddenGroups.DoesExist(g) and not (m.locks.DoesExist(g) and not m.unlocked.DoesExist(g))) then m.view.Push(i)
                end if
            end for
        else
            if m.gIndex = invalid
                idx = {}
                for i = 0 to groups.Count() - 1
                    g = groups[i]
                    list = idx[g]
                    if list = invalid
                        list = []
                        idx[g] = list
                    end if
                    list.Push(i)
                end for
                m.gIndex = idx
            end if
            list = m.gIndex[grp.label]
            if list <> invalid
                src = Str_Of(grp.src)
                if Plist_Now() <> invalid then src = m.plist
                for each i in Order_Channels(grp.label, Plist_Only(list, src))
                    if not (hasHidden and m.hidden.DoesExist(keys[i])) then m.view.Push(i)
                end for
            end if
        end if
    end if
    if resetSel
        m.sel = 0
        m.top0 = 0
    end if
    if m.sel >= m.view.Count() then m.sel = m.view.Count() - 1
    if m.sel < 0 then m.sel = 0
    Live_ClampTop()
    m.status.visible = false
    if not m.loaded
        m.status.text = L("Cargando canales...")
        m.status.visible = true
    else if m.all.Count() = 0
        m.status.text = L("Todavía no hay canales. Agrega una lista M3U o una cuenta Xtream en Ajustes → TV en vivo.")
        m.status.visible = true
    else if m.view.Count() = 0 and grp.id = "fav"
        m.status.text = L("Aún no tienes favoritos. Presiona * en un canal para agregarlo.")
        m.status.visible = true
    else if m.view.Count() = 0
        m.status.text = L("No hay canales en este grupo. Presiona Izquierda para elegir otro.")
        m.status.visible = true
    end if
    Live_AskGuide()
    Live_Render()
    Live_SchedulePreview()
end sub

sub Groups_Open()
    Live_BuildGroups()
    if m.groups.Count() = 0 then return
    m.zone = "groups"
    m.gpSel = m.groupIdx
    m.previewTimer.control = "stop"
    if m.mode = "watch"
        ' The channels stay beside the groups.
        Groups_Place("watch")
        m.overlay.visible = true
        m.ovList.translation = [405, 0]
        m.ovTimer.control = "stop"
        Overlay_Render()
        m.top.event = { action: "panel", on: true }
    else
        Groups_Place(m.tab)
        if m.tab = "guide" then m.gridBody.translation = [444, 0]
        Live_Render()
    end if
    m.groupPanel.visible = true
    Groups_Render()
end sub

sub Groups_Close()
    if m.zone <> "groups" then return
    m.zone = "grid"
    if m.mode = "watch"
        m.groupPanel.visible = false
        m.ovList.translation = [0, 0]
        m.top.event = { action: "panel", on: false }
        Overlay_Show()
        return
    end if
    m.groupPanel.visible = m.tab = "channels"
    m.gridBody.translation = [0, 0]
    Live_Render()
end sub

sub Groups_Render()
    ' Beside the guide and the channels, the first row is always the search.
    keep = 0
    if m.gpKind <> "watch" then keep = 1
    if m.gpSel >= keep and m.gpSel < m.gpTop + keep then m.gpTop = m.gpSel - keep
    if m.gpSel > m.gpTop + m.gpN - 1 then m.gpTop = m.gpSel - m.gpN + 1
    if m.gpTop < 0 then m.gpTop = 0
    for r = m.gpN to m.gpNodes.Count() - 1
        m.gpNodes[r].g.visible = false
    end for
    rest = "0x161616FF"
    if m.gpKind = "guide" then rest = Mui_Color("sheer")
    if m.gpKind = "channels" then rest = Mui_Color("card")
    for r = 0 to m.gpN - 1
        node = m.gpNodes[r]
        i = m.gpTop + r
        if keep = 1 and r = 0 then i = 0
        if i >= m.groups.Count()
            node.g.visible = false
        else
            grp = m.groups[i]
            node.g.visible = true
            groupLabel = Str_Group(Str_Of(grp.label))
            head = grp.id = "list"
            if head then groupLabel = UCase(groupLabel)
            node.cnt.text = ToInt(grp.count, 0).ToStr()
            icon = ""
            if grp.id = "search"
                node.cnt.text = ""
                if keep = 1 then groupLabel = L("Buscar")
                icon = "pkg:/images/ic_search.png"
            end if
            Cjk_Text(node.lb, groupLabel)
            if grp.id = "fav" or Bool_Of(grp.star, false) then icon = "pkg:/images/ic_star.png"
            if Bool_Of(grp.locked, false) and not m.unlocked.DoesExist(grp.label) then icon = "pkg:/images/ic_lock.png"
            if grp.id = "recent" then icon = "pkg:/images/ic_replay.png"
            if head
                icon = "pkg:/images/chev_down.png"
                if grp.shut then icon = "pkg:/images/chevron.png"
            end if
            node.icon.uri = icon
            node.icon.visible = icon <> ""
            focused = i = m.gpSel and m.zone = "groups"
            node.ring.visible = focused
            node.ring.blendColor = m.accent
            node.lb.color = "0xFFFFFFFF"
            node.cnt.color = Mui_Color("dim")
            if focused then node.cnt.color = "0xD1D1D1FF"
            node.icon.blendColor = "0xFFFFFFFF"
            if icon = "pkg:/images/ic_star.png" then node.icon.blendColor = Mui_Color("star")
            if focused
                node.bg.blendColor = Mui_Color("focus")
            else if head
                node.bg.blendColor = "0x00000000"
                node.lb.color = Mui_Color("dim")
                node.icon.blendColor = Mui_Color("dim")
            else if i = m.groupIdx
                node.bg.blendColor = Mui_Mix(Mui_Color("card"), m.accent, 0.2)
            else
                node.bg.blendColor = rest
            end if
        end if
    end for
end sub

function Groups_Key(key as string) as boolean
    n = m.groups.Count()
    if key = "up" and m.gpSel = 0 and m.mode <> "watch"
        Groups_Close()
        Top_Enter()
    else if key = "up" or key = "down"
        if key = "up" then m.gpSel = m.gpSel - 1 else m.gpSel = m.gpSel + 1
        if m.gpSel < 0 then m.gpSel = n - 1
        if m.gpSel >= n then m.gpSel = 0
        Groups_Render()
    else if key = "rewind" or key = "fastforward"
        if key = "rewind" then m.gpSel = m.gpSel - m.gpN else m.gpSel = m.gpSel + m.gpN
        if m.gpSel < 0 then m.gpSel = 0
        if m.gpSel >= n then m.gpSel = n - 1
        Groups_Render()
    else if key = "OK"
        Groups_Pick(m.gpSel)
    else if key = "left"
        if m.mode = "watch"
            Groups_Close()
        else
            Groups_Close()
            m.top.event = { action: "nav" }
        end if
    else if key = "back" and m.mode <> "watch"
        Groups_Close()
        m.top.event = { action: "nav" }
    else if key = "right" or key = "back"
        Groups_Close()
    else if key = "options"
        grp = m.groups[m.gpSel]
        if grp.id = "g"
            m.top.event = { action: "groupOptions", group: grp.label, fav: Bool_Of(grp.star, false), locked: Bool_Of(grp.locked, false), moved: Order_HasRuns(m.groupOrder, "list"), hasPin: Str_Of(m.prefs.pin) <> "" }
        end if
    end if
    return true
end function

sub Groups_Pick(idx as integer)
    if idx < 0 or idx >= m.groups.Count() then return
    grp = m.groups[idx]
    if grp.id = "search"
        LiveSearch_Open()
        return
    end if
    if grp.id = "list"
        Plist_Toggle(grp)
        return
    end if
    if Bool_Of(grp.locked, false) and not m.unlocked.DoesExist(grp.label)
        m.top.event = { action: "pin", group: grp.label }
        return
    end if
    m.groupIdx = idx
    St_Set("iptvLastGroup_" + St_ActiveProfile().id, grp.label)
    St_Set("iptvLastSrc_" + St_ActiveProfile().id, Str_Of(grp.src))
    Groups_Close()
    Live_ApplyGroup(true)
    if m.mode = "watch"
        m.sel = Watch_PlayingPos()
        m.ovSel = 0
        m.ovTop = 0
        Overlay_Show()
    end if
end sub

sub Groups_Command(cmd as object)
    what = Str_Of(cmd.what)
    label = Str_Of(cmd.group)
    if label = "" then return
    if what = "fav"
        st = Iptv_Store("FavGroups")
        if st.DoesExist(label) then st.Delete(label) else st[label] = true
        Iptv_SaveStore("FavGroups", st)
        m.favGroups = st
    else if what = "hide"
        st = Iptv_Store("HiddenGroups")
        if st.DoesExist(label) then st.Delete(label) else st[label] = true
        Iptv_SaveStore("HiddenGroups", st)
        m.hiddenGroups = st
    else if what = "lock"
        st = Iptv_Store("Locks")
        if st.DoesExist(label)
            st.Delete(label)
        else
            st[label] = true
            m.unlocked.Delete(label)
        end if
        Iptv_SaveStore("Locks", st)
        m.locks = st
    end if
    keep = m.groupLabel
    from = m.gpSel
    Live_BuildGroups()
    idx = Groups_FindLabel(keep, Str_Of(m.groupSrc))
    if idx < 0 or (Bool_Of(m.groups[idx].locked, false) and not m.unlocked.DoesExist(keep)) then idx = Groups_Find("all")
    m.groupIdx = idx
    Live_ApplyGroup(false)
    if m.zone = "groups"
        grp = m.groups[from]
        if grp <> invalid and grp.label = label then m.gpSel = from else m.gpSel = Groups_FindLabel(label)
        if m.gpSel < 0 then m.gpSel = m.groupIdx
        Groups_Render()
    end if
end sub
