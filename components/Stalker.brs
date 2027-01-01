' Stalker / Ministra portals: addresses, commands and dates. No network here.
'
' A portal is a playlist with type "stalker": server (its address), mac, user and
' pass (optional), and what a provider may add: sn, dev, dev2, sig, tz, lang.
' A channel keeps the portal's command, not a link: links are made when it's
' opened and expire. Its address is stalker:LIST|FLAG|CHANNEL|COMMAND.

function Stalker_Is(lst as dynamic) as boolean
    return type(lst) = "roAssociativeArray" and Str_Of(lst.type) = "stalker"
end function

' 00:1A:79:AA:BB:CC, however it was typed. "" if it isn't a MAC address.
function Stalker_Mac(text as string) as string
    raw = UCase(text.Trim())
    if not CreateObject("roRegex", "^[0-9A-F]{2}([:. -]?[0-9A-F]{2}){5}$", "").IsMatch(raw) then return ""
    hex = CreateObject("roRegex", "[^0-9A-F]", "").ReplaceAll(raw, "")
    parts = []
    for i = 1 to 11 step 2
        parts.Push(Mid(hex, i, 2))
    end for
    return parts.Join(":")
end function

function Stalker_Address(text as string) as string
    a = text.Trim()
    if a = "" then return ""
    if Instr(1, a, "://") = 0 then a = "http://" + a
    if Stalker_Url(a) = invalid then return ""
    return a
end function

' { origin, host, path, query } of a web address, or invalid.
function Stalker_Url(url as string) as dynamic
    f = CreateObject("roRegex", "^(https?)://([^/?#\s\\@]+)(/[^?#\s\\]*)?(\?[^#\s\\]*)?(#.*)?$", "i").Match(url)
    if f.Count() < 3 then return invalid
    out = { scheme: LCase(f[1]), host: f[2], path: "", query: "" }
    if f.Count() > 3 then out.path = f[3]
    if f.Count() > 4 then out.query = f[4]
    out.origin = out.scheme + "://" + out.host
    return out
end function

function Stalker_Ends(text as string, tail as string) as boolean
    return LCase(Right(text, Len(tail))) = tail
end function

' Where the portal may answer, in the order to try.
function Stalker_Endpoints(address as string) as object
    out = []
    u = Stalker_Url(address)
    if u = invalid then return out
    path = CreateObject("roRegex", "/+$", "").Replace(u.path, "")
    base = path
    explicit = false
    known = false
    for each tail in ["/c/index.html", "/c/index.php", "/server/load.php", "/portal.php", "/c"]
        if not known and Stalker_Ends(path, tail)
            base = Left(path, Len(path) - Len(tail))
            known = true
            explicit = Right(tail, 4) = ".php" and Left(tail, 3) <> "/c/"
        end if
    end for
    if not known
        parts = path.Split("/")
        last = parts[parts.Count() - 1]
        if Instr(1, last, ".") > 0
            explicit = true
            base = Left(path, Len(path) - Len(last) - 1)
        end if
    end if
    if explicit then out.Push(u.origin + path + u.query)
    more = [base + "/portal.php", base + "/server/load.php"]
    if base = "" then more.Push("/stalker_portal/server/load.php")
    for each p in more
        if out.Count() = 0 or out[0] <> u.origin + p then out.Push(u.origin + p)
    end for
    return out
end function

' The folder a portal is installed in, ending in a slash.
function Stalker_Base(endpoint as string) as string
    u = Stalker_Url(endpoint)
    if u = invalid then return ""
    path = u.path
    if Stalker_Ends(path, "/server/load.php") then return u.origin + Left(path, Len(path) - 15)
    cut = Len(path)
    while cut > 0 and Mid(path, cut, 1) <> "/"
        cut = cut - 1
    end while
    if cut = 0 then return u.origin + "/"
    return u.origin + Left(path, cut)
end function

