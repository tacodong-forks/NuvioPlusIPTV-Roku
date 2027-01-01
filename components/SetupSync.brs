' Setup Sync for playlists: the rules, without network or screens.
'
' Our apps keep one saved Live TV setup per Nuvio account. It is Android's
' preference export, { key: { t, v } }. This app changes "playlists" and
' Sports league choices, which are stored as JSON strings. Everything else
' is cut out of the text that
' came in and put back as it was, never parsed and written again: ParseJson and
' FormatJson can change key case, long numbers and some characters.
'
' Playlists are combined one by one against what this profile and the saved copy
' agreed on last time (base). Each profile syncs its own playlists. A playlist
' that is missing here only counts as removed if someone removed it (gone).

' ---- JSON as text ----

' The members of an object or list: [{ k, v }], both as raw text. invalid if it can't be read.
function SSync_Members(text as string) as dynamic
    q = Chr(34)
    segs = text.Split(q)
    out = []
    depth = 0
    inside = false
    isObject = false
    done = false
    fromSeg = 0
    fromPos = 0
    key = invalid
    last = segs.Count() - 1
    for i = 0 to last
        seg = segs[i]
        if inside
            if Right(seg, 1) = "\"
                n = 1
                size = Len(seg)
                while n < size and Mid(seg, size - n, 1) = "\"
                    n = n + 1
                end while
                if n mod 2 = 0 then inside = false
            else
                inside = false
            end if
        else
            for j = 1 to Len(seg)
                c = Mid(seg, j, 1)
                if done
                    if c.Trim() <> "" then return invalid
                else if c = "{" or c = "["
                    depth = depth + 1
                    if depth = 1
                        isObject = c = "{"
                        fromSeg = i
                        fromPos = j + 1
                    end if
                else if depth = 0
                    if c.Trim() <> "" then return invalid
                else if c = "}" or c = "]"
                    depth = depth - 1
                    if depth = 0
                        value = SSync_Cut(segs, fromSeg, fromPos, i, j)
                        if value <> ""
                            if isObject and key = invalid then return invalid
                            out.Push({ k: key, v: value })
                        else if key <> invalid or out.Count() > 0
                            return invalid
                        end if
                        done = true
                    end if
                else if depth = 1 and c = ","
                    value = SSync_Cut(segs, fromSeg, fromPos, i, j)
                    if value = "" or (isObject and key = invalid) then return invalid
                    out.Push({ k: key, v: value })
                    key = invalid
                    fromSeg = i
                    fromPos = j + 1
                else if depth = 1 and c = ":" and isObject and key = invalid
                    key = SSync_Cut(segs, fromSeg, fromPos, i, j)
                    if Len(key) < 2 or Left(key, 1) <> q or Right(key, 1) <> q then return invalid
                    key = Mid(key, 2, Len(key) - 2)
                    fromSeg = i
                    fromPos = j + 1
                end if
            end for
            if done
                if i < last then return invalid
            else if depth = 0
                return invalid
            end if
            inside = true
        end if
    end for
    if not done then return invalid
    return out
end function

function SSync_Cut(segs as object, fromSeg as integer, fromPos as integer, toSeg as integer, toPos as integer) as string
    if fromSeg = toSeg then return Mid(segs[fromSeg], fromPos, toPos - fromPos).Trim()
    parts = [Mid(segs[fromSeg], fromPos)]
    for i = fromSeg + 1 to toSeg - 1
        parts.Push(segs[i])
    end for
    parts.Push(Left(segs[toSeg], toPos - 1))
    return parts.Join(Chr(34)).Trim()
end function

function SSync_Object(members as object) as string
    q = Chr(34)
    parts = []
    for each e in members
        parts.Push(q + e.k + q + ":" + e.v)
    end for
    return "{" + parts.Join(",") + "}"
end function

function SSync_Find(members as object, key as string) as dynamic
    for each e in members
        if e.k = key then return e
    end for
    return invalid
end function

' One raw value as a BrightScript value.
function SSync_Value(raw as string) as dynamic
    v = ParseJson("[" + raw + "]")
    if type(v) <> "roArray" or v.Count() <> 1 then return invalid
    return v[0]
end function

function SSync_Raw(v as dynamic) as string
    text = FormatJson([v]).Trim()
    if Len(text) < 3 then return ""
    return Mid(text, 2, Len(text) - 2).Trim()
