' NuTube's settings and lists, kept on this Roku only, for each profile.

function NuSt_Key(name as string) as string
    return "nutube" + name + "_" + Str_Of(St_ActiveProfile().id)
end function

function NuSt_Prefs() as object
    out = { on: false, history: true, sponsor: false, kinds: ["sponsor", "selfpromo", "interaction"], captions: "", light: false, autoplay: true }
    saved = St_Get(NuSt_Key("Prefs"), invalid)
    if type(saved) = "roAssociativeArray"
        for each k in saved
            out[k] = saved[k]
        end for
    end if
    if type(out.kinds) <> "roArray" then out.kinds = []
    return out
end function

sub NuSt_SetPref(name as string, value as dynamic)
    saved = St_Get(NuSt_Key("Prefs"), invalid)
    if type(saved) <> "roAssociativeArray" then saved = {}
    saved[name] = value
    St_Set(NuSt_Key("Prefs"), saved)
end sub

function NuSt_List(name as string) as object
    list = invalid
    ' History can be long: it stays out of the Roku's small settings space.
    if name = "History" then list = St_ReadFile(NuSt_Key(name)) else list = St_Get(NuSt_Key(name), invalid)
    if type(list) = "roArray" then return list
    return []
end function

sub NuSt_SaveList(name as string, list as object)
    if name = "History"
        St_WriteFile(NuSt_Key(name), list)
        return
    end if
    if name <> "Channels"
        St_Set(NuSt_Key(name), list)
        return
    end if
    ' The settings get the names only, and the file that is read first has the pictures too.
    small = []
    for each ch in list
        small.Push({ id: ch.id, t: ch.t })
    end for
    St_Set(NuSt_Key(name), small)
    St_WriteFile("reg_" + NuSt_Key(name), list)
end sub

' The speed last picked, in percent.
function NuSt_Speed() as integer
    speed = ToInt(NuSt_Prefs().speed, 100)
    if speed < 25 or speed > 200 then return 100
    return speed
end function

' Playlists at the top of the start page.
function NuSt_Pinned(id as string) as boolean
    return Nu_IndexOf(NuSt_List("Pins"), id) >= 0
end function

sub NuSt_Unpin(id as string)
    if NuSt_Pinned(id) then NuSt_SaveList("Pins", Nu_Without(NuSt_List("Pins"), id))
end sub

' True when it is pinned afterwards. invalid when there's no room.
function NuSt_TogglePin(it as object) as dynamic
    list = NuSt_List("Pins")
    if NuSt_Pinned(it.id)
        NuSt_Unpin(it.id)
        return false
    end if
    if list.Count() >= 12 then return invalid
    NuSt_SaveList("Pins", Nu_AddFirst(list, { id: it.id, t: Left(it.t, 60), p: Left(Str_Of(it.p), 300), own: it.own = true }, 12))
    return true
end function

function NuSt_Follows(id as string) as boolean
    return Nu_IndexOf(NuSt_List("Channels"), id) >= 0
end function

' True when the channel is followed afterwards. invalid when the list is full.
function NuSt_ToggleChannel(id as string, title as string, picture as string) as dynamic
    list = NuSt_List("Channels")
    if Nu_IndexOf(list, id) >= 0
        NuSt_SaveList("Channels", Nu_Without(list, id))
        return false
    end if
    if list.Count() >= 40 then return invalid
    NuSt_SaveList("Channels", Nu_AddFirst(list, { id: id, t: Left(title, 60), p: picture }, 40))
    return true
end function

sub NuSt_AddSearch(query as string)
    out = [query]
    for each q in NuSt_List("Searches")
        if IsStr(q) and LCase(q) <> LCase(query) and out.Count() < 6 then out.Push(q)
    end for
    NuSt_SaveList("Searches", out)
end sub

sub NuSt_Watched(item as object, at as integer, total as integer)
    if not Bool_Of(NuSt_Prefs().history, true) then return
    e = { id: item.id, t: item.t, c: Str_Of(item.c), ci: Str_Of(item.ci), l: Str_Of(item.l), live: Bool_Of(item.live, false), at: at, d: total }
    NuSt_SaveList("History", Nu_AddFirst(NuSt_List("History"), e, 60))
end sub

function NuSt_VisibleHistory() as object
    if not Bool_Of(NuSt_Prefs().history, true) then return []
    return NuSt_List("History")
end function

function NuSt_ResumeAt(id as string) as integer
    if not Bool_Of(NuSt_Prefs().history, true) then return 0
    list = NuSt_List("History")
    i = Nu_IndexOf(list, id)
    if i < 0 then return 0
    return Nu_ResumeAt(list[i])
end function
