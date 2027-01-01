' Channel lists of installed addons (catalogs of type "tv") as playlists, in a Task.
' As AddonChannels.kt: an addon gives a channel's link only when asked, so the
' saved channel holds what to ask for ("addon-ref:" + address) and the link is
' fetched each time it's tuned.
' Fields of such a playlist: type "addon", url (the addon), addontype, addoncat.

' The lists an addon offers that need nothing filled in, or only a group.
function Source_AddonLists(manifest as dynamic) as object
    out = []
    if type(manifest) <> "roAssociativeArray" or type(manifest.catalogs) <> "roArray" then return out
    for each cat in manifest.catalogs
        if type(cat) = "roAssociativeArray" and Str_Of(cat.id) <> ""
            kind = LCase(Str_Of(cat["type"]))
            ok = kind = "tv" or kind = "channel" or kind = "channels" or kind = "live"
            if type(cat.extra) = "roArray"
                for each e in cat.extra
                    if type(e) = "roAssociativeArray" and Bool_Of(e.isRequired, false)
                        if LCase(Str_Of(e.name)) <> "genre" and LCase(Str_Of(e.name)) <> "skip" then ok = false
                    end if
                end for
            end if
            if type(cat.extraRequired) = "roArray"
                for each e in cat.extraRequired
                    if LCase(Str_Of(e)) <> "genre" and LCase(Str_Of(e)) <> "skip" then ok = false
                end for
            end if
            text = LCase(cat.id + " " + Str_Of(cat.name))
            ' Those are videos, not channels.
            for each w in ["highlight", "replay", "recap", "catchup", "catch-up", "vod", "movie", "series"]
                if Instr(1, text, w) > 0 then ok = false
            end for
            if ok
                name = CreateObject("roRegex", "\s*\((tv|channel|channels|live)\)\s*$", "i").Replace(Str_Of(cat.name), "").Trim()
                if name = "" then name = cat.id
                out.Push({ name: name, kind: Str_Of(cat["type"]), id: cat.id, cat: cat })
            end if
        end if
    end for
    return out
end function

function Source_AddonExtra(cat as object, name as string) as boolean
    if type(cat.extra) = "roArray"
        for each e in cat.extra
            if type(e) = "roAssociativeArray" and LCase(Str_Of(e.name)) = name then return true
        end for
    end if
    if type(cat.extraSupported) = "roArray"
        for each e in cat.extraSupported
            if LCase(Str_Of(e)) = name then return true
        end for
    end if
    return false
end function

' The groups to ask for one by one, or none.
function Source_AddonGroups(cat as object) as object
    list = invalid
    if type(cat.extra) = "roArray"
        for each e in cat.extra
            if type(e) = "roAssociativeArray" and LCase(Str_Of(e.name)) = "genre" then list = e.options
        end for
    end if
    if type(list) <> "roArray" and Source_AddonExtra(cat, "genre") then list = cat.genres
    out = []
    seen = {}
    if type(list) = "roArray"
        for each g in list
            name = Str_Of(g).Trim()
            if name <> "" and not seen.DoesExist(name)
                seen[name] = true
                out.Push(name)
            end if
        end for
    end if
    return out
end function

function Source_AddonRef(base as string, kind as string, id as string) as string
    return "addon-ref:" + Addon_ResourceUrl(base, "stream", kind, id)
end function

' Adds one page of channels. Returns how many were new.
function Source_AddonPage(metas as object, lst as object, group as string, seen as object, out as object) as integer
    added = 0
    n = 0
    for each c in metas
        n = n + 1
        Task_Yield(n, 200)
        if type(c) = "roAssociativeArray"
            id = Str_Of(c.id).Trim()
            name = Str_Of(c.name).Trim()
            if id <> "" and name <> "" and not seen.DoesExist(id) and seen.Count() < Iptv_MaxChannels()
                seen[id] = true
                added = added + 1
                logo = Str_Of(c.logo)
                if logo = "" then logo = Str_Of(c.poster)
                if LCase(Left(logo, 4)) <> "http" then logo = ""
                g = group
                if g = "" and type(c.genres) = "roArray" and c.genres.Count() > 0 then g = Str_Of(c.genres[0]).Trim()
                if g = "" then g = Str_Of(lst.name)
                kind = Str_Of(c["type"])
                if kind = "" then kind = Str_Of(lst.addontype)
                ' No guide id: programs are matched by the channel's name.
                eid = ""
                if lst.guideMatch = false then eid = "addon-unmatched:" + Str_Of(lst.id) + ":" + id
                out.Push({ k: Str_Of(lst.id) + ":" + id, n: name, l: logo, g: g, e: eid, t: "", s: Str_Of(lst.id), u: Source_AddonRef(Str_Of(lst.url), kind, id) })
            end if
        end if
    end for
    return added
