' Sign-in and renewal for Trakt and Simkl, and every call that needs them.
' Both hand out short-lived keys, so each call renews the key first if it's due,
' and once more when the service refuses it.

function Tok_Now() as integer
    return CreateObject("roDateTime").AsSeconds()
end function

' Renew a little early, so a call never leaves with a dead key.
function Tok_Due(expires as dynamic, now as integer) as boolean
    at = ToInt(expires, 0)
    return at > 0 and now >= at - 300
end function

' What an answer to a renewal means: ok, over (sign in again) or later (keep the sign-in).
function Tok_Answer(code as integer, json as dynamic) as string
    err = ""
    if type(json) = "roAssociativeArray"
        if code >= 200 and code < 300 and Str_Of(json.access_token) <> "" then return "ok"
        err = Str_Of(json.error)
    end if
    if code >= 400 and code < 500 and err = "invalid_grant" then return "over"
    return "later"
end function

' Another task may have renewed the key meanwhile: take that one instead of
' spending the old renewal key twice.
function Tok_Adopt(integ as object, fresh as object, names as object) as boolean
    token = Str_Of(fresh[names[0]])
    if token = "" or token = Str_Of(integ[names[0]]) then return false
    for each k in names
        integ[k] = fresh[k]
    end for
    return true
end function

sub Tok_Put(pid as string, integ as object, values as object)
    fresh = St_IntegrationsFor(pid)
    for each k in values
        integ[k] = values[k]
        fresh[k] = values[k]
    end for
    St_SaveIntegrationsFor(pid, fresh)
end sub

function Trakt_Redirect(integ as object) as string
    if Config_TraktRedirect() <> "" then return Config_TraktRedirect()
    if Key_TraktSecret(integ) <> "" then return "urn:ietf:wg:oauth:2.0:oob"
    return "http://localhost:8765/trakt"
end function

' An app without a secret must leave the field out.
function Trakt_Body(integ as object, fields as object) as object
    fields["client_id"] = Key_TraktId(integ)
    secret = Key_TraktSecret(integ)
    if secret <> "" then fields["client_secret"] = secret
    return fields
end function

function Trakt_PollState(code as integer) as string
    if code >= 200 and code < 300 then return "approved"
    if code = 400 or code = 0 or code < 0 or code >= 500 then return "pending"
    if code = 429 then return "slow"
    return "failed"
end function

function Trakt_Keep(json as object, oldRefresh as string) as object
    refresh = Str_Of(json.refresh_token)
    if refresh = "" then refresh = oldRefresh
    return { traktToken: Str_Of(json.access_token), traktRefresh: refresh, traktExpires: Tok_Now() + ToInt(json.expires_in, 86400) }
end function

function Trakt_Renew(integ as object) as boolean
    names = ["traktToken", "traktRefresh", "traktExpires", "traktUser"]
    pid = St_ActiveProfile().id
    if Tok_Adopt(integ, St_IntegrationsFor(pid), names) then return true
    refresh = Str_Of(integ.traktRefresh)
    if refresh = "" then return false
    body = Trakt_Body(integ, { refresh_token: refresh, redirect_uri: Trakt_Redirect(integ), grant_type: "refresh_token" })
    r = Http_Request("POST", "https://auth.trakt.tv/oauth/token", Trakt_Headers(integ, false), body, 15000)
    state = Tok_Answer(r.code, r.json)
    if state = "ok"
        Tok_Put(pid, integ, Trakt_Keep(r.json, refresh))
        return true
    end if
    if Tok_Adopt(integ, St_IntegrationsFor(pid), names) then return true
    if state = "over" then Tok_Put(pid, integ, { traktToken: "", traktRefresh: "", traktExpires: 0, traktUser: "" })
    return false
end function

function Trakt_Get(path as string, integ as object) as object
    return Trakt_Call("GET", path, integ, invalid, 20000)
end function

