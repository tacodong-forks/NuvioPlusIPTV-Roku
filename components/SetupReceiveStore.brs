function SCR_Map(value as dynamic) as object
    out = {}
    out.SetModeCaseSensitive()
    if type(value) = "roAssociativeArray" then out.Append(value)
    return out
end function

function SCR_Ledger(pid as string) as object
    return SCR_Map(St_Get("syncReceived_" + pid, invalid))
end function

' Settings and sign-ins share 32 KB with this, and come first.
function SCR_Fits(value as object, old as dynamic) as boolean
    grows = Len(FormatJson(value))
    if old <> invalid then grows = grows - Len(FormatJson(old))
    return grows <= 0 or CreateObject("roRegistry").GetSpaceAvailable() > grows + 8000
end function

' Local edits win even if a person removes and re-adds before the next pull.
sub SCR_LocalMembership(pid as string, kind as string, value as object, edited = "" as string)
    ledger = SCR_Ledger(pid)
    changed = false
    keep = SCR_Map(invalid)
    if kind = "favs"
        for each k in value
            keep[k] = true
        end for
    end if
    for each uid in ledger
        if type(ledger[uid]) <> "roAssociativeArray" then continue for
        base = ledger[uid][kind]
        if type(base) <> "roAssociativeArray" then continue for
        for each id in base.Keys()
            prior = base[id]
            if kind = "favs"
                if prior <> "" and (prior = edited or not keep.DoesExist(prior))
                    base[id] = ""
                    changed = true
                end if
            else if type(prior) = "roAssociativeArray" and FormatJson(prior) <> FormatJson(value[id])
                base[id] = false
                changed = true
            end if
        end for
    end for
    if changed then St_Set("syncReceived_" + pid, ledger)
end sub
