function Source_CheckDraft(row as object) as boolean
    agent = m.iptvAgent
    ok = Source_CheckLogin(row)
    m.iptvAgent = agent
    return ok
end function

function Source_CheckLogin(row as object) as boolean
    if Stalker_Is(row)
        probe = {}
        probe.Append(row)
        probe.id = CreateObject("roDeviceInfo").GetRandomUUID()
        ok = Stalker_Check(probe).err = ""
        DeleteFile(Stalker_File(probe))
        return ok
    end if
    m.iptvAgent = Str_Of(row.userAgent)
    if Source_IsXtream(row)
        url = row.server + "/player_api.php?username=" + row.user.EncodeUriComponent() + "&password=" + row.pass.EncodeUriComponent()
        r = Iptv_Fetch(url, 8000, true)
        if r.code <> 200 then return false
        j = ParseJson(r.body)
        if type(j) <> "roAssociativeArray" or type(j.user_info) <> "roAssociativeArray" then return false
        return ToInt(j.user_info.auth, 0) = 1
    end if
    ' Check HTTP access without downloading a second copy of a large lineup.
    port = CreateObject("roMessagePort")
    ua = m.iptvAgent
    if ua = "" then ua = "VLC/3.0.20 LibVLC/3.0.20"
    t = Http_Transfer(Iptv_RawUrl(row.url), port, ua)
    if not t.AsyncHead() then return false
    msg = wait(8000, port)
    if type(msg) <> "roUrlEvent"
        t.AsyncCancel()
        return false
    end if
    return Source_HeadOk(msg.GetResponseCode())
end function

' Many providers refuse this kind of check for a list that loads fine.
function Source_HeadOk(code as integer) as boolean
    return code > 0 and code <> 401 and code <> 404 and code < 500 or code = 501
end function