function Trakt_Send(method as string, path as string, integ as object, body as dynamic) as object
    return Trakt_Call(method, path, integ, body, 15000)
end function

function Trakt_Call(method as string, path as string, integ as object, body as dynamic, timeoutMs as integer) as object
    url = "https://api.trakt.tv" + path
    if Tok_Due(integ.traktExpires, Tok_Now()) then Trakt_Renew(integ)
    r = Http_Request(method, url, Trakt_Headers(integ, true), body, timeoutMs)
    if r.code = 401 and Trakt_Renew(integ) then r = Http_Request(method, url, Trakt_Headers(integ, true), body, timeoutMs)
    return r
end function

function Simkl_Form(path as string, fields as object, integ as object) as object
    parts = ["client_id=" + Key_SimklId(integ).EncodeUriComponent()]
    for each k in fields
        parts.Push(k + "=" + Str_Of(fields[k]).EncodeUriComponent())
    end for
    return Http_Request("POST", "https://api.simkl.com" + path, { "Content-Type": "application/x-www-form-urlencoded" }, parts.Join("&"), 15000)
end function

' Simkl's sign-in with a code, version 2.
function Simkl_Code() as object
    integ = St_Integrations()
    if Key_SimklId(integ) = "" then return { ok: false, error: L("Simkl no está disponible en esta versión del canal.") }
    r = Simkl_Form("/oauth2/device", { scope: "media:read media:write" }, integ)
    if r.code < 200 or r.code >= 300 or type(r.json) <> "roAssociativeArray" or Str_Of(r.json.device_code) = "" then return { ok: false, error: L("Simkl respondió con error ") + r.code.ToStr() + "." }
    url = Str_Of(r.json.verification_uri)
    qr = Str_Of(r.json.verification_uri_complete)
    if qr = "" then qr = url
    if url = "" then url = qr
    return { ok: true, userCode: Str_Of(r.json.user_code), deviceCode: Str_Of(r.json.device_code), url: url, qr: qr, interval: ToInt(r.json.interval, 5), expires: ToInt(r.json.expires_in, 900) }
end function

function Simkl_PollState(code as integer, json as dynamic) as string
    err = ""
    if type(json) = "roAssociativeArray"
        if code >= 200 and code < 300 and Str_Of(json.access_token) <> "" then return "approved"
        err = Str_Of(json.error)
    end if
    if err = "slow_down" or code = 429 then return "slow"
    if err = "authorization_pending" or code <= 0 or code >= 500 then return "pending"
    return "failed"
end function

function Simkl_Keep(json as object, oldRefresh as string) as object
    refresh = Str_Of(json.refresh_token)
    if refresh = "" then refresh = oldRefresh
    expires = 0
    if ToInt(json.expires_in, 0) > 0 then expires = Tok_Now() + ToInt(json.expires_in, 0)
    return { simklToken: Str_Of(json.access_token), simklRefresh: refresh, simklExpires: expires }
end function

function Simkl_Poll(deviceCode as string) as object
    pid = St_ActiveProfile().id
    integ = St_IntegrationsFor(pid)
    r = Simkl_Form("/oauth2/token", { grant_type: "urn:ietf:params:oauth:grant-type:device_code", device_code: deviceCode }, integ)
    state = Simkl_PollState(r.code, r.json)
    if state = "failed" then return { ok: false, status: "failed", error: L("El código expiró o fue rechazado.") }
    if state <> "approved" then return { ok: true, status: state }
    Tok_Put(pid, integ, Simkl_Keep(r.json, ""))
    me = Simkl_Send("POST", "/users/settings", integ, {})
    if type(me.json) = "roAssociativeArray" and type(me.json.user) = "roAssociativeArray" then Tok_Put(pid, integ, { simklUser: Str_Of(me.json.user.name) })
    return { ok: true, status: "approved" }
end function