end function

' The JSON inside a raw JSON string. Characters above 127 written as \uXXXX stay
' written that way: they mean the same one level down. invalid if it can't be read.
function SSync_Unwrap(raw as string) as dynamic
    q = Chr(34)
    if Len(raw) < 2 or Left(raw, 1) <> q or Right(raw, 1) <> q then return invalid
    parts = Mid(raw, 2, Len(raw) - 2).Split("\")
    out = [parts[0]]
    slashes = 0
    i = 1
    while i < parts.Count()
        p = parts[i]
        if p = ""
            i = i + 1
            if i >= parts.Count() then return invalid
            out.Push("\" + parts[i])
            if parts[i] = "" then slashes = slashes + 1 else slashes = 0
        else
            c = Left(p, 1)
            rest = Mid(p, 2)
            if c = "n"
                c = Chr(10)
            else if c = "r"
                c = Chr(13)
            else if c = "t"
                c = Chr(9)
            else if c = "u"
                hex = Left(rest, 4)
                if not CreateObject("roRegex", "^[0-9a-f]{4}$", "i").IsMatch(hex) then return invalid
                rest = Mid(rest, 5)
                n = Val(hex, 16)
                if n > 127
                    if slashes mod 2 = 1 then return invalid
                    c = "\u" + hex
                else if n > 31 or n = 9 or n = 10 or n = 13
                    c = Chr(n)
                else
                    return invalid
                end if
            else if c <> q and c <> "/"
                return invalid
            end if
            out.Push(c + rest)
            if c = "\" and rest = "" then slashes = slashes + 1 else slashes = 0
        end if
        i = i + 1
    end while
    return out.Join("")
end function

function SSync_Wrap(text as string) as string
    q = Chr(34)
    t = text.Replace("\", "\\").Replace(q, "\" + q)
    return q + t.Replace(Chr(10), "\n").Replace(Chr(13), "\r").Replace(Chr(9), "\t") + q
end function

' ---- The saved setup ----

' The answer of the service: { ok, revision, data } with raw text.
function SSync_ReadReply(body as string) as object
    bad = { ok: false }
    if type(ParseJson(body)) <> "roAssociativeArray" then return bad
    members = SSync_Members(body)
    if members = invalid then return bad
    data = SSync_Find(members, "data")
    if data = invalid or Left(data.v, 1) <> "{" then return bad
    revision = "0"
    r = SSync_Find(members, "revision")
    if r <> invalid then revision = r.v
    if not CreateObject("roRegex", "^[0-9]+$", "").IsMatch(revision) then return bad
    return { ok: true, revision: revision, data: data.v }
end function

' The playlist list inside a saved setup: { ok, found, text }.
' ok is false when it's there but can't be read: nothing may be changed then.
function SSync_ReadPlaylists(data as string) as object
    bad = { ok: false, found: false, text: "[]" }
    members = SSync_Members(data)
    if members = invalid then return bad
    entry = invalid
    for each e in members
        if e.k = "playlists"
            if entry <> invalid then return bad
            entry = e
        end if
    end for
    if entry = invalid then return { ok: true, found: false, text: "[]" }
    inner = SSync_Members(entry.v)
    if inner = invalid or Left(entry.v, 1) <> "{" then return bad
    v = SSync_Find(inner, "v")
    if v = invalid then return bad
    text = v.v
    if Left(text, 1) = Chr(34) then text = SSync_Unwrap(text)
    if text = invalid then return bad
    text = text.Trim()
    if Left(text, 1) <> "[" or type(ParseJson(text)) <> "roArray" or SSync_Members(text) = invalid then return bad
    return { ok: true, found: true, text: text }
end function

' The guides added in the saved setup and the ones picked by hand for a channel.
' Only read, never written: { list: [{ id, url, shift }], picks: { channel: guide + Chr(1) + guide channel } }.
function SSync_ReadGuides(data as string) as object
    out = { list: [], picks: {} }
    members = SSync_Members(data)
    if members = invalid then return out
    list = SSync_Entry(members, "epg_sources")
    if type(list) = "roArray"
        for each g in list
            if type(g) = "roAssociativeArray" and Bool_Of(g.enabled, true) and LCase(Left(Str_Of(g.url).Trim(), 4)) = "http" and out.list.Count() < 8
                out.list.Push({ id: Str_Of(g.id), url: Str_Of(g.url).Trim(), shift: ToInt(g.shiftMinutes, 0) })
            end if
        end for
    end if
    ids = {}
    for each g in out.list
        ids[g.id] = true
    end for
    picks = SSync_Entry(members, "epg_overrides")
    if type(picks) = "roAssociativeArray"
        for each k in picks
            v = Str_Of(picks[k])
            p = Instr(1, v, Chr(1))
            parts = k.Split("|")
            if p > 1 and Left(v, 2) <> "__" and parts.Count() >= 3
                ' Any other guide is a playlist's own.
                src = Left(v, p - 1)
                if not ids.DoesExist(src) then src = "own"
                out.picks[parts[0] + ":" + Mid(k, Len(parts[0]) + 1)] = src + Mid(v, p)
            end if
        end for
    end if
    return out
end function

' What this profile follows in Sports, as saved by the TV app. invalid if nothing is.
function SSync_ReadFollows(data as string, pid as string) as dynamic
    members = SSync_Members(data)
    if members = invalid then return invalid
    key = "sports_mine"
    index = 1
    if Left(pid, 1) = "n" then index = ToInt(Mid(pid, 2), 1)
    if index > 1 then key = key + "_p" + index.ToStr()
    v = SSync_Entry(members, key)
    if type(v) <> "roAssociativeArray" then return invalid
    out = { teams: [], leagues: [], names: [] }
    if type(v.teams) = "roArray"
        for each t in v.teams
            if type(t) = "roAssociativeArray" and Str_Of(t.l) <> "" and Str_Any(t.id) <> ""
                color = ""
                n = Str_Any(t.c)
                if n <> "" and t.c <> invalid then color = SSync_Hex(t.c)
                out.teams.Push({ lg: Str_Of(t.l), id: Str_Any(t.id), name: Str_Of(t.n), abbr: Str_Of(t.a), color: color, logo: Str_Of(t.logo) })
            end if
        end for
    end if
    for each k in ["pins", "leagues"]
        if type(v[k]) = "roArray"
            for each id in v[k]
                if Str_Of(id) <> "" then out.leagues.Push(Str_Of(id))
            end for
        end if
    end for
    if type(v.words) = "roArray"
        for each w in v.words
            if Str_Of(w) <> "" then out.names.Push({ n: Str_Of(w), lg: "", t: "" })
        end for
    end if
    return out
end function

' An Android color number (0xAARRGGBB, may be negative) as RRGGBB.
function SSync_Hex(c as dynamic) as string
    left0 = 0# + c
    if left0 < 0 then left0 = left0 + 4294967296#
    out = ""
    for i = 1 to 6
        rest = Int(left0 / 16#)
        digit = Int(left0 - 0# - rest * 16#)
        out = Mid("0123456789abcdef", digit + 1, 1) + out
        left0 = 0# + rest
    end for
    return out
end function

function SSync_Entry(members as object, key as string) as dynamic
    e = SSync_Find(members, key)
    if e = invalid then return invalid
    j = ParseJson(e.v)
    if type(j) <> "roAssociativeArray" then return invalid
    v = j.v
    if IsStr(v) then v = ParseJson(v)
    return v
end function

' The saved setup with another playlist list, or invalid.
function SSync_WithPlaylists(data as string, text as string) as dynamic
    members = SSync_Members(data)
    if members = invalid then return invalid
    entry = SSync_Find(members, "playlists")
    if entry = invalid
        entry = { k: "playlists", v: "" }
        members.Push(entry)
    end if
    inner = invalid
    if entry.v <> "" then inner = SSync_Members(entry.v)
    v = invalid
    if inner <> invalid then v = SSync_Find(inner, "v")
    if v <> invalid and Left(entry.v, 1) = "{"
        if Left(v.v, 1) = "[" then v.v = text else v.v = SSync_Wrap(text)
        entry.v = SSync_Object(inner)
    else
        entry.v = SSync_Object([{ k: "t", v: SSync_Raw("str") }, { k: "v", v: SSync_Wrap(text) }])
    end if
    out = SSync_Object(members)
    if type(ParseJson(out)) <> "roAssociativeArray" then return invalid
    check = SSync_ReadPlaylists(out)
    if not check.ok or check.text <> text then return invalid
    return out
end function

function SSync_Body(revision as string, device as string, deviceId as string, data as string) as string
    return SSync_Object([{ k: "baseRevision", v: revision }, { k: "device", v: SSync_Raw(device) }, { k: "deviceId", v: SSync_Raw(deviceId) }, { k: "data", v: data }])
end function

' ---- Playlists ----

function SSync_Map() as object
    aa = CreateObject("roAssociativeArray")
    aa.SetModeCaseSensitive()
    return aa
end function

function SSync_Field(members as object, key as string) as dynamic
    e = SSync_Find(members, key)
    if e = invalid then return invalid
    return SSync_Value(e.v)
end function

function SSync_Text(members as object, key as string) as string
    return Str_Any(SSync_Field(members, key)).Trim()
end function

' Set to something other than null, false, 0 or "".
function SSync_Filled(members as object, key as string) as boolean
    e = SSync_Find(members, key)
    if e = invalid then return false
    return not (e.v = "null" or e.v = "false" or e.v = "0" or e.v = Chr(34) + Chr(34))
end function

' A saved playlist: its id, what this app can play of it (src, invalid for other
' kinds), and whether it is turned off for Live TV on the other devices.
function SSync_Item(raw as string) as object
    it = { raw: raw, id: "", src: invalid, off: false }
    if Left(raw, 1) <> "{" then return it
    f = SSync_Members(raw)
    if f = invalid then return it
    it.id = SSync_Text(f, "id")
    off = SSync_Field(f, "enabled")
    if IsBool(off) and not off then it.off = true
    off = SSync_Field(f, "importLive")
    if IsBool(off) and not off then it.off = true
    kind = LCase(SSync_Text(f, "sourceType"))
    if kind = "" then kind = LCase(SSync_Text(f, "providerKind"))
    server = SSync_Text(f, "xtreamServer")
    url = SSync_Text(f, "url")
    name = SSync_Text(f, "name")
    if kind = "stalker" or SSync_Filled(f, "stalkerConfig") or SSync_Filled(f, "stalker")
        config = SSync_Field(f, "stalkerConfig")
        if type(config) <> "roAssociativeArray" then config = SSync_Field(f, "stalker")
        it.src = Stalker_FromCloud(name, config)
    else if kind = "xtream" or (kind = "" and server <> "")
        if server <> "" then it.src = { type: "xtream", name: name, url: "", server: server, user: SSync_Text(f, "xtreamUsername"), pass: Str_Any(SSync_Field(f, "xtreamPassword")) }
    else if kind = "addon"
        it.src = Source_ReadAddon(f, name, url)
    else if kind = "m3u" or kind = ""
        if url <> "" then it.src = { type: "m3u", name: name, url: url, server: "", user: "", pass: "" }
    end if
    if it.src <> invalid then Source_ReadCloud(it.src, f)
    return it
end function

function SSync_Url(v as dynamic) as string
    url = Str_Of(v).Trim()
    if url <> "" and Instr(1, url, "://") = 0 then url = "http://" + url
    return url
end function

' As Iptv_Server: people paste the whole address of the provider's playlist.
function SSync_ServerUrl(v as dynamic) as string
    url = CreateObject("roRegex", "/(player_api|get)\.php.*$", "i").Replace(SSync_Url(v), "")
    return CreateObject("roRegex", "/+$", "").Replace(url, "")
end function

function SSync_Server(v as dynamic) as string
    s = LCase(SSync_ServerUrl(v))
    return CreateObject("roRegex", "^(https?://[^/:]+):(80|443)$", "").Replace(s, "\1")
end function

' What a playlist is, to tell the same one apart on two devices.
function SSync_Identity(s as object) as string
    if Stalker_Is(s) then return Stalker_Identity(s)
    if Str_Of(s.type) = "xtream" then return "x|" + SSync_Server(s.server) + "|" + LCase(Str_Of(s.user).Trim())
    if Str_Of(s.type) = "addon" then return Source_AddonIdentity(s)
    return "m|" + SSync_Url(s.url)
end function

' Fingerprint of everything synced about a playlist. A hash, because it is stored
' and the registry is small. The text goes through JSON first, as saving does.
function SSync_Print(s as object) as string
    if Str_Of(s.type) = "xtream"
        parts = ["xtream", Str_Of(s.name).Trim(), SSync_Server(s.server), Str_Of(s.user).Trim(), Str_Of(s.pass)]
    else if Stalker_Is(s)
        parts = Stalker_PrintParts(s)
    else
        parts = ["m3u", Str_Of(s.name).Trim(), SSync_Url(s.url)]
    end if
    parts.Append(Source_Prints(s))
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(FormatJson(ParseJson(FormatJson(parts))))
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    return digest.Process(bytes)
end function

function SSync_Usable(s as object) as boolean
    if Stalker_Is(s) then return Stalker_Address(Str_Of(s.server)) <> "" and Stalker_Mac(Str_Of(s.mac)) <> ""
    if Str_Of(s.type) = "xtream" then return Str_Of(s.server).Trim() <> ""
    return Str_Of(s.url).Trim() <> ""
end function

' A playlist of this app in Android's shape, as raw text. On top of the saved one
' when there is one, changing only what differs. "" if it can't be written.
function SSync_ToCloud(s as object, id as string, existing = invalid as dynamic) as string
    xtream = Str_Of(s.type) = "xtream"
    name = Str_Of(s.name).Trim()
    if name = "" and xtream then name = "Xtream"
    if name = "" then name = "Playlist"
    set = [["name", name]]
    if xtream
        set.Push(["xtreamServer", SSync_ServerUrl(s.server)])
        set.Push(["xtreamUsername", Str_Of(s.user).Trim()])
        set.Push(["xtreamPassword", Str_Of(s.pass)])
    else if not Stalker_Is(s)
        set.Push(["url", SSync_Url(s.url)])
    end if
    if existing <> invalid
        f = SSync_Members(existing.raw)
        if existing.src.type <> Str_Of(s.type) then set.Push(["sourceType", Str_Of(s.type)])
    else
        kind = Str_Of(s.type)
        if kind <> "addon" then kind = "m3u"
        if xtream then kind = "xtream"
        if Stalker_Is(s) then kind = "stalker"
        q = Chr(34)
        text = "{'enabled':true,'fallbackUserAgent':'','useEmbeddedEpg':true,'linkServer':'','linkUsername':'','linkPassword':'','vodInPlaylist':false,'vodSwitchSet':false,'lastUpdatedMs':0,'lastError':'','channelCount':0,'importVod':false,'importLive':true,'streamFormat':'auto','serverTimezone':'','catchupTimezone':'','catchupNoHlsSince':0,'logoSource':'playlist','guideShiftMinutes':0,'catchupShiftMinutes':0,'id':'','name':'','sourceType':'','url':'','userAgent':'','xtreamServer':'','xtreamUsername':'','xtreamPassword':''}"
        f = SSync_Members(text.Replace("'", q))
        set.Push(["id", id])
        set.Push(["sourceType", kind])
    end if
    if f = invalid then return ""
    for each pair in set
        e = SSync_Find(f, pair[0])
        if e = invalid
            e = { k: pair[0], v: "" }
            f.Push(e)
        end if
        same = false
        if e.v <> "" then same = Str_Any(SSync_Value(e.v)) = pair[1]
        if not same
            e.v = SSync_Raw(pair[1])
            if e.v = "" then return ""
        end if
    end for
    if not Source_WriteCloud(f, s) then return ""
    if Stalker_Is(s) and not Stalker_ToCloud(f, s) then return ""
    return SSync_Object(f)
end function

' The saved copy's id for a playlist here. sid is there when it isn't our own id.
' Our id never changes: favorites and hidden channels are kept under it.
function SSync_Key(lst as object) as string
    if Str_Of(lst.sid) <> "" then return lst.sid
    return Str_Of(lst.id)
end function

function SSync_Copy(lst as object) as object
    out = {}
    out.Append(lst)
    return out
end function

' Combines a profile's playlists with the saved copy.
'  base:   [{ i: id, h: fingerprint }] agreed last time, empty before the first sync
'  all:    every playlist on this Roku; other profiles' are passed through
'  text:   the saved copy's playlist list, as text
'  gone:   saved ids of playlists someone removed in this profile
' Returns { ok, all, text, base, gone, localChanged, remoteChanged }; gone is what's left of it.
function SSync_Merge(base as object, all as object, pid as string, text as string, gone as object) as object
    res = { ok: false, all: [], text: text, base: [], gone: [], localChanged: false, remoteChanged: false }
    if Left(text.Trim(), 1) <> "[" or type(ParseJson(text)) <> "roArray" then return res
    raws = SSync_Members(text)
    if raws = invalid then return res
    items = []
    byId = SSync_Map()
    for each e in raws
        it = SSync_Item(e.v)
        items.Push(it)
        if it.id <> "" and not byId.DoesExist(it.id) then byId[it.id] = it
    end for
    prev = SSync_Map()
    for each b in base
        prev[b.i] = b.h
    end for
    removed = SSync_Map()
    for each id in gone
        removed[id] = true
    end for

    ' Same playlist, other id: added by hand on both sides, or saved again elsewhere.
    used = SSync_Map()
    ids = SSync_Map()
    joined = SSync_Map()
    shared = {}
    locals = []
    for each lst in all
        ids[Str_Of(lst.id)] = true
        owner = Str_Of(lst.owner)
        c = { lst: SSync_Copy(lst), mine: owner = "" or owner = pid, matched: false }
        locals.Push(c)
        if c.mine
            used[SSync_Key(lst)] = true
        else if Iptv_SharedWith(lst, pid)
            shared[SSync_Identity(lst)] = true
        end if
    end for
    for each c in locals
        if c.mine and SSync_Usable(c.lst) and not byId.DoesExist(SSync_Key(c.lst))
            who = SSync_Identity(c.lst)
            for each it in items
                if not c.matched and it.src <> invalid and it.id <> "" and not used.DoesExist(it.id)
                    if SSync_Identity(it.src) = who
                        c.lst.sid = it.id
                        c.matched = true
                        used[it.id] = true
                        joined[it.id] = true
                        res.localChanged = true
                    end if
                end if
            end for
        end if
    end for

    added = []
    for each c in locals
        lst = c.lst
        key = SSync_Key(lst)
        if not c.mine
            res.all.Push(lst)
        else if byId.DoesExist(key)
            it = byId[key]
            if it.src <> invalid
                saved = SSync_Print(it.src)
                if SSync_Print(lst) <> saved
                    if prev.DoesExist(key) and prev[key] = saved and SSync_Usable(lst)
                        ' Changed here only.
                        raw = SSync_ToCloud(lst, key, it)
                        if raw = "" then return res
                        it.raw = raw
                        res.remoteChanged = true
                    else
                        ' Changed there, or on both sides: the saved copy wins.
                        for each k in ["type", "name", "url", "server", "user", "pass"]
                            lst[k] = it.src[k]
                        end for
                        Source_Take(lst, it.src)
                        Stalker_TakeEdit(lst, it.src)
                        res.localChanged = true
                    end if
                end if
                if SSync_SetOff(lst, it.off, c.matched) then res.localChanged = true
            end if
            ' A kind this app can't play: both sides stay as they are.
            res.all.Push(lst)
            res.base.Push({ i: key, h: SSync_Print(lst) })
        else if prev.DoesExist(key)
            ' Removed on another device.
            res.localChanged = true
        else
            res.all.Push(lst)
            if SSync_Usable(lst)
                raw = SSync_ToCloud(lst, key)
                if raw = "" then return res
                added.Push(raw)
                res.base.Push({ i: key, h: SSync_Print(lst) })
                res.remoteChanged = true
            end if
        end if
    end for

    parts = []
    seen = SSync_Map()
    for each it in items
        keep = true
        if it.id <> "" and it.src <> invalid and not used.DoesExist(it.id) and not seen.DoesExist(it.id)
            seen[it.id] = true
            if prev.DoesExist(it.id) and removed.DoesExist(it.id)
                keep = false
                res.remoteChanged = true
            else if not it.off and not shared.DoesExist(SSync_Identity(it.src))
                lst = { id: it.id, epg: "", on: true, owner: pid, shared: false }
                lst.Append(it.src)
                if ids.DoesExist(it.id) or not CreateObject("roRegex", "^[A-Za-z0-9._-]{1,64}$", "").IsMatch(it.id)
                    lst.id = CreateObject("roDeviceInfo").GetRandomUUID()
                    lst.sid = it.id
                end if
                ids[lst.id] = true
                res.all.Push(lst)
                res.base.Push({ i: it.id, h: SSync_Print(lst) })
                res.localChanged = true
            end if
        end if
        if keep then parts.Push(it.raw)
    end for
    parts.Append(added)
    res.text = "[" + parts.Join(",") + "]"
    for each id in gone
        ' Still here: being removed right now, unless it was just added again.
        waiting = not prev.DoesExist(id)
        if used.DoesExist(id) then waiting = not joined.DoesExist(id)
        if waiting then res.gone.Push(id)
    end for
    res.ok = true
    return res
end function

' Turned off on another device: turned off here once, not removed, and back on
' when it is. Someone's own choice here is never undone. True if lst changed.
function SSync_SetOff(lst as object, off as boolean, first as boolean) as boolean
    mark = Str_Of(lst.syncoff)
    if off and mark = ""
        lst.syncoff = "noted"
        if not first and Bool_Of(lst.on, true)
            lst.syncoff = "off"
            lst.on = false
        end if
        return true
    else if not off and mark <> ""
        if mark = "off" then lst.on = true
        lst.Delete("syncoff")
        return true
    end if
    return false
end function

' ---- What this Roku remembers ----

' The account of a sign-in, or "".
function SSync_Uid(token as string) as string
    parts = token.Split(".")
    if parts.Count() <> 3 then return ""
    text = parts[1].Replace("-", "+").Replace("_", "/")
    while Len(text) mod 4 <> 0
        text = text + "="
    end while
    bytes = CreateObject("roByteArray")
    bytes.FromBase64String(text)
    claims = invalid
    if bytes.Count() > 0 then claims = ParseJson(bytes.ToAsciiString())
    if type(claims) <> "roAssociativeArray" then return ""
    uid = Str_Of(claims["sub"])
    if CreateObject("roRegex", "^[A-Za-z0-9-]{1,64}$", "").IsMatch(uid) then return uid
    return ""
end function

' Setup Sync asks the official Nuvio server whose sign-in it is.
function SSync_CanUse(integ as object, address as string, official as string) as boolean
    if address = "" or official = "" then return false
    if LCase(St_NormalizeUrl(integ.nuvioUrl)) <> LCase(St_NormalizeUrl(official)) then return false
    return SSync_Uid(Str_Of(integ.nuvioAccess)) <> ""
end function

' The app also keeps a copy of each setting in a file. The registry is the original,
' and can't be read while another thread has written half of it.
function SSync_Stored(key as string) as dynamic
    sec = St_Section()
    if not sec.Exists(key) then return invalid
    return ParseJson(sec.Read(key))
end function

function SSync_State(uid as string, pid as string) as object
    v = SSync_Stored("syncset_" + uid + "_" + pid)
    out = { on: false, base: [], playlists: true, sports: true, favorites: true, calendar: true }
    if type(v) <> "roAssociativeArray" then return out
    out.on = Bool_Of(v.on, false)
    out.playlists = Bool_Of(v.playlists, true)
    out.sports = Bool_Of(v.sports, true)
    out.favorites = Bool_Of(v.favorites, true)
    out.calendar = Bool_Of(v.calendar, true)
    if type(v.leagueBase) = "roArray" then out.leagueBase = v.leagueBase
    if type(v.base) = "roArray"
        for each b in v.base
            if type(b) = "roAssociativeArray" and Str_Of(b.i) <> "" then out.base.Push({ i: Str_Of(b.i), h: Str_Of(b.h) })
        end for
    end if
    return out
end function

sub SSync_SaveState(uid as string, pid as string, state as object)
    if FormatJson(state) = FormatJson(SSync_State(uid, pid)) then return
    St_Set("syncset_" + uid + "_" + pid, state)
end sub

function SSync_Gone(pid as string) as object
    out = []
    v = SSync_Stored("syncgone_" + pid)
    if type(v) = "roArray"
        for each id in v
            if Str_Of(id) <> "" then out.Push(id)
        end for
    end if
    return out
end function

' Someone removed this playlist. Without this, a missing one is brought back.
sub SSync_NoteRemoved(lst as object)
    if Config_SetupSyncUrl() = "" then return
    out = SSync_Gone(Iptv_Pid())
    out.Push(SSync_Key(lst))
    while out.Count() > 50
        out.Shift()
    end while
    St_Set("syncgone_" + Iptv_Pid(), out)
end sub

' Every playlist here, or invalid if what's stored can't be read.
function SSync_Local() as dynamic
    if type(St_Get("iptvLists", invalid)) = "roArray" then return Iptv_All()
    ' Something is stored but it isn't a list. Taking it for an empty one could lose
    ' the playlists of other profiles.
    if St_Section().Exists("iptvLists") then return invalid
    return []
end function
