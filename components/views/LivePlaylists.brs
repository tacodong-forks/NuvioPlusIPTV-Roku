' Live TV with several playlists: the groups are under a heading for each one, and
' the button at the top shows one playlist by itself. Both are kept per profile.

sub Plist_Load()
    m.plist = Str_Of(St_Get("iptvShow_" + St_ActiveProfile().id, ""))
    m.plShut = Iptv_Store("ShutLists")
    Plist_Names()
end sub

' Every playlist to choose from, also those turned off.
sub Plist_Names()
    m.plChoices = []
    m.plNames = {}
    m.plAddons = {}
    for each lst in Iptv_Lists()
        id = Str_Of(lst.id)
        m.plNames[id] = Str_Of(lst.name)
        if lst.type = "addon" then m.plAddons[id] = true
        if not Source_SportsOnly(lst) then m.plChoices.Push({ id: id, name: Str_Of(lst.name), on: lst.on <> false })
    end for
end sub

function Plist_Name(id as string) as string
    name = Str_Of(m.plNames[id])
    if name = "" then return L("Lista")
    return name
end function

' The chosen playlist, or invalid for all of them.
function Plist_Now() as dynamic
    if m.plist = "" then return invalid
    for each p in m.gLists
        if p.id = m.plist then return p
    end for
    return invalid
end function

' The playlists on screen, with copies of their counts.
function Plist_Parts() as object
    now = Plist_Now()
    list = m.gLists
    if now <> invalid then list = [now]
    out = []
    if list.Count() = 0
        part = { id: "", from: 0, to: m.all.Count() - 1 - Source_ExtraCount(), counts: {} }
        part.counts.Append(m.gCounts)
        out.Push(part)
        return out
    end if
    for each p in list
        part = { id: p.id, from: ToInt(p.from, 0), to: ToInt(p.to, -1), counts: {} }
        part.counts.Append(p.counts)
        out.Push(part)
    end for
    return out
end function

function Plist_PartOf(parts as object, at as integer) as dynamic
    for each p in parts
        if at >= p.from and at <= p.to then return p
    end for
    return invalid
end function

' The group's channels (places in the list) that belong to one playlist.
function Plist_Only(list as object, src as string) as object
    if src = "" then return list
    for each p in m.gLists
        if p.id = src
            out = []
            for each i in list
                if i >= p.from and i <= p.to then out.Push(i)
            end for
            return out
        end if
    end for
    return list
end function

sub Plist_Toggle(grp as object)
    if m.plShut.DoesExist(grp.src) then m.plShut.Delete(grp.src) else m.plShut[grp.src] = true
    Iptv_SaveStore("ShutLists", m.plShut)
    Live_BuildGroups()
    for i = 0 to m.groups.Count() - 1
        if m.groups[i].id = "list" and m.groups[i].src = grp.src then m.gpSel = i
    end for
    Groups_Render()
end sub

' A channel's number: its place in its own playlist.
function Plist_Num(at as integer) as integer
    for each p in m.gLists
        if at >= p.from and at <= p.to then return at - p.from + 1
    end for
    return at + 1
end function

' For the panel: "Show from".
function Plist_Ask() as object
    Plist_Names()
    counts = {}
    total = 0
    for each p in m.gLists
        counts[p.id] = ToInt(p.to, -1) - ToInt(p.from, 0) + 1
        total = total + counts[p.id]
    end for
    list = []
    for each c in m.plChoices
        list.Push({ id: c.id, name: c.name, on: c.on, count: ToInt(counts[c.id], 0) })
    end for
    now = ""
    if Plist_Now() <> invalid then now = m.plist
    return { action: "playlists", list: list, now: now, total: total }
end function

sub Plist_Set(id as string)
    pid = St_ActiveProfile().id
    m.plist = id
    St_Set("iptvShow_" + pid, id)
    ' From the start of the playlist, also after it has been loaded.
    St_Set("iptvLastGroup_" + pid, L("Todos"))
    St_Set("iptvLastSrc_" + pid, "")
    Plist_Names()
    Live_BuildGroups()
    m.groupIdx = Groups_Find("all")
    m.groupSrc = ""
    if m.zone <> "groups" then m.gpSel = m.groupIdx
    Live_ApplyGroup(true)
    if m.tab = "channels" and m.mode <> "watch" then Groups_Render()
end sub

sub Plist_Button(b as object)
    name = L("Todas las listas")
    if Plist_Now() <> invalid then name = Plist_Name(m.plist)
    if Len(name) > 20 then name = Left(name, 19).Trim() + "..."
    if b.named = name then return
    b.named = name
    Cjk_Text(b.label, name)
    b.label.width = 0
    b.tw = Int(b.label.boundingRect().width)
    if b.tw < 10 then b.tw = Len(name) * 13
end sub
