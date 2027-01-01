' Music's settings, queue and lists, kept on this Roku only, for each profile.

' The player and the pages belong to the profile they were made for, also just
' after another one was chosen (m.musicPid).
function MuSt_Key(name as string) as string
    if m.musicPid <> invalid then return "music" + name + "_" + m.musicPid
    return "music" + name + "_" + Str_Of(St_ActiveProfile().id)
end function

function MuSt_Prefs() as object
    out = { on: false, autoplay: true, history: true }
    saved = St_Get(MuSt_Key("Prefs"), invalid)
    if type(saved) = "roAssociativeArray"
        for each k in saved
            out[k] = saved[k]
        end for
    end if
    return out
end function

sub MuSt_SetPref(name as string, value as dynamic)
    saved = St_Get(MuSt_Key("Prefs"), invalid)
    if type(saved) <> "roAssociativeArray" then saved = {}
    saved[name] = value
    St_Set(MuSt_Key("Prefs"), saved)
end sub

' These lists are long: they stay out of the Roku's small settings space.
function MuSt_List(name as string) as object
    list = St_ReadFile(MuSt_Key(name))
    if type(list) = "roArray" then return list
    return []
end function

sub MuSt_SaveList(name as string, list as object)
    St_WriteFile(MuSt_Key(name), list)
end sub

' Songs, albums and playlists played, the newest first.
sub MuSt_Heard(it as object)
    if not Bool_Of(MuSt_Prefs().history, true) then return
    recent = MuSt_List("Recent")
    copy = {}
    copy.Append(it)
    at = Nu_IndexOf(recent, it.id)
    copy.plays = 1
    if at >= 0 then copy.plays = ToInt(recent[at].plays, 1) + 1
    if copy.plays > 99999 then copy.plays = 99999
    MuSt_SaveList("Recent", Nu_AddFirst(recent, copy, 24))
end sub

sub MuSt_AddSearch(query as string)
    out = [query]
    for each q in MuSt_List("Searches")
        if IsStr(q) and LCase(q) <> LCase(query) and out.Count() < 10 then out.Push(q)
    end for
    MuSt_SaveList("Searches", out)
end sub
