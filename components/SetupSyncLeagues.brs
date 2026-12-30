' Android's global `sports` preference is a typed string containing JSON.
' Use the primary Roku profile for this one global value; secondary profile
' choices must not compete for the same account setting.
function SSL_Primary(pid as string) as boolean
    return pid = "p1" or pid = "n1"
end function

function SSL_Valid(list as dynamic) as boolean
    if type(list) <> "roArray" then return false
    for each id in list
        if not IsStr(id) then return false
        if id.Trim() = "" then return false
    end for
    return true
end function

function SSL_Set(list as object) as object
    out = {}
    out.SetModeCaseSensitive()
    for each id in list
        out[id] = true
    end for
    return out
end function

' A missing member is distinct from an ambiguous object with duplicate members.
function SSL_Unique(members as object, key as string) as object
    found = invalid
    for each entry in members
        if LCase(Str_Of(SSync_Value(Chr(34) + entry.k + Chr(34)))) = LCase(key)
            if found <> invalid or entry.k <> key then return { ok: false, entry: invalid }
            found = entry
        end if
    end for
    return { ok: true, entry: found }
end function

' Merge changes since the last successful exchange per league. Unknown flag
' strings and all other members retain their original JSON rather than going
' through ParseJson/FormatJson. Malformed sports data is never rewritten.
function SSL_Merge(data as string, local as dynamic, base as dynamic, catalog as object, region as string) as object
    same = { data: data, leagues: invalid }
    root = SSync_Members(data)
    if root = invalid or Left(data.Trim(), 1) <> "{" then return same
    found = SSL_Unique(root, "sports")
    if not found.ok then return same
    entry = found.entry
    typed = [{ k: "t", v: SSync_Raw("str") }, { k: "v", v: "" }]
    payload = []
    if entry <> invalid
        if Left(entry.v, 1) <> "{" then return same
        typed = SSync_Members(entry.v)
        if typed = invalid then return same
    end if
    value = SSL_Unique(typed, "v")
    kind = SSL_Unique(typed, "t")
    if not value.ok or not kind.ok or value.entry = invalid or kind.entry = invalid then return same
    if kind.entry.v <> SSync_Raw("str") then return same
    if entry <> invalid
        text = SSync_Unwrap(value.entry.v)
        if text = invalid then return same
        if Left(text.Trim(), 1) <> "{" then return same
        payload = SSync_Members(text)
        if payload = invalid or type(ParseJson(text)) <> "roAssociativeArray" then return same
    end if
    remoteRegion = SSL_Unique(payload, "region")
    if not remoteRegion.ok then return same
    if remoteRegion.entry <> invalid
        name = SSync_Value(remoteRegion.entry.v)
        if not IsStr(name) then return same
        if name <> "" then region = name
    end if
    if not SSL_Set(["US", "UK", "IE", "CA", "AU", "OTHER"]).DoesExist(region) then return same
    found = SSL_Unique(payload, "hiddenLeagues")
    if not found.ok then return same
    hidden = found.entry
    rawFlags = []
    flags = []
    if hidden <> invalid
        if Left(hidden.v, 1) <> "[" then return same
        rawFlags = SSync_Members(hidden.v)
        if rawFlags = invalid then return same
        for each item in rawFlags
            flags.Push(SSync_Value(item.v))
        end for
        if not SSL_Valid(flags) then return same
    end if
    haveLocal = SSL_Valid(local)
    if hidden = invalid and not haveLocal then return same
    if not haveLocal then local = []
    ' Remote wins on first contact. If there is no remote value, seed from
    ' explicit Roku choices only, not from a missing preference's defaults.
    if not SSL_Valid(base) then base = local
    localSet = SSL_Set(local)
    baseSet = SSL_Set(base)
    flagSet = SSL_Set(flags)
    enabled = {}
    enabled.SetModeCaseSensitive()
    edits = {}
    edits.SetModeCaseSensitive()
    for each lg in catalog
        id = lg.id
        regions = lg.regions
        if SSL_Valid(regions)
            inRegion = SSL_Set(regions).DoesExist(region)
            shown = inRegion and not flagSet.DoesExist(id)
            if not inRegion then shown = flagSet.DoesExist("+" + id)
            localOn = localSet.DoesExist(id)
            if hidden = invalid then shown = localOn
            changed = localOn <> baseSet.DoesExist(id) and shown <> localOn
            if hidden = invalid then changed = localOn <> inRegion
            if haveLocal and changed
                flag = ""
                if inRegion and not localOn then flag = id
                if not inRegion and localOn then flag = "+" + id
                edits[id] = flag
                shown = localOn
            end if
            enabled[id] = shown
        end if
    end for
    if edits.Count() > 0 or hidden = invalid
        raw = []
        for i = 0 to flags.Count() - 1
            id = flags[i]
            if Left(id, 1) = "+" then id = Mid(id, 2)
            if not edits.DoesExist(id) then raw.Push(rawFlags[i].v)
        end for
        for each id in edits
            if edits[id] <> "" then raw.Push(SSync_Raw(edits[id]))
        end for
        if hidden = invalid
            hidden = { k: "hiddenLeagues", v: "" }
            payload.Push(hidden)
        end if
        hidden.v = "[" + raw.Join(",") + "]"
        value.entry.v = SSync_Wrap(SSync_Object(payload))
        if entry = invalid
            entry = { k: "sports", v: "" }
            root.Push(entry)
        end if
        entry.v = SSync_Object(typed)
        data = SSync_Object(root)
        if type(ParseJson(data)) <> "roAssociativeArray" then return same
    end if
    if hidden = invalid then return same
    picked = []
    kept = SSL_Set([])
    for each id in local
        if not enabled.DoesExist(id) or enabled[id]
            picked.Push(id)
            kept[id] = true
        end if
    end for
    for each lg in catalog
        id = lg.id
        if enabled[id] = true and not kept.DoesExist(id) then picked.Push(id)
    end for
    return { data: data, leagues: picked }
end function
