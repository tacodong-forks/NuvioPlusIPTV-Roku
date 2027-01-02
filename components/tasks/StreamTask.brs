sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    kind = m.top.kind
    ids = m.top.videoIds
    if type(ids) <> "roArray" then ids = []
    if m.top.providerOnly
        m.vodDirect = true
        streams = []
        for each x in Vod_Streams("", kind, ids)
            streams.Push(Stream_Build({ name: x.name, title: x.desc }, Source_Url(x.url), { name: "IPTV", logo: "", order: -1 }, [], false))
        end for
        m.top.streams = streams
        return
    end if
    targets = []
    jobs = []
    order = 0
    for each entry in m.top.manifests
        urls = Stream_Urls(entry, kind, ids)
        if urls.Count() > 0
            logo = ""
            if type(entry.manifest) = "roAssociativeArray" then logo = Str_Of(entry.manifest.logo)
            jobs.Push({ index: targets.Count(), urls: urls, turn: 0 })
            targets.Push({ name: entry.name, logo: logo, order: order, sourceType: "addon" })
        end if
        order = order + 1
    end for
    Streams_Waiting(targets)

    deb = Deb_Active(St_Integrations())
    season = -1
    episode = -1
    for each vid in ids
        parts = Str_Of(vid).Split(":")
        if parts.Count() >= 3 and season < 0
            season = parts[parts.Count() - 2].ToInt()
            episode = parts[parts.Count() - 1].ToInt()
        end if
    end for
    torrents = []
    rules = []
    if Bool_Of(St_Pref("fusionBadges"), true) then rules = Badge_Compile(St_Badges(St_ActiveProfile().id))
    Dbg_Log("sources badge rules usable " + rules.Count().ToStr())
    sizeBadges = Bool_Of(St_Pref("sizeBadges"), true)

    buckets = []
    for i = 0 to targets.Count() - 1
        buckets.Push([])
    end for
    seen = {}
    skipped = 0
    port = CreateObject("roMessagePort")
    active = {}
    nextIndex = 0
    clock = CreateObject("roTimespan")
    while true
        while active.Count() < 6 and nextIndex < jobs.Count()
            job = jobs[nextIndex]
            t = Http_Transfer(job.urls[job.turn], port)
            if t.AsyncGetToString() then active[t.GetIdentity().ToStr()] = { transfer: t, index: job.index, urls: job.urls, turn: job.turn, started: clock.TotalMilliseconds() }
            nextIndex = nextIndex + 1
        end while
        if active.Count() = 0 then exit while
        msg = wait(400, port)
        if type(msg) = "roUrlEvent" and msg.GetInt() = 1
            key = msg.GetSourceIdentity().ToStr()
            job = active[key]
            if job <> invalid
                active.Delete(key)
                data = invalid
                if msg.GetResponseCode() = 200 and msg.GetString() <> "" then data = ParseJson(msg.GetString())
                added = []
                before = torrents.Count()
                if type(data) = "roAssociativeArray" and type(data.streams) = "roArray"
                    target = targets[job.index]
                    for each s in data.streams
                        if type(s) = "roAssociativeArray"
                            url = Str_Of(s.url)
                            if LCase(Left(url, 4)) = "http"
                                if not seen.DoesExist(url)
                                    seen[url] = true
                                    added.Push(Stream_Build(s, url, target, rules, sizeBadges))
                                end if
                            else if deb <> invalid and Str_Of(s.infoHash) <> ""
                                torrents.Push({ s: s, index: job.index })
                            else
                                skipped = skipped + 1
                            end if
                        end if
                    end for
                end if
                found = added.Count() + torrents.Count() - before
                Dbg_Log("sources " + targets[job.index].name + " id " + (job.turn + 1).ToStr() + "/" + job.urls.Count().ToStr() + " code=" + msg.GetResponseCode().ToStr() + " found=" + found.ToStr() + " " + (clock.TotalMilliseconds() - job.started).ToStr() + "ms")
                if found = 0 and job.turn + 1 < job.urls.Count()
                    jobs.Push({ index: job.index, urls: job.urls, turn: job.turn + 1 })
                else
                    buckets[job.index] = added
                    targets[job.index].done = true
                    Streams_Waiting(targets)
                    m.top.batch = { addon: job.index, count: added.Count(), streams: added, pending: active.Count() + jobs.Count() - nextIndex }
                end if
            end if
        end if
        now = clock.TotalMilliseconds()
        for each key in active.Keys()
            if now - active[key].started > 25000
                active[key].transfer.AsyncCancel()
                targets[active[key].index].done = true
                Streams_Waiting(targets)
                active.Delete(key)
            end if
        end for
    end while
    servers = Srv_Streams(Str_Of(m.top.title), kind, ids)
    if servers.Count() > 0
        added = []
        for each x in servers
            st = Stream_Build({ name: x.name, title: x.desc, subtitles: x.subtitles, subSourceType: "server", behaviorHints: { filename: x.filename } }, x.url, { name: x.name, logo: "", order: -1 }, rules, sizeBadges)
            added.Push(st)
        end for
        buckets.Unshift(added)
        m.top.batch = { addon: -1, count: added.Count(), streams: added, pending: 0 }
    end if
    vod = Vod_Streams(Str_Of(m.top.title), kind, ids)
    if vod.Count() > 0
        added = []
        for each x in vod
            if not seen.DoesExist(x.url)
                seen[x.url] = true
                added.Push(Stream_Build({ name: x.name, title: x.desc, behaviorHints: { filename: x.filename } }, Source_Url(x.url), { name: "IPTV", logo: "", order: -1 }, rules, sizeBadges))
            end if
        end for
        if added.Count() > 0
            buckets.Unshift(added)
            m.top.batch = { addon: -1, count: added.Count(), streams: added, pending: 0 }
        end if
    end if
    if torrents.Count() > 0
        hashes = []
        for each t in torrents
            hashes.Push(t.s.infoHash)
        end for
        cached = Deb_CheckCached(deb, hashes)
        if cached = invalid then cached = {}
        added = []
        for each t in torrents
            h = LCase(Str_Of(t.s.infoHash))
            if cached.DoesExist(h)
                file = ""
                if type(t.s.behaviorHints) = "roAssociativeArray" then file = Str_Of(t.s.behaviorHints.filename)
                if file = "" then file = Str_Of(cached[h].name)
                url = "debrid:" + deb.id + ":" + h + ":" + ToInt(t.s.fileIdx, -1).ToStr()
                if not seen.DoesExist(url)
                    seen[url] = true
                    st = Stream_Build(t.s, url, targets[t.index], rules, sizeBadges)
                    chips = [deb.short]
                    chips.Append(st.chips)
                    st.chips = chips
                    st.debrid = { provider: deb.id, hash: h, idx: ToInt(t.s.fileIdx, -1), file: file, sources: t.s.sources, s: season, e: episode }
                    buckets[t.index].Push(st)
                    added.Push(st)
                end if
            else
                skipped = skipped + 1
            end if
        end for
        if added.Count() > 0 then m.top.batch = { addon: -1, count: added.Count(), streams: added, pending: 0 }
    end if
    out = []
    for each b in buckets
        for each s in b
            out.Push(s)
        end for
    end for
    m.top.skipped = skipped
    m.top.streams = out
end sub

' One address for each of the title's ids the add-on takes. Some add-ons only
' know a title by its TMDB id and others only by its IMDb id, so the next one
' is asked when the first finds nothing.
function Stream_Urls(entry as object, kind as string, ids as object) as object
    urls = []
    for each vid in ids
        if not Vod_IsRef(Str_Of(vid)) and Addon_Supports(entry.manifest, "stream", kind, vid) then urls.Push(Addon_ResourceUrl(entry.base, "stream", kind, vid))
    end for
    return urls
end function

' The add-ons that haven't answered yet, for the list's filters.
sub Streams_Waiting(targets as object)
    names = []
    for each t in targets
        if t.done <> true then names.Push(t.name)
    end for
    m.top.waiting = names
end sub
