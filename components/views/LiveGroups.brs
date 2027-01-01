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
        flag = g.createChild("Poster")
        flag.width = 24
        flag.height = 24
        lb = g.createChild("Label")
        lb.vertAlign = "center"
        lb.maxLines = 1
        Iptv_SetFont(lb, 24, false)
        cnt = g.createChild("Label")
        cnt.vertAlign = "center"
        cnt.horizAlign = "right"
        Iptv_SetFont(cnt, 22, false)
        m.gpNodes.Push({ g: g, ring: ring, bg: bg, icon: icon, flag: flag, lb: lb, cnt: cnt })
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
        n.flag.translation = [62, Int(rh / 2) - 12]
        n.groupWidth = w - 160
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
    m.groupAllowed = {}
    m.groupHasPin = Str_Of(m.prefs.pin) <> ""
    m.groupAutoLock = m.groupHasPin and Bool_Of(m.prefs.lockAdult, true)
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
            p.total = p.total - 1
            if g <> "" and p.counts.DoesExist(g) then p.counts[g] = p.counts[g] - 1
        end if
    end for
    names = Iptv_Store("GroupNames")
    order = Order_Groups(m.gOrder)
    if Str_Of(m.prefs.groupSort) = "az" or Str_Of(m.prefs.groupSort) = "za"
        order = []
        order.Append(m.gOrder)
        if m.prefs.groupSort = "az" then order.Sort("i") else order.Sort("ir")
    end if
    stars = []
    rest = []
    m.groupVisibility = []
    scoped = Iptv_Store("ScopedGroupOrder")
    for each p in parts
        src = Str_Of(p.id)
        isAddon = m.plAddons <> invalid and Bool_Of(m.plAddons[src], false)
        shut = (parts.Count() > 1 or isAddon) and m.plShut.DoesExist(src)
        section = []
        per = Order_Apply(order, scoped[src])
        for each g in per
            n = ToInt(p.counts[g], 0)
            if n < 1 then continue for
            id = LiveAccess_Key(src, g)
            title = Str_Of(names[id])
            if title = "" then title = g
            hide = LiveAccess_GroupFlag(m.hiddenGroups, src, g)
            if hide then p.total = p.total - n
            label = title
            if parts.Count() > 1 then label = title + "  ·  " + Plist_Name(src)
            m.groupVisibility.Push({ src: src, group: g, title: label, shown: not hide })
            if hide then continue for
            fav = LiveAccess_GroupFlag(m.favGroups, src, g)
            grp = { id: "g", src: src, label: g, title: title, count: n, star: fav, locked: Groups_Locked(src, g) }
            if fav
                grp.title = label
                stars.Push(grp)
            else if not shut or (g = Str_Of(m.groupLabel) and src = Str_Of(m.groupSrc))
                section.Push(grp)
            end if
        end for
        if p.total < 0 then p.total = 0
        total = total + p.total
        if parts.Count() > 1 or isAddon then rest.Push({ id: "list", src: src, label: Plist_Name(src), count: p.total, shut: shut })
        rest.Append(section)
    end for
    favCount = 0
    for each k in m.favOrder
        if Groups_VisibleKey(k) then favCount = favCount + 1
    end for
    recentCount = 0
    for each k in Live_Recent()
        if Groups_VisibleKey(k) then recentCount = recentCount + 1
    end for
    m.groups = [LiveSearch_Group(), { id: "fav", label: L("Favoritos"), count: favCount }, { id: "recent", label: L("Vistos recientemente"), count: recentCount }, { id: "all", label: L("Todos"), count: total }]
    m.customGroups = Iptv_Store("CustomGroups")
    for each id in m.customGroups
        group = m.customGroups[id]
        m.groups.Push({ id: "custom", label: id, title: group.name, count: group.keys.Count() })
    end for
    m.groups.Append(stars)
    m.groups.Append(rest)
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
    if src <> "" then return -1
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
    LiveView_Stop()
    m.liveViewRequest = invalid
    Order_Stop()
    m.view = []
    if m.groups.Count() = 0 then Live_BuildGroups()
    if m.groupIdx >= m.groups.Count() then m.groupIdx = Groups_Find("all")
    grp = m.groups[m.groupIdx]
    if Bool_Of(grp.locked, false) and not m.unlocked.DoesExist(LiveAccess_Key(Str_Of(grp.src), grp.label))
        m.groupIdx = Groups_Find("all")
        grp = m.groups[m.groupIdx]
    end if
    m.groupLabel = grp.label
    m.groupSrc = Str_Of(grp.src)
    if grp.id = "custom"
        for each key in m.customGroups[grp.label].keys
            if Groups_VisibleKey(key) then m.view.Push(Key_At(key))
        end for
    else if grp.id = "fav"
        for each k in m.favOrder
            if Groups_VisibleKey(k) then m.view.Push(Key_At(k))
        end for
    else if grp.id = "recent"
        for each k in Live_Recent()
            if Groups_VisibleKey(k) then m.view.Push(Key_At(k))
        end for
    else
        hasHidden = m.hidden.Count() > 0
        keys = m.allKeys
        groups = m.allGroups
        if grp.id = "all"
            plain = not hasHidden and m.hiddenGroups.Count() = 0 and m.locks.Count() = 0 and not Groups_AutoLock()
            first = 0
            last = m.all.Count() - 1 - Source_ExtraCount()
            now = Plist_Now()
            if now <> invalid
                first = now.from
                last = now.to
            end if
            if resetSel
                m.sel = 0
                m.top0 = 0
            end if
            if last >= first
                m.status.text = L("Cargando canales...")
                m.status.visible = Bool_Of(m.prefs.updateBanners, true)
                LiveView_Start(first, last, plain)
                Live_Render()
                return
            end if
        else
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
    LiveView_Render()
