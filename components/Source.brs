' Extra settings of a playlist: backup servers, Sports only and a channel lineup.
' They are fields of the saved playlist: backups (a list), sportsonly, lineup.
'
' Everything saved keeps the main server's address, so channel ids, favorites and
' the channel files are the same whichever server is in use. An address is only
' changed right before it's opened, from m.global.sourceLogins:
' [{ id, user, pass, hosts, at }], where at is the server in use.

function Source_MaxBackups() as integer
    return 5
end function

' A server address without its default port and last "/", or "" if it isn't one.
function Source_Host(text as string) as string
    s = text.Trim()
    if s = "" then return ""
    if Instr(1, s, "://") = 0 then s = "http://" + s
    f = CreateObject("roRegex", "^(https?)://([^\s/?#@\\:]+)(:\d{1,5})?(/[^\s?#@\\]*)?$", "i").Match(s)
    if f.Count() < 3 then return ""
    port = ""
    path = ""
    if f.Count() > 3 then port = f[3]
    if f.Count() > 4 then path = f[4]
    scheme = LCase(f[1])
    if (scheme = "http" and port = ":80") or (scheme = "https" and port = ":443") then port = ""
    path = CreateObject("roRegex", "/+$", "").Replace(path, "")
    path = CreateObject("roRegex", "/(player_api|get|xmltv)\.php$", "i").Replace(path, "")
    return scheme + "://" + LCase(f[2]) + port + path
end function

' The usable addresses of a list, without repeats or the main one.
function Source_HostList(values as dynamic, main as string) as object
    out = []
    if type(values) <> "roArray" then return out
    seen = {}
    seen[Source_Host(main)] = true
    for each v in values
        host = Source_Host(Str_Of(v))
        if host <> "" and not seen.DoesExist(host) and out.Count() < Source_MaxBackups()
            seen[host] = true
            out.Push(host)
        end if
    end for
    return out
end function

function Source_IsXtream(lst as object) as boolean
    return Str_Of(lst.type) = "xtream"
end function

function Source_Backups(lst as object) as object
    if not Source_IsXtream(lst) then return []
    return Source_HostList(lst.backups, Str_Of(lst.server))
end function

function Source_SportsOnly(lst as object) as boolean
    return Bool_Of(lst.sportsonly, false)
end function

function Source_ImportVod(lst as object) as boolean
    return not Source_SportsOnly(lst) and Bool_Of(lst.importVod, true)
end function

function Source_LineupUrl(lst as object) as string
    if not Source_IsXtream(lst) then return ""
    return Str_Of(lst.lineup).Trim()
end function

' What of these changes the saved channels; "" for a playlist without them.
function Source_Sig(lst as object) as string
    out = ""
    if Source_SportsOnly(lst) then out = "|sports"
    if not Bool_Of(lst.importVod, true) then out = out + "|novod"
    if Str_Of(lst.type) = "addon" then out = out + "|" + Str_Of(lst.addontype) + "|" + Str_Of(lst.addoncat)
    if lst.guideMatch = false then out = out + "|nomatch"
    if Source_LineupUrl(lst) <> "" then out = out + "|" + Source_LineupUrl(lst)
    if Str_Of(lst.userAgent) <> "" then out = out + "|agent=" + FormatJson(lst.userAgent)
    if lst.liveEnabled = false then out = out + "|nolive"
    if IsBool(lst.builtInGuide) then out = out + "|builtin=" + lst.builtInGuide.ToStr()
    if Str_Of(lst.streamFormat) <> "" then out = out + "|format=" + lst.streamFormat
    if ToInt(lst.guideShift, 0) <> 0 then out = out + "|shift=" + Str_Any(lst.guideShift)
    return out
end function

function Source_SportsFile(pid as string) as string
    return "cachefs:/iptv_rows_" + pid + "_s.txt"
end function

' ---- The server in use ----

function Source_Logins() as object
    if m.global = invalid or not m.global.hasField("sourceLogins") then return []
    list = m.global.sourceLogins
    if type(list) <> "roArray" then return []
    return list
