' Our other apps' names for a playlist's extra settings, in Setup Sync:
' sportsOnly (true or missing), xtreamBackupHosts (a list of addresses) and
' lineupM3uUrl ("" once it was cleared, so the others clear theirs too).

function Source_Fields() as object
    return ["backups", "sportsonly", "lineup", "addontype", "addoncat"]
end function

' Adds to s what the saved playlist f (its members) has set.
sub Source_ReadCloud(s as object, f as object)
    if Bool_Of(SSync_Field(f, "sportsOnly"), false) then s.sportsonly = true
    if Str_Of(s.type) <> "xtream" then return
    hosts = Source_HostList(SSync_Field(f, "xtreamBackupHosts"), Str_Of(s.server))
    if hosts.Count() > 0 then s.backups = hosts
    url = Str_Of(SSync_Field(f, "lineupM3uUrl")).Trim()
    if url <> "" then s.lineup = url
end sub

' Part of the fingerprint. Nothing for a playlist without these, so those keep
' the fingerprint they had before this existed.
function Source_Prints(s as object) as object
    out = []
    if Source_SportsOnly(s) then out.Push("sports")
    hosts = Source_Backups(s)
    if hosts.Count() > 0 then out.Push("backups " + hosts.Join(" "))
    if Source_LineupUrl(s) <> "" then out.Push("lineup " + Source_LineupUrl(s))
    if Str_Of(s.type) = "addon" then out.Push(Source_AddonIdentity(s))
    return out
end function

' The saved copy's settings replace the ones here, also when they are gone there.
sub Source_Take(lst as object, src as object)
    for each k in Source_Fields()
        if src.DoesExist(k) then lst[k] = src[k] else lst.Delete(k)
    end for
end sub

' Writes them into a saved playlist's members, touching only what differs.
function Source_WriteCloud(f as object, s as object) as boolean
    now = { type: Str_Of(s.type), server: Str_Of(s.server) }
    Source_ReadCloud(now, f)
    if Source_SportsOnly(now) <> Source_SportsOnly(s)
        raw = "false"
        if Source_SportsOnly(s) then raw = "true"
        Source_Put(f, "sportsOnly", raw)
    end if
    if Str_Of(s.type) = "addon"
        for each pair in [["addonType", Str_Of(s.addontype)], ["addonCatalog", Str_Of(s.addoncat)]]
            if SSync_Text(f, pair[0]) <> pair[1]
                raw = SSync_Raw(pair[1])
                if raw = "" then return false
                Source_Put(f, pair[0], raw)
            end if
        end for
    end if
    if not Source_IsXtream(s) then return true
    hosts = Source_Backups(s)
    if Source_Backups(now).Join(" ") <> hosts.Join(" ")
        parts = []
        for each host in hosts
            raw = SSync_Raw(host)
            if raw = "" then return false
            parts.Push(raw)
        end for
        Source_Put(f, "xtreamBackupHosts", "[" + parts.Join(",") + "]")
    end if
    if Source_LineupUrl(now) <> Source_LineupUrl(s)
        raw = SSync_Raw(Source_LineupUrl(s))
        if raw = "" then return false
        Source_Put(f, "lineupM3uUrl", raw)
    end if
    return true
end function

' A channel list of an addon: its address, and the list in it.
function Source_ReadAddon(f as object, name as string, url as string) as dynamic
    cat = SSync_Text(f, "addonCatalog")
    if url = "" or cat = "" then return invalid
    return { type: "addon", name: name, url: url, server: "", user: "", pass: "", addontype: SSync_Text(f, "addonType"), addoncat: cat }
end function

function Source_AddonIdentity(s as object) as string
    return "a|" + LCase(St_NormalizeUrl(s.url)) + "|" + LCase(Str_Of(s.addontype)) + "|" + Str_Of(s.addoncat)
end function

sub Source_Put(f as object, key as string, raw as string)
    e = SSync_Find(f, key)
    if e = invalid
        e = { k: key, v: "" }
        f.Push(e)
    end if
    e.v = raw
end sub
