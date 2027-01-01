' Moving channels, favorites and groups in the live screen. m.order is set
' while something is being moved.

function Order_Options(ev as object, c as object) as object
    grp = m.groups[m.groupIdx]
    if grp <> invalid and m.mode = "guide" and (grp.id = "g" or grp.id = "fav")
        ev.move = m.view.Count() > 1
        ev.moved = grp.id = "fav" or Order_HasRuns(m.chanOrder, grp.label)
        ev.inFavs = grp.id = "fav"
    end if
    pr = Live_At(c, Live_Now())
    if pr <> invalid then ev.ends = pr.b
    return ev
end function

function Order_HasRuns(saved as dynamic, label as string) as boolean
    return type(saved) = "roAssociativeArray" and type(saved[label]) = "roArray" and saved[label].Count() > 0
end function

sub Order_Load()
    m.chanOrder = Iptv_Store("ChanOrder")
    m.groupOrder = Iptv_Store("GroupOrder")
end sub

' The Roku's settings storage is small. A very long order is kept in a file only.
sub Order_Save(kind as string, saved as object)
    if Len(FormatJson(saved)) < 5000
        Iptv_SaveStore(kind, saved)
        return
    end if
    key = "iptv" + kind + "_" + Str_Of(St_ActiveProfile().id)
    St_Remove(key)
    St_WriteFile("reg_" + key, saved)
end sub

function Order_Groups(list as object) as object
    return Order_Apply(list, m.groupOrder["list"])
end function

' A group's channels, as positions in the playlist.
function Order_Channels(label as string, list as object) as object
    if not Order_HasRuns(m.chanOrder, label) then return list
    out = []
    for each k in Order_Apply(Order_Keys(list), m.chanOrder[label])
        out.Push(Key_At(k))
    end for
    return out
end function

function Order_Keys(list as object) as object
    keys = []
    for each i in list
        keys.Push(m.allKeys[i])
    end for
    return keys
end function

function Order_Command(action as string, cmd as object) as boolean
    if action <> "order" then return false
    what = Str_Of(cmd.what)
    if what = "moveGroup"
        if m.zone = "groups" and m.groups[m.gpSel] <> invalid and m.groups[m.gpSel].id = "g" then Order_Start("group", m.gpSel, m.groups[m.gpSel].label)
    else if what = "move"
        grp = m.groups[m.groupIdx]
        c = Live_Chan(m.sel)
        if m.mode = "guide" and grp <> invalid and c <> invalid and (grp.id = "g" or grp.id = "fav") and m.view.Count() > 1
            kind = "channel"
            if grp.id = "fav" then kind = "fav"
            Order_Start(kind, m.sel, c.k)
        end if
    else if what = "resetGroups"
        scoped = Iptv_Store("ScopedGroupOrder")
        scoped.Delete(Str_Of(cmd.src))
        Order_Save("ScopedGroupOrder", scoped)
        label = Str_Of(cmd.group)
        Live_BuildGroups()
        m.gpSel = Groups_FindLabel(label, Str_Of(cmd.src))
        if m.gpSel < 0 then m.gpSel = 0
        Groups_Render()
    else if what = "reset"
        grp = m.groups[m.groupIdx]
        c = Live_Chan(m.sel)
        if grp = invalid then return true
        if grp.id = "fav"
            Order_SortFavs()
        else
            m.chanOrder.Delete(grp.label)
            Order_Save("ChanOrder", m.chanOrder)
        end if
        Order_Refresh(c)
    end if
    return true
end function

' Favorites in the playlist's order. Ones that aren't in it now go last.
sub Order_SortFavs()
    known = []
    gone = []
    for each k in m.favOrder
        if Key_Has(k) then known.Push({ k: k, i: Key_At(k) }) else gone.Push(k)
    end for
    known.SortBy("i")
    out = []
    for each it in known
        out.Push(it.k)
    end for
    out.Append(gone)
    Order_SaveFavs(out)
end sub

sub Order_SaveFavs(list as object, edited = "" as string)
    m.favOrder = list
    pid = Str_Of(St_ActiveProfile().id)
    SCR_LocalMembership(pid, "favs", list, edited)
    St_Set("iptvFavs_" + pid, list)
    m.top.event = { action: "channels" }
end sub

' Shows the group again with the same channel focused.
sub Order_Refresh(c as dynamic)
    Live_ApplyGroup(false)
    if c = invalid then return
    viewAt = LiveView_Pos(Key_At(c.k))
    if viewAt >= 0 then m.sel = viewAt
    Live_ClampTop()
    Live_AskGuide()
    Live_Render()
end sub

sub Order_Start(kind as string, at as integer, key as string)
    m.order = { kind: kind, from: at, key: key }
    m.previewTimer.control = "stop"
    if m.orderTimer = invalid
        m.orderTimer = m.top.createChild("Timer")
        m.orderTimer.duration = 0.12
        m.orderTimer.repeat = true
        m.orderTimer.observeField("fire", "onOrderHold")
        m.orderHint = m.top.createChild("Group")
        bg = m.orderHint.createChild("Poster")
        bg.uri = "pkg:/images/pill.9.png"
        bg.blendColor = "0xFFC94DFF"
        lb = m.orderHint.createChild("Label")
        lb.height = 60
        lb.vertAlign = "center"
        lb.color = "0x111114FF"
        Iptv_SetFont(lb, 25, true)
        lb.text = L("Arriba o abajo para mover  ·  OK guarda  ·  Atrás cancela")
        w = Int(lb.boundingRect().width)
        if w < 300 then w = 900
        lb.translation = [36, 0]
        bg.width = w + 72
        bg.height = 60
        m.orderHint.translation = [Int((1920 - w - 72) / 2), 1006]
    end if
    m.orderHint.visible = true
    if kind = "group" then Order_PaintGroups() else Live_Render()