end function

' The login an address belongs to: { login, host, rest }, or invalid.
function Source_Find(url as string) as dynamic
    for each login in Source_Logins()
        for i = 0 to login.hosts.Count() - 1
            n = Len(login.hosts[i])
            if LCase(Left(url, n + 1)) = LCase(login.hosts[i]) + "/"
                rest = Mid(url, n + 1)
                user = login.user.EncodeUriComponent()
                pass = login.pass.EncodeUriComponent()
                if Instr(1, rest, "/" + login.user + "/" + login.pass + "/") > 0 or Instr(1, rest, "/" + user + "/" + pass + "/") > 0 or Instr(1, rest + "&", "username=" + user + "&password=" + pass + "&") > 0 or Instr(1, rest + "&", "username=" + login.user + "&password=" + login.pass + "&") > 0
                    return { login: login, host: i, rest: rest }
                end if
            end if
        end for
    end for
    return invalid
end function

' The same address on each server, the one in use first. Only itself for others.
function Source_Routes(url as string) as object
    hit = Source_Find(url)
    if hit = invalid then return [url]
    hosts = hit.login.hosts
    first = ToInt(hit.login.at, 0)
    if first < 0 or first >= hosts.Count() then first = 0
    out = [hosts[first] + hit.rest]
    for i = 0 to hosts.Count() - 1
        if i <> first then out.Push(hosts[i] + hit.rest)
    end for
    return out
end function

function Source_Url(url as string) as string
    return Source_Routes(url)[0]
end function

' The server of this address answered: use it from now on.
sub Source_Use(url as string)
    hit = Source_Find(url)
    if hit = invalid or hit.host = ToInt(hit.login.at, 0) then return
    list = Source_Logins()
    for each login in list
        if login.id = hit.login.id then login.at = hit.host
    end for
    m.global.setField("sourceLogins", list)
    Dbg_Log("xtream server " + (hit.host + 1).ToStr() + " in use")
end sub

' Ways to open something ({ url, fmt }): all on the server in use, then the best
' two on each of the others.
function Source_Attempts(attempts as object) as object
    if attempts.Count() = 0 or Source_Logins().Count() = 0 then return attempts
    out = []
    more = []
    for n = 0 to attempts.Count() - 1
        routes = Source_Routes(attempts[n].url)
        for i = 0 to routes.Count() - 1
            item = {}
            item.Append(attempts[n])
            item.url = routes[i]
            if i = 0
                out.Push(item)
            else if n < 2
                item.route = i
                more.Push(item)
            end if
        end for
    end for
    for i = 1 to Source_MaxBackups()
        for each item in more
            if item.route = i then out.Push(item)
        end for
    end for
    return out
end function

' A web address typed by someone, or "".
function Source_CleanUrl(text as string) as string
    url = text.Trim()
    if url <> "" and Instr(1, url, "://") = 0 then url = "http://" + url
    if CreateObject("roRegex", "^https?://[^\s/]+\S*$", "i").IsMatch(url) then return url
    return ""
end function

' Only switch recognized HTTP stream suffixes; leave opaque URLs alone.
function Source_StreamFormat(url as string, wanted as string) as string
    if wanted <> "ts" and wanted <> "m3u8" then return url
    if m.sourceFormatRx = invalid then m.sourceFormatRx = CreateObject("roRegex", "\.(?:m3u8|ts)(?=[?#]|$)", "i")
    cut = Instr(1, url, "?")
    hash = Instr(1, url, "#")
    if hash > 0 and (cut = 0 or hash < cut) then cut = hash
    if cut > 0 then return m.sourceFormatRx.Replace(Left(url, cut - 1), "." + wanted) + Mid(url, cut)
    return m.sourceFormatRx.Replace(url, "." + wanted)
end function

function Source_BuiltIn(lst as object) as boolean
    if IsBool(lst.builtInGuide) then return lst.builtInGuide
    if lst.type = "stalker" then return true
    return Str_Of(lst.epg).Trim() = "" or Bool_Of(lst.epgAdd, false)
end function
