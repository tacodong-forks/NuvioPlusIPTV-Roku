' The same settings on the phone page.

function Source_WebState(lst as object) as object
    return { sports: Source_SportsOnly(lst), backups: Source_Backups(lst), lineup: Source_LineupUrl(lst) }
end function

' Reads what the page sent into lst. Returns "" or what is wrong.
function Source_WebApply(lst as object, body as object) as string
    if body.DoesExist("sports")
        if Bool_Of(body.sports, false) then lst.sportsonly = true else lst.Delete("sportsonly")
    end if
    if not Source_IsXtream(lst) then return ""
    if body.DoesExist("backups")
        typed = []
        for each part in Str_Of(body.backups).Replace(Chr(10), ",").Replace(" ", ",").Split(",")
            if part.Trim() <> ""
                if Source_Host(part) = "" or typed.Count() >= Source_MaxBackups() then return L("Escribe solo la dirección del servidor, sin usuario ni contraseña.")
                typed.Push(part)
            end if
        end for
        hosts = Source_HostList(typed, Str_Of(lst.server))
        if hosts.Count() > 0 then lst.backups = hosts else lst.Delete("backups")
    end if
    if body.DoesExist("lineup")
        text = Str_Of(body.lineup).Trim()
        url = Source_CleanUrl(text)
        if text <> "" and url = "" then return L("Esa dirección no es válida.")
        if url <> "" then lst.lineup = url else lst.Delete("lineup")
    end if
    return ""
end function
