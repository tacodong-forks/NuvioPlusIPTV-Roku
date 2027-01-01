function Mdb_Ready(integ as object) as boolean
    return Str_Of(integ.mdbKey) <> "" or Str_Of(integ.mdbRefresh) <> "" or Str_Of(integ.mdbAccess) <> ""
end function

function Mdb_Now() as integer
    return CreateObject("roDateTime").AsSeconds()
end function

function Mdb_Form(fields as object) as string
    parts = []
    for each k in fields
        parts.Push(k + "=" + Str_Of(fields[k]).EncodeUriComponent())
    end for
    return parts.Join("&")
end function

function Mdb_Post(path as string, fields as object) as object
    headers = { "Content-Type": "application/x-www-form-urlencoded" }
    return Http_Request("POST", "https://api.mdblist.com" + path, headers, Mdb_Form(fields), 15000)
end function

sub Mdb_SaveTokens(integ as object, json as object)
    fresh = St_Integrations()
    refresh = Str_Of(json.refresh_token)
    if refresh = "" then refresh = Str_Of(integ.mdbRefresh)
    expires = Mdb_Now() + ToInt(json.expires_in, 3600)
    for each target in [integ, fresh]
        target["mdbAccess"] = Str_Of(json.access_token)
        target["mdbRefresh"] = refresh
        target["mdbExpires"] = expires
    end for
    St_SaveIntegrations(fresh)
end sub

sub Mdb_ClearTokens(integ as object)
    fresh = St_Integrations()
    for each target in [integ, fresh]
        target["mdbAccess"] = ""
        target["mdbRefresh"] = ""
        target["mdbExpires"] = 0
        target["mdbUser"] = ""
        if Str_Of(target.mdbKey) = "" then target["mdbEnabled"] = false
    end for
    St_SaveIntegrations(fresh)
end sub

function Mdb_Token(integ as object) as string
    if Str_Of(integ.mdbAccess) <> "" and ToInt(integ.mdbExpires, 0) - Mdb_Now() > 60 then return integ.mdbAccess
    if Str_Of(integ.mdbRefresh) = "" then return Str_Of(integ.mdbAccess)
    r = Mdb_Post("/oauth/token/", { client_id: Config_MdbClientId(), grant_type: "refresh_token", refresh_token: integ.mdbRefresh })
    if r.code >= 200 and r.code < 300 and type(r.json) = "roAssociativeArray" and Str_Of(r.json.access_token) <> ""
        Mdb_SaveTokens(integ, r.json)
        return integ.mdbAccess
    end if
    err = ""
    if type(r.json) = "roAssociativeArray" then err = Str_Of(r.json.error)
    Mdb_Note(integ, L("renovar sesión") + ": HTTP " + r.code.ToStr() + " " + err)
    if err = "invalid_grant" or err = "invalid_token" then Mdb_ClearTokens(integ)
    return ""
end function

function Mdb_Get(path as string, integ as object, timeoutMs as integer, accountPath = "" as string) as object
    key = Str_Of(integ.mdbKey)
    if key <> ""
        url = "https://api.mdblist.com" + path
        sep = "?"
        if Instr(1, url, "?") > 0 then sep = "&"
        return Http_Request("GET", url + sep + "apikey=" + key, {}, invalid, timeoutMs)
    end if
    if accountPath <> "" then path = accountPath
    url = "https://api.mdblist.com" + path
    token = Mdb_Token(integ)
    if token = ""
        Mdb_Note(integ, L("sin sesión"))
        return { code: 0, body: "", json: invalid }
    end if
    r = Http_Request("GET", url, { Authorization: "Bearer " + token }, invalid, timeoutMs)
    if r.code = 401
        integ["mdbExpires"] = 0
        token = Mdb_Token(integ)
        if token <> "" then r = Http_Request("GET", url, { Authorization: "Bearer " + token }, invalid, timeoutMs)
    end if
    Mdb_Note(integ, "HTTP " + r.code.ToStr())
    return r
end function

sub Mdb_Note(integ as object, text as string)
    if Str_Of(integ.mdbLast) = text then return
    integ["mdbLast"] = text
    fresh = St_Integrations()
    fresh["mdbLast"] = text
    St_SaveIntegrations(fresh)
end sub

