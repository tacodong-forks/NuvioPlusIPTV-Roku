' Reads the saved setup, combines this profile's playlists with it and saves it if
' that changed anything. It never writes playlists here: SetupSyncUi does, after
' combining again with what's here by then.
sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    p = m.top.params
    if p.operation = "project"
        m.top.result = SSync_ProjectFavorites(p, p.cloud)
        return
    end if
    if p.operation = "delete"
        r = SSync_Call("DELETE", p, "")
        m.top.result = { ok: r.code = 200 and r.why = "", code: r.code }
        return
    end if
    result = { ok: false, code: 0, why: "" }
    for attempt = 1 to 2
        result = SSync_Once(p)
        if result.why <> "again" then exit for
    end for
    m.top.result = result
end sub

function SSync_Once(p as object, request = invalid as dynamic) as object
    if request = invalid then request = SSync_Call
    r = request("GET", p, "")
    if r.why <> "" then return r
    base = p.base
    revision = "0"
    data = "{}"
    guides = { list: [] }
    follows = invalid
    list = { found: false, text: "[]" }
    if r.code = 200
        reply = SSync_ReadReply(r.body)
        r.body = ""
        r.json = invalid
        if not reply.ok then return { ok: false, code: 200, why: "unreadable" }
        list = SSync_ReadPlaylists(reply.data)
        if not list.ok and Bool_Of(p.playlists, true) then return { ok: false, code: 200, why: "unreadable" }
        revision = reply.revision
        data = reply.data
        guides = SSync_ReadGuides(data)
        if Bool_Of(p.sports, true) then follows = SSync_ReadFollows(data, Str_Of(p.pid))
        WriteAsciiFile("cachefs:/iptv_picks_" + Str_Of(p.pid) + ".json", FormatJson(guides.picks))
        Dbg_Log("setup sync guides=" + guides.list.Count().ToStr() + " picked by hand=" + guides.picks.Count().ToStr())
    else if r.code <> 404
        return { ok: false, code: r.code, why: "http" }
    end if
    ' No saved playlist list (never saved, or deleted): start over, remove nothing here.
    if not list.found then base = []
    merged = { text: invalid, remoteChanged: false }
    if Bool_Of(p.playlists, true)
        merged = SSync_Merge(base, p.all, p.pid, list.text, p.gone)
        if not merged.ok then return { ok: false, code: 200, why: "unreadable" }
    end if
    updated = data
    if merged.remoteChanged
        updated = SSync_WithPlaylists(data, merged.text)
        if updated = invalid then return { ok: false, code: 200, why: "unreadable" }
    end if
    leagues = invalid
    if Bool_Of(p.sports, true) and SSL_Primary(Str_Of(p.pid))
        region = Sp_Region()
        prefs = SSL_Merge(updated, p.leagues, p.leagueBase, Sp_Data().leagues, region)
        updated = prefs.data
        leagues = prefs.leagues
    end if
    if updated <> data
        r = request("PUT", p, SSync_Body(revision, "Nuvio + IPTV Roku", St_ClientId(), updated))
        if r.why <> "" then return r
        if r.code = 409 then return { ok: false, code: 409, why: "again" }
        if r.code <> 200 then return { ok: false, code: r.code, why: "http" }
    end if
    sections = invalid
    if p.receiveFavorites = true or p.receiveCalendar = true then sections = SSync_Members(data)
    calendar = invalid
    if p.receiveCalendar = true then calendar = SSC_Calendar(sections, Str_Of(p.pid))
    return { ok: true, code: 200, why: "", text: merged.text, base: base, guides: guides.list, follows: follows, leagues: leagues, sentLeagues: p.leagues, receive: SSync_ProjectReceived(p, sections), calendar: calendar }
end function

' One request, and once more with a fresh sign-in if it was refused.
function SSync_Call(method as string, p as object, body as string) as object
    if not Nuvio_Ensure() then return { ok: false, code: 0, why: "http" }
    integ = St_Integrations()
    if not SSync_Same(integ, p) then return { ok: false, code: 0, why: "account" }
    r = SSync_Send(method, p.address, integ, body)
    if r.code = 401
        ' Another task may have renewed the sign-in already: a second renewal
        ' with the same refresh token could sign this Roku out.
        used = integ.nuvioAccess
        sleep(1600)
        integ = St_Integrations()
        fresh = integ.nuvioAccess <> used
        if not fresh then fresh = SSync_Same(integ, p) and Nuvio_Refresh()
        if fresh
            integ = St_Integrations()
            if not SSync_Same(integ, p) then return { ok: false, code: 0, why: "account" }
            r = SSync_Send(method, p.address, integ, body)
        end if
    end if
    r.why = ""
    return r
end function

function SSync_Same(integ as object, p as object) as boolean
    return SSync_CanUse(integ, p.address, Config_NuvioServer()) and SSync_Uid(integ.nuvioAccess) = p.uid
end function

function SSync_Send(method as string, address as string, integ as object, body as string) as object
    payload = invalid
    if body <> "" then payload = body
    return Http_Request(method, address + "/v1/setup", Nuvio_Headers(integ, true), payload, 20000)
end function

' Runs after the old upload decision, always against the original GET data.
function SSync_ProjectReceived(p as object, sections as dynamic) as dynamic
    if p.receiveFavorites <> true then return invalid
    cloud = SSC_Favorites(sections, Str_Of(p.pid))
    if cloud.favs = invalid and cloud.groups = invalid then return invalid
    out = SSync_ProjectFavorites(p, cloud)
    out.cloud = cloud
    return out
end function

function SSync_ProjectFavorites(p as object, cloud as object) as object
    name = "iptv_rows_" + p.pid + ".txt"
    rows = ReadAsciiFile("tmp:/" + name)
    if rows = "" then rows = ReadAsciiFile("cachefs:/" + name)
    return SCF_Project(rows.Split(Chr(10)), cloud, p.receiveAliases)
end function