function Stalker_Request(endpoint as string, params as object) as string
    parts = []
    for each p in params
        parts.Push(p[0] + "=" + Str_Any(p[1]).EncodeUriComponent())
    end for
    parts.Push("JsHttpRequest=1-xml")
    join = "?"
    if Instr(1, endpoint, "?") > 0 then join = "&"
    return endpoint + join + parts.Join("&")
end function

function Stalker_Agent() as string
    return "Mozilla/5.0 (QtEmbedded; U; Linux; C) AppleWebKit/533.3 (KHTML, like Gecko) MAG250 stbapp ver: 2 rev: 250 Safari/533.3"
end function

function Stalker_Headers(lst as object, endpoint as string, token as string) as object
    u = Stalker_Url(endpoint)
    out = { "X-User-Agent": "Model: " + Stalker_Or(lst.box, "MAG250") + "; Link: Ethernet", "Referer": Stalker_Base(endpoint) + "c/" }
    if u <> invalid then out["Origin"] = u.origin
    out["Cookie"] = "mac=" + Stalker_Mac(Str_Of(lst.mac)).EncodeUriComponent() + "; stb_lang=" + Stalker_Or(lst.lang, "en").EncodeUriComponent() + "; timezone=" + Stalker_Or(lst.tz, "UTC").EncodeUriComponent()
    if Str_Of(lst.sn) <> "" then out["SN"] = Str_Of(lst.sn)
    if token <> "" then out["Authorization"] = "Bearer " + token
    return out
end function

function Stalker_Or(v as dynamic, fallback as string) as string
    s = Str_Of(v).Trim()
    if s = "" then return fallback
    return s
end function

' ---- Answers ----

' true, false, or invalid when it isn't there. Portals write 1, "1" and true.
function Stalker_Flag(v as dynamic) as dynamic
    if v = invalid then return invalid
    if IsBool(v) then return v
    s = LCase(Str_Any(v).Trim())
    if s = "1" or s = "true" then return true
    if s = "0" or s = "false" then return false
    return invalid
end function

function Stalker_First(row as object, keys as object) as string
    for each k in keys
        v = row[k]
        ' Str_Any writes long whole numbers as 1.79e+09.
        if GetInterface(v, "ifInt") <> invalid and not IsStr(v) then return v.ToStr()
        v = Str_Any(v).Trim()
        if v <> "" then return v
    end for
    return ""
end function

' The rows of a list answer, or invalid if it isn't a list.
function Stalker_Rows(js as dynamic) as dynamic
    list = js
    if type(js) = "roAssociativeArray"
        list = js.data
        if list = invalid and not js.DoesExist("data") then list = js
        if type(list) = "roAssociativeArray"
            all = []
            for each k in list
                all.Push(list[k])
            end for
            list = all
        end if
    end if
    if type(list) <> "roArray" then return invalid
    out = []
    for each row in list
        if type(row) = "roAssociativeArray" then out.Push(row)
    end for
    if out.Count() = 0 and list.Count() > 0 then return invalid
    return out
end function

function Stalker_Denied(text as string) as boolean
    s = LCase(text.Trim())
    if Right(s, 1) = "." then s = Left(s, Len(s) - 1)
    for each one in ["authorization failed", "authentication failed", "not authorized", "unauthorized", "invalid token", "token expired", "access denied"]
        if s = one then return true
    end for
    return false
end function