' A sign-in made before version 2 has no renewal key. It's used until Simkl refuses it.
function Simkl_Renew(integ as object) as boolean
    names = ["simklToken", "simklRefresh", "simklExpires", "simklUser"]
    pid = St_ActiveProfile().id
    if Tok_Adopt(integ, St_IntegrationsFor(pid), names) then return true
    refresh = Str_Of(integ.simklRefresh)
    if refresh = "" then return false
    r = Simkl_Form("/oauth2/token", { grant_type: "refresh_token", refresh_token: refresh }, integ)
    state = Tok_Answer(r.code, r.json)
    if state = "ok"
        Tok_Put(pid, integ, Simkl_Keep(r.json, refresh))
        return true
    end if
    if Tok_Adopt(integ, St_IntegrationsFor(pid), names) then return true
    if state = "over" then Tok_Put(pid, integ, { simklToken: "", simklRefresh: "", simklExpires: 0, simklUser: "" })
    return false
end function

function Simkl_Get(path as string, integ as object) as object
    return Simkl_Call("GET", path, integ, invalid, 30000)
end function

function Simkl_Send(method as string, path as string, integ as object, body as dynamic) as object
    return Simkl_Call(method, path, integ, body, 15000)
end function

function Simkl_Call(method as string, path as string, integ as object, body as dynamic, timeoutMs as integer) as object
    if Tok_Due(integ.simklExpires, Tok_Now()) then Simkl_Renew(integ)
    url = Simkl_Url(path, integ)
    r = Http_Request(method, url, { Authorization: "Bearer " + Str_Of(integ.simklToken) }, body, timeoutMs)
    if r.code = 401 and Simkl_Renew(integ) then r = Http_Request(method, url, { Authorization: "Bearer " + Str_Of(integ.simklToken) }, body, timeoutMs)
    return r
end function

' From 80 to 100: how much of a title counts as watched.
function Track_Threshold(v as dynamic) as integer
    n = ToInt(v, 80)
    if n < 80 then n = 80
    if n > 100 then n = 100
    return n
end function

' The day before which Trakt's history stays out of Continue Watching; 0 for all of it.
function Track_Cutoff(days as dynamic, now as integer) as integer
    n = ToInt(days, 60)
    if n <= 0 then return 0
    return now - n * 86400
end function

' Marks a service didn't take are tried again, only for that service.
function Track_OpsLeft(sent as object, now as dynamic, failed as object) as object
    left = []
    if failed.Count() > 0
        for each op in sent
            if type(op) = "roAssociativeArray" and ToInt(op.tries, 0) < 10
                again = {}
                again.Append(op)
                again.only = []
                for each t in failed
                    if Track_OpFor(op, t) then again.only.Push(t)
                end for
                again.tries = ToInt(op.tries, 0) + 1
                if again.only.Count() > 0 then left.Push(again)
            end if
        end for
    end if
    ' Two tasks may send at once: only what was sent goes, by content.
    gone = {}
    for each op in sent
        key = FormatJson(op)
        gone[key] = ToInt(gone[key], 0) + 1
    end for
    if type(now) = "roArray"
        for each op in now
            key = FormatJson(op)
            if ToInt(gone[key], 0) > 0 then gone[key] = gone[key] - 1 else left.Push(op)
        end for
    end if
    return left
end function

function Track_OpFor(op as object, service as string) as boolean
    if type(op.only) <> "roArray" then return true
    for each t in op.only
        if t = service then return true
    end for
    return false
end function

function Trakt_Headers(integ as object, withAuth as boolean) as object
    h = { "trakt-api-version": "2", "trakt-api-key": Key_TraktId(integ) }
    if withAuth and integ.traktToken <> "" then h["Authorization"] = "Bearer " + integ.traktToken
    return h
end function

function Simkl_Url(path as string, integ as object) as string
    sep = "?"
    if Instr(1, path, "?") > 0 then sep = "&"
    return "https://api.simkl.com" + path + sep + "client_id=" + Key_SimklId(integ) + "&app-name=nuviotv-roku&app-version=2.1"
end function
