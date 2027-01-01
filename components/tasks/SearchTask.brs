sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    began = CreateObject("roTimespan")
    query = m.top.query.Trim()
    jobs = Search_Jobs(m.top.manifests, query)
    limit = m.top.limit
    if limit <= 0 then limit = 40
    m.pattern = Poster_Pattern("search")
    m.total = 0
    m.ready = {}
    m.nextRow = 0
    successful = 0
    slowest = 0

    port = CreateObject("roMessagePort")
    active = {}
    nextIndex = Search_Fill(jobs, active, 0, port, began)
    ' The add-ons answer while the playlists' movies are looked up.
    vodRows = Vod_Search(query, limit)
    vodTime = began.TotalMilliseconds()
    m.top.searchable = jobs.Count() + vodRows.Count()
    for each vr in vodRows
        row = Search_Row({ metas: vr.metas }, { kind: vr.kind, addon: "IPTV" })
        if row <> invalid then Search_Show(row)
    end for

    while true
        nextIndex = Search_Fill(jobs, active, nextIndex, port, began)
        if active.Count() = 0 then exit while
        msg = wait(250, port)
        if type(msg) = "roUrlEvent" and msg.GetInt() = 1
            key = msg.GetSourceIdentity().ToStr()
            job = active[key]
            if job <> invalid
                active.Delete(key)
                spent = began.TotalMilliseconds() - job.started
                if spent > slowest then slowest = spent
                row = invalid
                if msg.GetResponseCode() = 200
                    parsed = ParseJson(msg.GetString())
                    if type(parsed) = "roAssociativeArray" and type(parsed.metas) = "roArray"
                        successful = successful + 1
                        parsed = Http_TrimMetas(parsed, limit)
                        row = Search_Row(parsed, jobs[job.index])
                    end if
                end if
                m.ready[job.index.ToStr()] = { row: row }
            end if
        end if
        now = began.TotalMilliseconds()
        for each key in active.Keys()
            if now - active[key].started > 60000
                active[key].transfer.AsyncCancel()
                m.ready[active[key].index.ToStr()] = { row: invalid }
                active.Delete(key)
            end if
        end for
        Search_Flush(jobs.Count(), now > 3000)
    end while
    Search_Flush(jobs.Count(), true)
    Dbg_Log("search catalogs=" + jobs.Count().ToStr() + " answered=" + successful.ToStr() + " playlists " + vodTime.ToStr() + "ms slowest " + slowest.ToStr() + "ms all " + began.TotalMilliseconds().ToStr() + "ms")
    m.top.failed = jobs.Count() - successful
    m.top.total = m.total
    m.top.done = true
end sub

' Movies and series first. An add-on can have dozens of channel catalogs, and those
' would keep the others waiting.
function Search_Jobs(manifests as object, query as string) as object
    ranks = [[], [], [], []]
    for each entry in manifests
        if type(entry.search) = "roArray"
            for each c in entry.search
                url = Addon_Url(entry.base, "/catalog/" + c.kind.EncodeUriComponent() + "/" + c.id.EncodeUriComponent() + "/search=" + query.EncodeUriComponent() + ".json")
                ranks[Search_Rank(c.kind)].Push({ kind: c.kind, addon: entry.name, url: url })
            end for
        end if
    end for
    jobs = []
    for each list in ranks
        jobs.Append(list)
    end for
    return jobs
end function

function Search_Rank(kind as string) as integer
    k = LCase(kind)
    if k = "movie" then return 0
    if k = "series" then return 1
    if k = "tv" or k = "channel" or k = "events" then return 3
    return 2
end function

function Search_Fill(jobs as object, active as object, nextIndex as integer, port as object, clock as object) as integer
    while active.Count() < 8 and nextIndex < jobs.Count()
        t = Http_Transfer(jobs[nextIndex].url, port)
        if t.AsyncGetToString()
            active[t.GetIdentity().ToStr()] = { transfer: t, index: nextIndex, started: clock.TotalMilliseconds() }
        else
            m.ready[nextIndex.ToStr()] = { row: invalid }
        end if
        nextIndex = nextIndex + 1
    end while
    return nextIndex
end function

' Show the rows in order. After a few seconds, don't wait for the slow ones.
sub Search_Flush(count as integer, all as boolean)
    for i = m.nextRow to count - 1
        key = i.ToStr()
        found = m.ready[key]
        if found <> invalid
            if found.row <> invalid
                Search_Show(found.row)
                found.row = invalid
            end if
            if i = m.nextRow then m.nextRow = i + 1
        else if not all
            return
        end if
    end for
end sub

sub Search_Show(row as object)
    m.total = m.total + row.items.Count()
    m.top.row = row
end sub

function Search_Row(parsed as object, job as object) as dynamic
    if type(parsed.metas) <> "roArray" or parsed.metas.Count() = 0 then return invalid
    items = []
    for each meta in parsed.metas
        if type(meta) = "roAssociativeArray" and IsStr(meta.id)
            items.Push(Catalog_ItemData(meta, job.kind, m.pattern))
        end if
    end for
    if items.Count() = 0 then return invalid
    return { title: job.addon + "  ·  " + TypePlural(job.kind), items: items }
end function