' Reads one answer: { err, js }. err is "" when it worked.
function Stalker_Read(code as integer, body as string, action as string) as object
    out = { err: "", js: invalid, code: code }
    if code < 0 or code = 0
        out.err = "network"
        if code = -6 then out.err = "notfound"
        if code = -7 then out.err = "connect"
        if code = 0 or code = -28 then out.err = "timeout"
        if code = -35 or code = -51 or code = -58 or code = -60 or code = -77 then out.err = "tls"
        if code = -47 then out.err = "redirects"
    else if code = 401 or code = 403
        out.err = "auth"
    else if code = 404 or code = 405 or code = 501
        out.err = "unsupported"
    else if code < 200 or code > 299
        out.err = "server"
    else if Len(body) < 200 and Stalker_Denied(body)
        out.err = "auth"
    end if
    if out.err <> "" then return out
    root = ParseJson(body)
    if type(root) <> "roAssociativeArray" or not root.DoesExist("js")
        out.err = "invalid"
        return out
    end if
    js = root.js
    out.js = js
    if IsStr(js) and Stalker_Denied(js) then out.err = "auth"
    if type(js) = "roAssociativeArray"
        why = Stalker_First(js, ["error", "message"])
        low = LCase(why)
        if Stalker_Denied(why)
            out.err = "auth"
        else if low = "unknown action" or low = "unsupported action" or low = "not implemented"
            out.err = "unsupported"
        else if why <> "" and why <> "0" and action <> "get_profile" and action <> "create_link"
            out.err = "invalid"
        end if
    end if
    return out
end function

function Stalker_Text(err as string, code = 0 as integer) as string
    if err = "mac" then return L("La dirección MAC no es válida. Son 12 letras y números, por ejemplo 00:1A:79:AA:BB:CC.")
    if err = "address" then return L("La dirección del portal no es válida.")
    if err = "notfound" then return L("No se encontró la dirección del portal. Revisa que esté bien escrita.")
    if err = "connect" then return L("No se pudo conectar con el portal. Revisa la dirección y el puerto.")
    if err = "timeout" then return L("El portal tardó demasiado en responder. Intenta más tarde.")
    if err = "tls" then return L("Falló la conexión segura (https) con el portal. Prueba con http://.")
    if err = "redirects" or err = "network" then return L("No se pudo llegar al portal.")
    if err = "server" then return L("El portal respondió con un error (código {n}).").Replace("{n}", code.ToStr())
    if err = "auth" then return L("El portal no aceptó esta dirección MAC. Pide a tu proveedor que la registre.")
    if err = "blocked" then return L("Tu proveedor bloqueó o desactivó esta cuenta.")
    if err = "login" then return L("Este portal pide usuario y contraseña.")
    if err = "badlogin" then return L("El portal no aceptó el usuario o la contraseña.")
    if err = "device" then return L("Este portal pide más datos del equipo, y no se pueden escribir aquí.")
    if err = "empty" then return L("El portal no tiene canales para esta dirección MAC.")
    if err = "limit" then return L("La cuenta ya se está usando en otro equipo.")
    if err = "link" then return L("El portal no dio un enlace para este canal.")
    if err = "unsupported" then return L("En esta dirección no responde un portal Stalker. Revisa la dirección.")
    return L("El portal dio una respuesta que no se entiende. Revisa la dirección.")
end function

' ---- Commands and links ----

function Stalker_Pack(lid as string, fixed as boolean, id as string, cmd as string) as string
    flag = "t"
    if fixed then flag = "s"
    return "stalker:" + lid + "|" + flag + "|" + id.EncodeUriComponent() + "|" + cmd
end function

' { lid, fixed, id, cmd } of a channel's address, or invalid.
function Stalker_Unpack(url as string) as dynamic
    if Left(url, 8) <> "stalker:" then return invalid
    f = Mid(url, 9).Split("|")
    if f.Count() < 4 then return invalid
    lid = f.Shift()
    flag = f.Shift()
    id = f.Shift()
    return { lid: lid, fixed: flag = "s", id: id.DecodeUriComponent(), cmd: f.Join("|") }
end function

' A command without the name of the player it was written for.
function Stalker_Bare(cmd as string) as string
    s = cmd.Trim()
    f = CreateObject("roRegex", "^(ffmpeg|ffrt[234]?|auto)\s+(.*)$", "i").Match(s)
    if f.Count() > 2 then return f[2].Trim()
    return s
end function