end sub

sub LiveView_Render()
    grp = m.groups[m.groupIdx]
    if m.sel >= m.view.Count() then m.sel = m.view.Count() - 1
    if m.sel < 0 then m.sel = 0
    Live_ClampTop()
    m.status.visible = false
    if not m.loaded
        m.status.text = L("Cargando canales...")
        m.status.visible = Bool_Of(m.prefs.updateBanners, true)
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
            text = Str_Of(grp.title)
            if text = "" then text = Str_Of(grp.label)
            groupLabel = Str_Group(text)
            head = grp.id = "list"
            if head then groupLabel = UCase(groupLabel)
            node.cnt.text = ToInt(grp.count, 0).ToStr()
            icon = ""
            if grp.id = "search"
                node.cnt.text = ""
                if keep = 1 then groupLabel = L("Buscar")
                icon = "pkg:/images/ic_search.png"
            end if
            flag = ""
            if grp.id = "g" and Bool_Of(m.prefs.modern_flags, true) then flag = Groups_Flag(grp.label)
            node.flag.visible = flag <> ""
            node.lb.translation = [62, 0]
            node.lb.width = node.groupWidth
            if flag <> ""
                node.flag.uri = "pkg:/images/flags/" + flag + ".png"
                node.lb.translation = [93, 0]
                node.lb.width = node.groupWidth - 31
            end if
            Cjk_Text(node.lb, groupLabel)
            if grp.id = "fav" or Bool_Of(grp.star, false) then icon = "pkg:/images/ic_star.png"
            if Bool_Of(grp.locked, false) and not m.unlocked.DoesExist(LiveAccess_Key(Str_Of(grp.src), grp.label)) then icon = "pkg:/images/ic_lock.png"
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
        if grp.id <> "search"
            m.top.event = { action: "groupOptions", group: grp.label, title: grp.title, kind: grp.id, src: Str_Of(grp.src), fav: Bool_Of(grp.star, false), locked: Bool_Of(grp.locked, false), auto: Groups_AutoLock() and LiveAccess_Adult(grp.label), moved: Order_HasRuns(Iptv_Store("ScopedGroupOrder"), Str_Of(grp.src)), hasPin: Str_Of(m.prefs.pin) <> "" }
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
    if Bool_Of(grp.locked, false) and not m.unlocked.DoesExist(LiveAccess_Key(Str_Of(grp.src), grp.label))
        m.top.event = { action: "pin", group: grp.label, src: Str_Of(grp.src), title: grp.title }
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

function Groups_AutoLock() as boolean
    return Str_Of(m.prefs.pin) <> "" and Bool_Of(m.prefs.lockAdult, true)
end function

function Groups_Locked(src as string, label as string) as boolean
    if Str_Of(m.prefs.pin) = "" then return false
    if LiveAccess_GroupFlag(m.locks, src, label) then return true
    if not Groups_AutoLock() then return false
    if m.adultGroups = invalid then m.adultGroups = {}
    if not m.adultGroups.DoesExist(label) then m.adultGroups[label] = LiveAccess_Adult(label)
    return m.adultGroups[label]
