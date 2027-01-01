' Work in a Task for a playlist's extra settings: trying the backup servers,
' putting a lineup on top of an Xtream account and keeping Sports-only channels apart.

' ---- Backup servers ----

' Tells the whole app which servers each login has. The one in use stays in use.
sub Source_Publish(lists as object)
    if m.global = invalid or not m.global.hasField("sourceLogins") then return
    old = {}
    for each login in Source_Logins()
        old[login.id] = login
    end for
    out = []
    for each lst in lists
        backups = Source_Backups(lst)
        if lst.on <> false and backups.Count() > 0
            hosts = [Iptv_Server(Str_Of(lst.server))]
            hosts.Append(backups)
            login = { id: Str_Of(lst.id), user: Str_Of(lst.user), pass: Str_Of(lst.pass), hosts: hosts, at: 0, checked: 0 }
            prev = old[login.id]
            if prev <> invalid and prev.user = login.user and prev.pass = login.pass and prev.hosts.Join(" ") = hosts.Join(" ")
                login.at = prev.at
                login.checked = ToInt(prev.checked, 0)
            end if
            out.Push(login)
        end if
    end for
    if out.Count() > 0 or old.Count() > 0 then m.global.setField("sourceLogins", out)
end sub

' No answer, or the server itself is broken. A refused login (401, 403) is an answer.
function Source_Down(code as integer) as boolean
    return code <= 0 or code >= 500
end function

' Asks each login with backups for its account, and moves on from a server that
' doesn't answer. Playlists without backups cost nothing.
sub Source_Check()
    now = CreateObject("roDateTime").AsSeconds()
    for each login in Source_Logins()
        if Abs(now - ToInt(login.checked, 0)) > 300
            routes = Source_Routes(login.hosts[0] + "/player_api.php?username=" + login.user.EncodeUriComponent() + "&password=" + login.pass.EncodeUriComponent())
            for each url in routes
                if not Source_Down(Iptv_Fetch(url, 8000, true).code)
                    Source_Use(url)
                    exit for
                end if
            end for
            list = Source_Logins()
            for each one in list
                if one.id = login.id then one.checked = now
            end for
            m.global.setField("sourceLogins", list)
        end if
    end for
end sub

function Source_Fetch(url as string, timeoutMs as integer) as object
    out = { code: 0, body: "" }
    for each one in Source_Routes(url)
        out = Iptv_Fetch(one, timeoutMs, true)
        if not Source_Down(out.code)
            Source_Use(one)
            return out
        end if
    end for
    return out
end function

function Source_FetchFile(url as string, path as string, timeoutMs as integer, info as dynamic, maxMb as integer) as integer
    code = 0
    for each one in Source_Routes(url)
        code = Iptv_FetchFile(one, path, timeoutMs, info, maxMb, true)
        if not Source_Down(code)
            Source_Use(one)
            return code
        end if
        if Iptv_Stale() then return code
    end for
    return code
end function

' ---- Loading a playlist ----

function Source_Into(lst as object, out as object) as object
    if not Source_SportsOnly(lst) then return out
    if m.srcSports = invalid then m.srcSports = []
    return m.srcSports
end function

' Movies and series of a Sports-only playlist would show in Home and Search.
function Source_ParseM3u(path as string, lst as object, out as object, epgs as object) as integer
    if Source_ImportVod(lst) then return Iptv_ParseM3u(path, lst, out, epgs)
    vod = m.vod
    m.vod = invalid
    n = Iptv_ParseM3u(path, lst, Source_Into(lst, out), epgs)
    m.vod = vod
    return n
end function

function Source_Xtream(lst as object, out as object, epgs as object) as integer
    into = Source_Into(lst, out)
    if Source_LineupUrl(lst) = "" then return Iptv_Xtream(lst, into, epgs)
    channels = []
    n = Iptv_Xtream(lst, channels, epgs)
    if n < 1 then return n
    picked = Source_ReadLineup(lst, channels, epgs)
    if picked.Count() > 0
        channels = picked
    else
        ' As our other apps: without a usable lineup, the provider's own channels.
        if m.srcFailed = invalid then m.srcFailed = []
        m.srcFailed.Push(Str_Of(lst.name) + " (" + L("orden de canales") + ")")
    end if
    into.Append(channels)
    return channels.Count()
end function

' Two refreshes can overlap, so each keeps its downloads in a file of its own.
function Source_ListFile() as string
    if m.srcListFile = invalid
        m.srcListFile = "cachefs:/iptv_list_" + CreateObject("roDeviceInfo").GetRandomUUID() + ".m3u"
    end if
    return m.srcListFile
end function

' A refresh that was cut short leaves its file behind.
sub Source_DropLists()
    for each name in CreateObject("roFileSystem").GetDirectoryListing("cachefs:/")
        if Left(name, 10) = "iptv_list_" then DeleteFile("cachefs:/" + name)
    end for
end sub