function Stalker_Placeholder(host as string) as boolean
    h = LCase(host)
    if Left(h, 5) = "[::1]" then return true
    h = h.Split(":")[0]
    return h = "" or h = "localhost" or Right(h, 10) = ".localhost" or h = "0.0.0.0" or Left(h, 4) = "127."
end function

' The link inside a command, or "" when the portal has to make one.
function Stalker_Direct(cmd as string) as string
    raw = Stalker_Bare(cmd)
    u = Stalker_Url(raw)
    if u = invalid or Stalker_Placeholder(u.host) then return ""
    return raw
end function

' The link in the portal's answer, complete. "" if there is none.
function Stalker_Resolved(answer as string, endpoint as string, cmd as string) as string
    raw = Stalker_Bare(answer)
    if raw = "" or CreateObject("roRegex", "[\s\\]", "").IsMatch(raw) then return ""
    home = Stalker_Url(endpoint)
    if home = invalid then return ""
    low = LCase(raw)
    if Left(low, 7) = "http://" or Left(low, 8) = "https://"
        url = raw
    else if Left(raw, 2) = "//"
        url = home.scheme + ":" + raw
    else if Left(raw, 1) = "?"
        was = Stalker_Bare(cmd)
        if Left(was, 1) <> "/" and LCase(Left(was, 4)) <> "http" then return ""
        full = Stalker_Resolved(was, endpoint, "")
        if full = "" then return ""
        url = full.Split("?")[0] + raw
    else if Left(raw, 1) = "/"
        base = Stalker_Url(Stalker_Base(endpoint)).path
        base = Left(base, Len(base) - 1)
        if base <> "" and Left(raw, Len(base) + 1) <> base + "/" then raw = base + raw
        url = home.origin + raw
    else if Instr(1, raw.Split("/")[0], ":") = 0
        url = Stalker_Base(endpoint) + raw
    else
        return ""
    end if
    u = Stalker_Url(url)
    if u = invalid or Stalker_Placeholder(u.host) then return ""
    return url
end function

function Stalker_Image(raw as string, endpoint as string) as string
    if raw = "" then return ""
    low = LCase(raw)
    if Left(low, 7) = "http://" or Left(low, 8) = "https://"
        url = raw
    else
        u = Stalker_Url(endpoint)
        if u = invalid then return ""
        if Left(raw, 2) = "//"
            url = u.scheme + ":" + raw
        else if Left(raw, 1) = "/"
            url = u.origin + raw
        else
            url = Stalker_Base(endpoint) + raw
        end if
    end if
    p = Stalker_Url(url)
    if p = invalid or Stalker_Placeholder(p.host) then return ""
    return url
end function

' The same stream as HLS, which a Roku plays best. The link itself if unknown.
function Stalker_Hls(url as string) as string
    u = Stalker_Url(url)
    if u = invalid then return url
    low = LCase(u.path)
    if Right(low, 5) = ".m3u8" then return url
    if Right(low, 3) = ".ts" then return u.origin + Left(u.path, Len(u.path) - 3) + ".m3u8" + u.query
    if Right(low, 7) = "/mpegts" then return u.origin + Left(u.path, Len(u.path) - 6) + "index.m3u8" + u.query
    ext = CreateObject("roRegex", "([?&]extension=)ts(&|$)", "i")
    if ext.IsMatch(u.query) then return u.origin + u.path + ext.Replace(u.query, "\1m3u8\2")
    if CreateObject("roRegex", "^/(live/)?[^/]+/[^/]+/\d+$", "i").IsMatch(u.path) then return u.origin + u.path + ".m3u8" + u.query
    return url
end function

' ---- Channels and programs ----

' Portals write how long they keep programs in hours, others in days.
function Stalker_Days(n as integer) as integer
    if n >= 24 and (n mod 24 = 0 or n > 31) then return Int((n + 23) / 24)
    return n
end function