end sub

' Ends the move without changing the list on screen.
sub Order_Stop()
    if m.order = invalid then return
    m.order = invalid
    m.orderTimer.control = "stop"
    m.orderHint.visible = false
    for each row in m.rowNodes
        row.ring.blendColor = m.accent
    end for
end sub

sub Order_Paint()
    if m.order = invalid or m.order.kind = "group" or m.tab = "channels" then return
    for r = 0 to m.nRows - 1
        row = m.rowNodes[r]
        here = m.top0 + r = m.sel
        if here
            row.ring.visible = true
            row.ring.blendColor = "0xFFC94DFF"
        else
            row.ring.blendColor = m.accent
        end if
    end for
end sub

sub Order_PaintGroups()
    Groups_Render()
    m.gpNodes[m.gpSel - m.gpTop].bg.blendColor = "0xFFC94DFF"
end sub

' Holding Up or Down keeps moving.
function Order_Key(key as string, press as boolean) as boolean
    m.orderTimer.control = "stop"
    if not press then return true
    if key = "up" or key = "down"
        m.order.dir = 1
        if key = "up" then m.order.dir = -1
        m.order.held = 0
        Order_Shift(m.order.dir)
        m.orderTimer.control = "start"
    else if key = "rewind"
        Order_Shift(-7)
    else if key = "fastforward"
        Order_Shift(7)
    else if key = "OK"
        Order_Finish()
    else if key = "back"
        Order_Cancel()
    end if
    return true
end function

sub onOrderHold()
    m.global.setField("uiAct", "LiveScreen.onOrderHold")
    if m.order = invalid
        m.orderTimer.control = "stop"
        return
    end if
    m.order.held = m.order.held + 1
    if m.order.held > 3 then Order_Shift(m.order.dir)
end sub

sub Order_Shift(by as integer)
    stepBy = 1
    if by < 0 then stepBy = -1
    list = m.view
    at = m.sel
    if m.order.kind = "group"
        list = m.groups
        at = m.gpSel
    end if
    for n = 1 to Abs(by)
        nxt = at + stepBy
        if nxt < 0 or nxt >= list.Count() then exit for
        if m.order.kind = "group"
            ' Favorite groups stay together at the top.
            if list[nxt].id <> "g" or list[nxt].src <> list[at].src or Bool_Of(list[nxt].star, false) <> Bool_Of(list[at].star, false) then exit for
        end if
        other = list[nxt]
        list[nxt] = list[at]
        list[at] = other
        at = nxt
    end for
    if m.order.kind = "group"
        m.gpSel = at
        Order_PaintGroups()
        return
    end if
    m.sel = at
    Live_ClampTop()
    Live_AskGuide()
    Live_Render()
end sub

sub Order_Cancel()
    o = m.order
    Order_Stop()
    if o.kind = "group"
        Live_BuildGroups()
        m.gpSel = o.from
        Groups_Render()
        return
    end if
    m.sel = o.from
    Live_ApplyGroup(false)
end sub

sub Order_Finish()
    o = m.order
    Order_Stop()
    if o.kind = "group"
        star = Bool_Of(m.groups[m.gpSel].star, false)
        before = ""
        nxt = ""
        prev = m.groups[m.gpSel - 1]
        if prev <> invalid and prev.id = "g" and prev.src = m.groups[m.gpSel].src and Bool_Of(prev.star, false) = star then before = prev.label
        after = m.groups[m.gpSel + 1]
        if after <> invalid and after.id = "g" and after.src = m.groups[m.gpSel].src then nxt = after.label
        src = Str_Of(m.groups[m.gpSel].src)
        if before = "" and nxt = "" then return
        scoped = Iptv_Store("ScopedGroupOrder")
        scoped[src] = Order_Drop(m.gOrder, scoped[src], o.key, before, nxt)
        Order_Save("ScopedGroupOrder", scoped)
        Live_BuildGroups()
        m.gpSel = Groups_FindLabel(o.key, src)
        if m.gpSel < 0 then m.gpSel = 0
        Groups_Render()
        return
    end if
    before = ""
    nxt = ""
    if m.sel > 0 then before = m.allKeys[m.view[m.sel - 1]]
    if m.sel + 1 < m.view.Count() then nxt = m.allKeys[m.view[m.sel + 1]]
    if o.kind = "fav"
        Order_SaveFavs(Order_Place(m.favOrder, o.key, before, nxt), o.key)
    else
        label = m.groups[m.groupIdx].label
        runs = Order_Drop(Order_Keys(m.gIndex[label]), m.chanOrder[label], o.key, before, nxt)
        if runs.Count() = 0 then m.chanOrder.Delete(label) else m.chanOrder[label] = runs
        Order_Save("ChanOrder", m.chanOrder)
    end if
    Live_ApplyGroup(false)
end sub