function Mdb_Code() as object
    if Config_MdbClientId() = "" then return { ok: false, error: L("MDBList no está disponible en esta versión del canal.") }
    r = Mdb_Post("/oauth/device-authorization/", { client_id: Config_MdbClientId(), scope: "write" })
    if r.code < 200 or r.code >= 300 or type(r.json) <> "roAssociativeArray" then return { ok: false, error: L("MDBList respondió con error ") + r.code.ToStr() + "." }
    j = r.json
    code = Str_Of(j.user_code)
    url = Str_Of(j.verification_uri)
    qr = Str_Of(j.verification_uri_complete)
    if qr = "" and url <> ""
        sep = "?"
        if Instr(1, url, "?") > 0 then sep = "&"
        qr = url + sep + "user_code=" + code.EncodeUriComponent()
    end if
    return { ok: true, userCode: code, deviceCode: Str_Of(j.device_code), url: url, qr: qr, interval: ToInt(j.interval, 5), expires: ToInt(j.expires_in, 600) }
end function

function Mdb_Poll(deviceCode as string) as object
    r = Mdb_Post("/oauth/token/", { client_id: Config_MdbClientId(), grant_type: "urn:ietf:params:oauth:grant-type:device_code", device_code: deviceCode, scope: "write" })
    if r.code >= 200 and r.code < 300 and type(r.json) = "roAssociativeArray" and Str_Of(r.json.access_token) <> ""
        integ = St_Integrations()
        Mdb_SaveTokens(integ, r.json)
        name = ""
        me = Mdb_Get("/user", integ, 10000)
        if type(me.json) = "roAssociativeArray"
            name = Str_Of(me.json.username)
            if name = "" then name = Str_Of(me.json.name)
        end if
        fresh = St_Integrations()
        fresh["mdbUser"] = name
        fresh["mdbEnabled"] = true
        St_SaveIntegrations(fresh)
        return { ok: true, status: "approved" }
    end if
    err = ""
    if type(r.json) = "roAssociativeArray" then err = Str_Of(r.json.error)
    if err = "authorization_pending" then return { ok: true, status: "pending" }
    if err = "slow_down" or r.code = 429 then return { ok: true, status: "slow" }
    if r.code = 0 then return { ok: true, status: "pending" }
    if err = "access_denied" then return { ok: false, status: "failed", error: L("Rechazaste el acceso en MDBList.") }
    return { ok: false, status: "failed", error: L("El código expiró o fue rechazado.") }
end function

' The ratings to show, from MDBList's answer, in Android TV's order. Numbers and
' colors are the ones of our Desktop app.
function Mdb_Row(ratings as dynamic, show as object) as object
    out = []
    if type(ratings) <> "roArray" then return out
    found = {}
    alias = { popcorn: "audience", tomatoesaudience: "audience" }
    for each r in ratings
        if type(r) = "roAssociativeArray"
            source = LCase(Str_Of(r.source))
            if alias.DoesExist(source) then source = alias[source]
            value = Mdb_Num(r.value)
            if source = "letterboxd" and Mdb_Num(r.score) >= 0 then value = Mdb_Num(r.score) / 20
            top = 100
            if source = "imdb" then top = 10
            if source = "letterboxd" then top = 5
            if value > 0 and value <= top and not found.DoesExist(source) then found[source] = value
        end if
    end for
    colors = { imdb: "0xF5C518FF", trakt: "0xED1C24FF", tmdb: "0x01B4E4FF", tomatoes: "0xFA320AFF", audience: "0xFA320AFF", letterboxd: "0x00E054FF", metacritic: "0xFFCC33FF" }
    for each key in ["imdb", "trakt", "tmdb", "tomatoes", "audience", "letterboxd", "metacritic"]
        if found.DoesExist(key) and Bool_Of(show[key], false)
            value = found[key]
            icon = "pkg:/images/s/mdb_" + key + ".png"
            if key = "tomatoes" and value < 60 then icon = "pkg:/images/s/mdb_tomatoes_rotten.png"
            if key = "audience" and value < 60 then icon = "pkg:/images/s/mdb_audience_stale.png"
            text = Mdb_Fmt(value, key = "imdb" or key = "letterboxd")
            if key = "tomatoes" or key = "audience" then text = text + "%"
            out.Push({ source: key, icon: icon, value: text, color: colors[key] })
        end if
    end for
    return out
end function

function Mdb_Num(v as dynamic) as float
    if v = invalid then return -1
    t = type(v)
    if t = "roInt" or t = "Integer" or t = "roInteger" or t = "LongInteger" or t = "roLongInteger" or t = "Float" or t = "roFloat" or t = "Double" or t = "roDouble" then return v
    if IsStr(v) and v <> "" then return Val(v)
    return -1
end function

function Mdb_Fmt(value as float, decimal as boolean) as string
    if not decimal then return Int(value + 0.5).ToStr()
    tenths = Int(value * 10 + 0.5)
    whole = Int(tenths / 10)
    return whole.ToStr() + "." + (tenths - whole * 10).ToStr()
end function