' Seconds of a date from the portal, 0 if unknown. Dates without a zone are in tz.
function Stalker_Time(text as string, tz as string) as integer
    if CreateObject("roRegex", "^\d{9,13}$", "").IsMatch(text)
        if Len(text) > 11 then return Left(text, Len(text) - 3).ToInt()
        return text.ToInt()
    end if
    f = CreateObject("roRegex", "^(\d{4}-\d\d-\d\d)[ T](\d\d:\d\d)(:\d\d)?", "").Match(text)
    if f.Count() < 3 or (tz <> "UTC" and tz <> "GMT" and tz <> "Etc/UTC") then return 0
    d = CreateObject("roDateTime")
    d.FromISO8601String(f[1] + "T" + f[2] + ":00Z")
    return d.AsSeconds()
end function

' Programs of one channel: [{ a, b, t, d, r }], r is what a replay is asked for by.
function Stalker_Programs(rows as dynamic, tz as string) as object
    out = []
    if type(rows) <> "roArray" then return out
    for each row in rows
        a = Stalker_Time(Stalker_First(row, ["start_timestamp", "start", "time"]), tz)
        b = Stalker_Time(Stalker_First(row, ["stop_timestamp", "end_timestamp", "stop", "time_to"]), tz)
        if a > 0 and b > a
            pr = { a: a, b: b, t: Stalker_Line(Stalker_First(row, ["name", "title"])), d: Stalker_Line(Stalker_First(row, ["descr", "description", "plot"])), r: "" }
            if Len(pr.d) > 320 then pr.d = Left(pr.d, 317) + "..."
            archive = invalid
            for each k in ["mark_archive", "is_archive", "archive"]
                if archive = invalid then archive = Stalker_Flag(row[k])
            end for
            id = Stalker_First(row, ["id", "program_id"])
            if Bool_Of(archive, false) and CreateObject("roRegex", "^[A-Za-z0-9_-]{1,256}$", "").IsMatch(id) then pr.r = id
            out.Push(pr)
        end if
    end for
    return out
end function

function Stalker_Line(text as string) as string
    return text.Replace(Chr(9), " ").Replace(Chr(10), " ").Replace(Chr(13), "")
end function

' Two lists of programs as one, sorted, each start once.
function Stalker_Join(one as dynamic, two as dynamic) as object
    all = []
    seen = {}
    for each list in [two, one]
        if type(list) = "roArray"
            for each pr in list
                if not seen.DoesExist(pr.a.ToStr())
                    seen[pr.a.ToStr()] = true
                    all.Push(pr)
                end if
            end for
        end if
    end for
    all.SortBy("a")
    return all
end function

' ---- Adding one ----

' A new playlist from what was typed: { err, lst }.
function Stalker_Entry(form as object, pid as string) as object
    lst = { id: CreateObject("roDeviceInfo").GetRandomUUID(), type: "stalker", name: Str_Of(form.name).Trim(), url: "", server: Stalker_Address(Str_Of(form.server)), mac: Stalker_Mac(Str_Of(form.mac)), user: Str_Of(form.user), pass: Str_Of(form.pass), epg: "", on: true, owner: pid, shared: false }
    if lst.server = "" then return { err: "address", lst: lst }
    if lst.mac = "" then return { err: "mac", lst: lst }
    if lst.name = "" then lst.name = Stalker_Url(lst.server).host
    for each k in ["sn", "dev", "dev2", "sig", "tz", "lang"]
        if form.DoesExist(k) then lst[k] = form[k]
    end for
    if Bool_Of(form.shared, false) then lst.shared = true
    if Bool_Of(form.sports, false) then lst.sportsonly = true
    return { err: "", lst: lst }
end function

function Stalker_EditForm(lst as object) as object
    form = {}
    form.Append(lst)
    return form
end function

sub Stalker_ApplyEdit(lst as object, edited as object)
    for each k in ["name", "server", "mac", "user", "pass"]
        lst[k] = edited[k]
    end for
end sub