end function

function Source_Addon(lst as object, out as object) as integer
    base = Str_Of(lst.url)
    into = Source_Into(lst, out)
    found = invalid
    for each one in Source_AddonLists(ParseJson(Iptv_Fetch(Addon_Url(base, "/manifest.json"), 20000).body))
        if one.id = Str_Of(lst.addoncat) and LCase(one.kind) = LCase(Str_Of(lst.addontype)) then found = one
    end for
    if found = invalid then return -1
    groups = Source_AddonGroups(found.cat)
    if groups.Count() = 0 then groups = [""]
    limit = 0
    if Source_AddonExtra(found.cat, "limit") then limit = 1000
    paged = limit > 0 or Source_AddonExtra(found.cat, "skip")
    seen = {}
    failed = 0
    waited = 0
    for each group in groups
        skip = 0
        for page = 0 to 149
            if Iptv_Stale() or seen.Count() >= Iptv_MaxChannels() then exit for
            extra = []
            if group <> "" then extra.Push("genre=" + group.EncodeUriComponent())
            if skip > 0 or limit > 0 then extra.Push("skip=" + skip.ToStr())
            if limit > 0 then extra.Push("limit=" + limit.ToStr())
            url = Addon_ExtraUrl(base, "catalog", found.kind, found.id, extra.Join("&"))
            r = Iptv_Fetch(url, 45000)
            ' Addons on the internet limit how often they're asked.
            while r.code = 429 and waited < 90
                sleep(10000)
                waited = waited + 10
                r = Iptv_Fetch(url, 45000)
            end while
            j = ParseJson(r.body)
            r = invalid
            if type(j) <> "roAssociativeArray" or type(j.metas) <> "roArray"
                if page = 0 then failed = failed + 1
                exit for
            end if
            skip = skip + j.metas.Count()
            added = Source_AddonPage(j.metas, lst, group, seen, into)
            j = invalid
            sleep(15)
            if added = 0 or not paged then exit for
        end for
    end for
    if seen.Count() = 0 and failed > 0 then return -1
    return seen.Count()
end function

' The links of a channel, best first: [{ url, headers }].
function Source_AddonLinks(reply as dynamic) as object
    out = []
    if type(reply) <> "roAssociativeArray" or type(reply.streams) <> "roArray" then return out
    ads = CreateObject("roRegex", "support us|donat|buy me a coffee|patreon|ko-fi", "i")
    seen = {}
    for each s in reply.streams
        if type(s) = "roAssociativeArray"
            url = Str_Of(s.url).Trim()
            if CreateObject("roRegex", "^https?://", "i").IsMatch(url) and not seen.DoesExist(url) and not ads.IsMatch(Str_Of(s.name) + " " + Str_Of(s.title) + " " + Str_Of(s.description))
                seen[url] = true
                headers = []
                hints = s.behaviorHints
                if type(hints) = "roAssociativeArray" and type(hints.proxyHeaders) = "roAssociativeArray" and type(hints.proxyHeaders.request) = "roAssociativeArray"
                    for each k in hints.proxyHeaders.request
                        v = Str_Any(hints.proxyHeaders.request[k])
                        if v <> "" then headers.Push(k + ": " + v)
                    end for
                end if
                out.Push({ url: url, headers: headers })
            end if
        end if
    end for
    return out
end function

function Source_AddonTune(ref as string) as object
    return Source_AddonLinks(ParseJson(Iptv_Fetch(Mid(ref, 11), 20000).body))
end function

' Every channel list the installed addons offer, to pick from.
function Source_AddonChoices() as object
    out = []
    bases = St_Addons(true)
    urls = []
    for each base in bases
        urls.Push(Addon_Url(base, "/manifest.json"))
    end for
    if urls.Count() = 0 then return out
    replies = Http_FetchJsonAll(urls, 15000)
    for i = 0 to bases.Count() - 1
        if type(replies[i]) = "roAssociativeArray"
            for each one in Source_AddonLists(replies[i])
                out.Push({ url: bases[i], name: one.name, addon: Addon_Name(replies[i], bases[i]), kind: one.kind, cat: one.id })
            end for
        end if
    end for
    return out
end function