function Source_ReadLineup(lst as object, channels as object, epgs as object) as object
    tmp = Source_ListFile()
    DeleteFile(tmp)
    url = Source_LineupUrl(lst)
    if Instr(1, url, "://") = 0 then url = "http://" + url
    cap = 40
    if App_Lite() then cap = 15
    code = Iptv_FetchFile(Iptv_RawUrl(url), tmp, 120000, invalid, cap)
    entries = []
    if code >= 200 and code < 300
        vod = m.vod
        m.vod = invalid
        m.srcNames = true
        Iptv_ParseM3u(tmp, lst, entries, epgs)
        m.srcNames = false
        m.vod = vod
    end if
    DeleteFile(tmp)
    out = Source_ApplyLineup(entries, channels, Iptv_Server(Str_Of(lst.server)), Str_Of(lst.user), Str_Of(lst.pass))
    if Str_Of(lst.streamFormat) <> ""
        for each ch in out
            ch.u = Source_StreamFormat(Str_Of(ch.u), lst.streamFormat)
        end for
    end if
    Dbg_Log("iptv lineup code=" + code.ToStr() + " entries=" + entries.Count().ToStr() + " used=" + out.Count().ToStr() + Dbg_Mem())
    return out
end function

function Source_NameKey(name as string) as string
    s = name.Trim()
    if m.srcSpaces = invalid then m.srcSpaces = CreateObject("roRegex", "\s+", "")
    return LCase(m.srcSpaces.ReplaceAll(s, " "))
end function

' Two different streams under one name or guide id can't be told apart by it.
sub Source_Unique(map as object, key as string, c as object)
    if key = "" then return
    if not map.DoesExist(key)
        map[key] = c
    else if map[key] <> invalid
        if map[key].u <> c.u then map[key] = invalid
    end if
end sub

function Source_NoScheme(url as string) as string
    host = Source_Host(url)
    p = Instr(1, host, "://")
    if p = 0 then return ""
    return Mid(host, p + 3)
end function

' The lineup's entries, played through the account: names, order, groups, logos and
' guide ids from the lineup, everything else from the provider's channel. As
' XtreamLineup.kt: by stream id (only in links to this provider or with this
' login), then guide id, then name.
function Source_ApplyLineup(entries as object, channels as object, server as string, user as string, pass as string) as object
    out = []
    if entries.Count() = 0 then return out
    byStream = {}
    byGuide = {}
    byName = {}
    for i = 0 to channels.Count() - 1
        c = channels[i]
        Task_Yield(i + 1, 300)
        p = Instr(1, c.k, ":")
        Source_Unique(byStream, Mid(c.k, p + 1), c)
        Source_Unique(byGuide, Str_Of(c.t).Trim(), c)
        Source_Unique(byName, Source_NameKey(Str_Of(c.n)), c)
    end for
    home = Source_NoScheme(server)
    used = {}
    for i = 0 to entries.Count() - 1
        e = entries[i]
        Task_Yield(i + 1, 100)
        c = invalid
        x = Catch_Xtream(e.u)
        if x <> invalid
            same = (x.user = user or x.user = user.EncodeUriComponent()) and (x.pass = pass or x.pass = pass.EncodeUriComponent()) and user <> "" and pass <> ""
            if same or Source_NoScheme(x.base) = home then c = byStream[x.id]
        end if
        if c = invalid and Str_Of(e.t).Trim() <> "" then c = byGuide[Str_Of(e.t).Trim()]
        if c = invalid then c = byName[Source_NameKey(Str_Of(e.n))]
        if c = invalid and Str_Of(e.tn) <> "" then c = byName[Source_NameKey(e.tn)]
        if c <> invalid
            ch = { k: c.k, n: Str_Of(e.n), l: Str_Of(e.l), g: Str_Of(e.g), e: Str_Of(e.t).Trim(), t: Str_Of(e.t).Trim(), s: c.s, u: c.u }
            if ch.n = "" then ch.n = c.n
            if ch.l = "" then ch.l = c.l
            if ch.e = ""
                ch.e = c.e
                ch.t = c.t
            end if
            if Str_Of(c.cu) <> "" then ch.cu = c.cu
            if used.DoesExist(c.k)
                ' Listed twice, such as in its country and in sports: both stay.
                used[c.k] = used[c.k] + 1
                ch.k = c.k + "|lineup#" + used[c.k].ToStr()
                ch.t = ""
            else
                used[c.k] = 1
            end if
            out.Push(ch)
        end if
    end for
    return out
end function

' The provider's stream id in the last part of a channel's key.
function Source_StreamId(text as string) as string
    p = Instr(1, text, "|lineup#")
    if p > 0 then return Left(text, p - 1)
    return text
end function

' ---- Sports only ----

' Saves those channels in a file of their own that only Sports reads, and has the
' guide load their programs too.
sub Source_Finish(pack as object, errors as object)
    if m.srcFailed <> invalid then errors.Append(m.srcFailed)
    m.srcFailed = invalid
    list = m.srcSports
    m.srcSports = invalid
    file = Source_SportsFile(Iptv_Pid())
    if list = invalid or list.Count() = 0
        DeleteFile(file)
        Iptv_KeepRows("_s", "")
        m.srcOwn = 0
        return
    end if
    own = Iptv_Pack({ ok: true, errors: [], channels: Iptv_Merge(list) })
    WriteAsciiFile(file, own.rows)
    Iptv_KeepRows("_s", own.rows)
    m.srcOwn = own.count
    pack.wanted.Append(own.wanted)
    pack.past.Append(own.past)
    Dbg_Log("iptv sports only " + own.count.ToStr() + Dbg_Mem())
end sub

' Every channel Sports can use, as saved rows.
function Source_SportsRows() as string
    rows = Iptv_RowsText()
    own = Iptv_RowsText("_s")
    if own = "" then return rows
    if rows = "" then return own
    return rows + Chr(10) + own
end function
