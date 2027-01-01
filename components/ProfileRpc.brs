function Prof_MutatePin(mode as string, p as object) as object
    Nuvio_Ensure()
    args = { p_profile_id: ToInt(p.remote, 0) }
    if args.p_profile_id < 1 or not St_NuvioLinked() then return { ok: false }
    rpc = "clear_profile_pin"
    if mode = "setPin"
        rpc = "set_profile_pin"
        args.p_pin = Str_Of(p.pin)
    end if
    if Str_Of(p.current) <> "" then args.p_current_pin = p.current
    r = Nuvio_Call("POST", "/rest/v1/rpc/" + rpc, args)
    required = false
    if type(r.json) = "roAssociativeArray" then required = Instr(1, LCase(Str_Of(r.json.message)), "current pin is required") > 0
    return { ok: r.code >= 200 and r.code < 300, currentRequired: required }
end function

function Prof_Catalog(kind as string) as object
    Nuvio_Ensure()
    if not St_NuvioLinked() then return { ok: false }
    rpc = "get_avatar_catalog"
    if kind = "background" then rpc = "get_member_profile_background_catalog"
    rows = Nuvio_Rpc(rpc, {})
    if type(rows) <> "roArray" then return { ok: false }
    integ = St_Integrations()
    base = Str_Of(integ.nuvioAvatarBase)
    if base = "" then base = integ.nuvioUrl + "/storage/v1/object/public/avatars"
    if Right(base, 1) = "/" then base = Left(base, Len(base) - 1)
    out = []
    for each row in rows
        if type(row) = "roAssociativeArray"
            id = Str_Any(row.id)
            if id <> "" and Str_Of(row.storage_path) <> ""
                path = Str_Of(row.storage_path)
                if Left(path, 1) = "/" then path = Mid(path, 2)
                uri = ""
                if kind = "avatar" then uri = base + "/" + path
                name = Str_Of(row.display_name)
                if name = "" then name = Str_Of(row.name)
                if name = "" then name = (out.Count() + 1).ToStr()
                out.Push({ id: id, label: name, uri: uri, path: path })
            end if
        end if
    end for
    return { ok: true, items: out }
end function

function Prof_Copy(p as object) as object
    Nuvio_Ensure()
    src = ToInt(p.source, 0)
    dst = ToInt(p.target, 0)
    if not St_NuvioLinked() or src < 1 or dst < 1 or src = dst then return { ok: false }
    locks = Nuvio_Rpc("sync_pull_profile_locks", {})
    if type(locks) <> "roArray" then return { ok: false }
    for each lock in locks
        if type(lock) <> "roAssociativeArray" then return { ok: false }
        index = ToInt(lock.profile_index, 0)
        if lock.pin_enabled = true and (index = src or index = dst) then return { ok: false }
    end for
    rows = Nuvio_Rpc("sync_pull_profiles", {})
    if type(rows) <> "roArray" then return { ok: false }
    found = {}
    for each row in rows
        if type(row) <> "roAssociativeArray" then return { ok: false }
        found[ToInt(row.profile_index, 0).ToStr()] = true
    end for
    if not found.DoesExist(src.ToStr()) or not found.DoesExist(dst.ToStr()) then return { ok: false }
    resp = Nuvio_Rpc("sync_copy_profile_setup", { p_source_profile_id: src, p_target_profile_id: dst, p_copy_tv: true, p_copy_mobile: false, p_copy_desktop: false, p_copy_provider_credentials: false, p_replace_provider_credentials: false, p_origin_client_id: St_ClientId() })
    return { ok: Prof_CopyApplied(resp, src, dst) }
end function

function Prof_BackgroundAsset(id as string, path as string) as object
    Nuvio_Ensure()
    if not St_NuvioLinked() or id = "" then return { ok: false }
    catalog = Prof_Catalog("background")
    if catalog.ok <> true then return { ok: false }
    for each item in catalog.items
        if item.id = id then path = item.path
    end for
    if path = "" then return { ok: false }
    integ = St_Integrations()
    port = CreateObject("roMessagePort")
    t = Http_Transfer(integ.nuvioUrl + "/storage/v1/object/authenticated/membership-profile-backgrounds/" + path, port)
    t.SetHeaders(Nuvio_Headers(integ, true))
    stamp = CreateObject("roDateTime").AsSeconds()
    file = "cachefs:/prof-bg-" + stamp.ToStr() + "-" + Rnd(999999).ToStr() + ".png"
    if not t.AsyncGetToFile(file) then return { ok: false }
    msg = Wait(12000, port)
    if type(msg) = "roUrlEvent" and msg.GetResponseCode() = 200 then return { ok: true, uri: file, id: id }
    t.AsyncCancel()
    DeleteFile(file)
    return { ok: false }
end function
