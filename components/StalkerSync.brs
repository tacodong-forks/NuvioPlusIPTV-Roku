' Stalker portals in Setup Sync, in the same shape as our other apps.

' Our field, and its name in the setup our apps share.
function Stalker_SyncNames() as object
    return [["server", "portalUrl"], ["mac", "mac"], ["user", "username"], ["pass", "password"], ["sn", "serialNumber"], ["dev", "deviceId"], ["dev2", "deviceId2"], ["sig", "signature"], ["tz", "timezone"], ["lang", "language"]]
end function

' A saved portal as this app's, or invalid if it can't be used.
function Stalker_FromCloud(name as string, config as dynamic) as dynamic
    if type(config) <> "roAssociativeArray" then return invalid
    out = { type: "stalker", name: name, url: "" }
    for each pair in Stalker_SyncNames()
        v = Str_Any(config[pair[1]])
        if v = ""
            v = Str_Any(config[LCase(pair[1])])
        end if
        out[pair[0]] = v
    end for
    if out.tz = "" then out.tz = "UTC"
    if out.lang = "" then out.lang = "en"
    if Stalker_Address(out.server) = "" or Stalker_Mac(out.mac) = "" then return invalid
    return out
end function

' What identifies a portal account on two devices.
function Stalker_Identity(s as object) as string
    ends = Stalker_Endpoints(Stalker_Address(Str_Of(s.server)))
    where = ""
    if ends.Count() > 0 then where = LCase(Stalker_Base(ends[0]))
    where = CreateObject("roRegex", "^(https?://[^/:]+):(80|443)/", "").Replace(where, "\1/")
    return "s|" + where + "|" + Stalker_Mac(Str_Of(s.mac)) + "|" + LCase(Str_Of(s.user).Trim())
end function

function Stalker_PrintParts(s as object) as object
    out = ["stalker", Str_Of(s.name).Trim(), Stalker_Address(Str_Of(s.server)), Stalker_Mac(Str_Of(s.mac)), Str_Of(s.user).Trim(), Str_Of(s.pass)]
    for each k in ["sn", "dev", "dev2", "sig"]
        out.Push(Str_Of(s[k]))
    end for
    out.Push(Stalker_Or(s.tz, "UTC"))
    out.Push(Stalker_Or(s.lang, "en"))
    return out
end function

' Puts a portal into a saved playlist's raw fields, changing only what differs.
function Stalker_ToCloud(fields as object, s as object) as boolean
    e = SSync_Find(fields, "stalkerConfig")
    if e = invalid or Left(e.v, 1) <> "{" then e = SSync_Find(fields, "stalker")
    if e = invalid or Left(e.v, 1) <> "{"
        e = { k: "stalkerConfig", v: "{}" }
        fields.Push(e)
    end if
    config = SSync_Members(e.v)
    if config = invalid then return false
    for each pair in Stalker_SyncNames()
        want = Str_Of(s[pair[0]])
        if pair[0] = "server" then want = Stalker_Address(want)
        if pair[0] = "mac" then want = Stalker_Mac(want)
        if pair[0] = "user" then want = want.Trim()
        if pair[0] = "tz" then want = Stalker_Or(want, "UTC")
        if pair[0] = "lang" then want = Stalker_Or(want, "en")
        f = SSync_Find(config, pair[1])
        if f = invalid
            f = { k: pair[1], v: "" }
            config.Push(f)
        end if
        same = false
        if f.v <> "" then same = Str_Any(SSync_Value(f.v)) = want
        if not same
            f.v = SSync_Raw(want)
            if f.v = "" then return false
        end if
    end for
    e.v = SSync_Object(config)
    return true
end function

' Replace only portal-specific attributes; never copy ownership or sharing here.
sub Stalker_TakeEdit(lst as object, src as object)
    for each pair in Stalker_SyncNames()
        k = pair[0]
        if k <> "server" and k <> "user" and k <> "pass"
            if Stalker_Is(src) and src.DoesExist(k) then lst[k] = src[k] else lst.Delete(k)
        end if
    end for
end sub
