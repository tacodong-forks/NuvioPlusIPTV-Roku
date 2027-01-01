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

function MuSt_List(name as string) as object
    if name = "Recent" then return MuSt_History()
    if name = "Playlists"
        sec = St_Section()
        key = MuSt_Key(name)
        if sec.Exists(key) then return Mu_PlaylistsUnpack(sec.Read(key))
        return []
    end if
    list = St_ReadFile(MuSt_Key(name))
    if type(list) = "roArray" then return list
    return []
end function

function MuSt_History() as object
    path = MuSt_Key("HistoryFull")
    full = St_ReadFile(path)
    if type(full) = "roArray" then return full
    sec = St_Section()
    key = MuSt_Key("HistoryV2")
    if sec.Exists(key)
        raw = sec.Read(key)
        list = Mu_HistoryUnpack(raw)
        if list.Count() > 25 or Mu_LocalBytes(raw) > 2500 then MuSt_SaveList("Recent", list)
        return list
    end if
    legacy = St_ReadFile(MuSt_Key("Recent"))
    if type(legacy) <> "roArray" then return []
    MuSt_SaveList("Recent", legacy)
    return legacy
end function

sub MuSt_SaveList(name as string, list as object)
    if name <> "Recent"
        St_WriteFile(MuSt_Key(name), list)
        return
    end if
    path = MuSt_Key("HistoryFull")
    while list.Count() > 180
        list.Pop()
    end while
    St_WriteFile(path, list)
    saved = St_ReadFile(path)
    if type(saved) <> "roArray" or FormatJson(saved) <> FormatJson(list) then return
    sec = St_Section()
    oldKey = MuSt_Key("HistoryV2")
    if list.Count() = 0
        ' Removing the old backup frees space, even if already below reserve.
        if sec.Exists(oldKey) then sec.Delete(oldKey)
    else
        Mu_MediaWrite(CreateObject("roRegistry"), sec, oldKey, Mu_HistoryPack(list))
    end if
    legacy = MuSt_Key("Recent")
    if sec.Exists("keep_" + legacy) then sec.Delete("keep_" + legacy)
    sec.Flush()
    for each oldPath in St_FilePaths(legacy)
        if ReadAsciiFile(oldPath) <> "" then DeleteFile(oldPath)
    end for
    St_Bump(legacy)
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
    copy.heardAt = CreateObject("roDateTime").AsSeconds()
    MuSt_SaveList("Recent", Nu_AddFirst(recent, copy, 180))
end sub

sub MuSt_AddSearch(query as string)
    out = [query]
    for each q in MuSt_List("Searches")
        if IsStr(q) and LCase(q) <> LCase(query) and out.Count() < 10 then out.Push(q)
    end for
    MuSt_SaveList("Searches", out)
end sub

function MuSt_SavePlaylists(lists as object) as boolean
    return Mu_MediaWrite(CreateObject("roRegistry"), St_Section(), MuSt_Key("Playlists"), Mu_PlaylistsPack(lists))
end function