end function

function Groups_VisibleAt(at as integer) as boolean
    label = Str_Of(m.allGroups[at])
    if label = "" then return true
    src = ""
    part = Plist_PartOf(m.gLists, at)
    if part <> invalid then src = Str_Of(part.id)
    return Groups_GroupAllowed(src, label)
end function

function Groups_GroupAllowed(src as string, label as string) as boolean
    if m.groupAllowed = invalid then m.groupAllowed = {}
    return LiveAccess_GroupAllowed(m.groupAllowed, src, label, m.hiddenGroups, m.locks, m.unlocked, m.groupAutoLock, m.groupHasPin)
end function

function Groups_VisibleKey(k as string) as boolean
    return Key_Has(k) and not m.hidden.DoesExist(k) and Groups_VisibleAt(Key_At(k))
end function

sub Groups_Command(cmd as object)
    what = Str_Of(cmd.what)
    label = Str_Of(cmd.group)
    src = Str_Of(cmd.src)
    id = LiveAccess_Key(src, label)
    if what = "clearRecent"
        St_Set("iptvRecent_" + Iptv_Pid(), [])
        m.top.event = { action: "channels" }
    else if what = "manage"
        Groups_EmitVisibility(ToInt(cmd.at, 0))
        return
    else if label = ""
        return
    else if what = "fav"
        m.favGroups[id] = not LiveAccess_GroupFlag(m.favGroups, src, label)
        Iptv_SaveStore("FavGroups", m.favGroups)
    else if what = "hide"
        m.hiddenGroups[id] = not LiveAccess_GroupFlag(m.hiddenGroups, src, label)
        Iptv_SaveStore("HiddenGroups", m.hiddenGroups)
    else if what = "lock"
        m.locks[id] = not LiveAccess_GroupFlag(m.locks, src, label)
        if m.locks[id] then m.unlocked.Delete(id)
        Iptv_SaveStore("Locks", m.locks)
    else if what = "rename"
        names = Iptv_Store("GroupNames")
        text = Str_Of(cmd.name).Trim()
        if text = "" then names.Delete(id) else names[id] = text
        Iptv_SaveStore("GroupNames", names)
    else if what = "up" or what = "down" or what = "top" or what = "bottom"
        scoped = Iptv_Store("ScopedGroupOrder")
        peers = []
        for each item in m.groupVisibility
            if item.src = src then peers.Push(item.group)
        end for
        move = LiveAccess_Move(peers, label, what)
        if move <> invalid
            scoped[src] = Order_Drop(m.gOrder, scoped[src], label, move.before, move.next)
            Order_Save("ScopedGroupOrder", scoped)
        end if
    end if
    keep = m.groupLabel
    oldSrc = Str_Of(m.groupSrc)
    oldKind = ""
    if m.groups[m.groupIdx] <> invalid then oldKind = Str_Of(m.groups[m.groupIdx].id)
    Live_BuildGroups()
    idx = Groups_FindLabel(keep, Str_Of(m.groupSrc))
    if idx < 0
        idx = Groups_Find("all")
    else if Bool_Of(m.groups[idx].locked, false) and not m.unlocked.DoesExist(LiveAccess_Key(Str_Of(m.groupSrc), keep))
        idx = Groups_Find("all")
    end if
    m.groupIdx = idx
    ' A rename or reorder never rebuilds the channel view for an unchanged group.
    if (what = "hide" or what = "lock") and (oldKind <> "g" or (label = keep and src = oldSrc)) then Live_ApplyGroup(false)
    if what = "clearRecent" and oldKind = "recent" then Live_ApplyGroup(false)
    if m.zone = "groups"
        m.gpSel = Groups_FindLabel(label, src)
        if m.gpSel < 0 then m.gpSel = m.groupIdx
        Groups_Render()
    end if
    if Bool_Of(cmd.manage, false) then Groups_EmitVisibility(ToInt(cmd.at, 0))
end sub

sub Groups_EmitVisibility(at as integer)
    names = {}
    for each key in m.hidden
        index = Key_At(key)
        if index >= 0 then names[key] = Live_Name(Live_Rec(index))
    end for
    m.top.event = { action: "groupVisibility", items: m.groupVisibility, at: at, names: names, live: true }
end sub
