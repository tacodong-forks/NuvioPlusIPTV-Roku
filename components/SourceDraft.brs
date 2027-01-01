function Source_LoginChanged(old as dynamic, row as object) as boolean
    if old = invalid then return true
    fields = ["url", "server", "user", "pass"]
    if Stalker_Is(row) then fields.Append(["mac", "sn", "dev", "dev2", "sig", "tz", "lang", "box"])
    for each field in fields
        if Str_Of(old[field]) <> Str_Of(row[field]) then return true
    end for
    return false
end function

function Source_NormalizeDraft(row as object, changes as object, fresh as boolean) as string
    if fresh or changes.DoesExist("server")
        if Stalker_Is(row) then row.server = Stalker_Address(Str_Of(row.server)) else row.server = Source_Host(Str_Of(row.server))
    end if
    if row.type = "addon" then return ""
    if changes.DoesExist("userAgent")
        agent = Str_Of(row.userAgent)
        if Len(agent) > 600 or Instr(1, agent, Chr(10)) > 0 or Instr(1, agent, Chr(13)) > 0 then return L("Faltan datos de la lista.")
    end if
    if Stalker_Is(row)
        if fresh or changes.DoesExist("mac") then row.mac = Stalker_Mac(Str_Of(row.mac))
        if Str_Of(row.server) = "" or Str_Of(row.mac) = "" then return L("Faltan datos de la lista.")
    else if Source_IsXtream(row)
        if Str_Of(row.server) = "" or Str_Of(row.user) = "" or ((fresh or changes.DoesExist("pass")) and Str_Of(row.pass) = "") then return L("Faltan datos de la lista.")
        if changes.DoesExist("backups") then row.backups = Source_Backups(row)
    else if row.type = "m3u"
        if fresh or changes.DoesExist("url") then row.url = Source_CleanUrl(Str_Of(row.url))
        if Str_Of(row.url) = "" then return L("Faltan datos de la lista.")
    end if
    if Str_Of(row.name).Trim() = "" then return L("Faltan datos de la lista.")
    if changes.DoesExist("epg")
        guides = []
        for each url in Iptv_EpgList(Str_Of(row.epg))
            url = Source_CleanUrl(url)
            if url = "" then return L("Esa dirección no es válida.")
            guides.Push(url)
        end for
        row.epg = guides.Join(",")
    end if
    return ""
end function

' Patch the current row, not the old snapshot. Do not undo concurrent sync changes.
function Source_CommitDraft(lists as object, row as object, original as dynamic, changes as object) as boolean
    if original = invalid
        row.id = CreateObject("roDeviceInfo").GetRandomUUID()
        lists.Push(row)
        return true
    end if
    for each saved in lists
        if saved.id = original.id and saved.type = original.type and Iptv_Mine(saved)
            if Source_LoginChanged(original, saved) then return false
            for each key in changes
                saved[key] = row[key]
            end for
            return true
        end if
    end for
    return false
end function
