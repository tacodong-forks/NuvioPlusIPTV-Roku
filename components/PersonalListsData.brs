function Personal_Parse(source as string, rows as dynamic) as dynamic
    if type(rows) = "roAssociativeArray" then rows = rows.lists
    if type(rows) <> "roArray" then return invalid
    out = []
    for each row in rows
        id = 0
        privacy = "private"
        if type(row) = "roAssociativeArray"
            if source = "trakt" and type(row.ids) = "roAssociativeArray"
                id = ToInt(row.ids.trakt, 0)
                if Str_Of(row.privacy) <> "" then privacy = row.privacy
            else if source = "mdblist" and row["type"] = "static" and row.dynamic <> true
                id = ToInt(row.id, 0)
                if row.private = false then privacy = "public"
            end if
            if id > 0 then out.Push({ id: id, name: Str_Of(row.name), description: Str_Of(row.description), privacy: privacy })
        end if
    end for
    return out
end function

function Personal_Request(source as string, req as object) as dynamic
    action = Str_Of(req.action)
    id = ToInt(req.id, 0)
    path = "/users/me/lists"
    if source = "mdblist" then path = "/lists"
    if action = "rank"
        if source <> "trakt" or type(req.rank) <> "roArray" or req.rank.Count() = 0 then return invalid
        return { method: "POST", path: path + "/reorder", body: { "rank": req.rank } }
    end if
    if action = "delete" and id > 0 then return { method: "DELETE", path: path + "/" + id.ToStr(), body: invalid }
    if action <> "save" or Str_Of(req.name).Trim() = "" then return invalid
    privacy = Str_Of(req.privacy)
    body = { "name": req.name.Trim(), "description": Str_Of(req.description), "privacy": privacy }
    if source = "mdblist"
        body = { "name": req.name.Trim(), "private": privacy <> "public" }
        if id = 0 then path = path + "/user/add"
    end if
    method = "POST"
    if id > 0
        method = "PUT"
        path = path + "/" + id.ToStr()
    end if
    return { method: method, path: path, body: body }
end function

function Personal_Run(pid as string, req as object) as object
    integ = St_Integrations()
    source = Track_LibSource(integ)
    result = { ok: false, pid: pid, source: source, rows: [], memberships: {}, saved: false }
    if pid <> req.pid or source <> req.source then return result
    if req.action <> "read"
        plan = Personal_Request(source, req)
        if req.action = "member" and ToInt(req.id, 0) > 0
            t = Track_Target(Str_Of(req.entry.id), Str_Of(req.entry.kind))
            if t.ids.Count() = 0 then return result
            body = {}
            path = "/users/me/lists/" + Str_Any(req.id) + "/items"
            body[t.bucket] = [{ "ids": t.ids }]
            if source = "mdblist"
                path = "/lists/" + Str_Any(req.id) + "/items"
                body[t.bucket] = [t.ids]
                if req.add = true then path = path + "/add"
            end if
            if req.add <> true then path = path + "/remove"
            plan = { method: "POST", path: path, body: body }
        end if
        if plan = invalid then return result
        if source = "trakt" then response = Trakt_Send(plan.method, plan.path, integ, plan.body) else response = Mdb_Send(plan.method, plan.path, integ, plan.body)
        if response.code < 200 or response.code >= 300 then return result
        if type(response.json) = "roAssociativeArray" and response.json.success = false then return result
        result.saved = true
    end if
    if source = "trakt" then response = Trakt_Get("/users/me/lists", integ) else response = Mdb_Read("/lists/user?unified=false&sort=ranked", integ)
    rows = Personal_Parse(source, response.json)
    if rows = invalid or response.code < 200 or response.code >= 300 then return result
    result.rows = rows
    if type(req.entry) = "roAssociativeArray"
        clock = CreateObject("roTimespan")
        for each row in rows
            if clock.TotalMilliseconds() >= 25000 or St_ActiveProfile().id <> pid then exit for
            key = row.id.ToStr()
            value = Personal_Membership(source, key, req.entry, integ, clock)
            if value <> invalid then result.memberships[key] = value
        end for
        if req.action = "member" then result.memberships[Str_Any(req.id)] = req.add = true
    end if
    result.ok = true
    return result
end function

function Personal_Membership(source as string, key as string, entry as object, integ as object, clock as object) as dynamic
    cursor = ""
    offset = 0
    visited = {}
    for page = 1 to 5
        if clock.TotalMilliseconds() >= 25000 then return invalid
        if source = "trakt"
            response = Trakt_Get("/users/me/lists/" + key + "/items?extended=full&limit=100&page=" + page.ToStr(), integ)
            raw = response.json
            if type(raw) <> "roArray" then return invalid
            rows = Track_TraktItems(raw)
        else
            response = Mdb_Read("/lists/" + key + "/items?limit=100&unified=true" + Personal_MdbQuery(cursor, offset), integ)
            raw = response.json
            rows = Track_MdbItems(raw)
        end if
        if rows = invalid or response.code < 200 or response.code >= 300 then return invalid
        for each item in rows
            if item.id = entry.id and item.kind = entry.kind then return true
        end for
        if source = "trakt"
            total = -1
            header = Personal_Header(response, "X-Pagination-Page-Count")
            if header <> "" then total = header.ToInt()
            if total >= 0 and page >= total then return false
            if total < 0 and raw.Count() < 100 then return false
        else
            cursor = Personal_Header(response, "X-Next-Cursor")
            offset = 0
            if type(raw) = "roAssociativeArray"
                if cursor = "" then cursor = Str_Of(raw.next_cursor)
                offset = ToInt(raw.next_offset, 0)
            end if
            q = Personal_MdbQuery(cursor, offset)
            if q = ""
                if LCase(Personal_Header(response, "X-Has-More")) = "true" or rows.Count() >= 100 then return invalid
                return false
            end if
            if visited.DoesExist(q) then return invalid
            visited[q] = true
        end if
    end for
    return invalid
end function

function Personal_Header(response as object, name as string) as string
    if type(response.headers) <> "roAssociativeArray" then return ""
    for each k in response.headers
        if LCase(k) = LCase(name) then return Str_Of(response.headers[k])
    end for
    return ""
end function

function Personal_MdbQuery(cursor as string, offset as integer) as string
    if cursor <> "" then return "&cursor=" + cursor.EncodeUriComponent()
    if offset > 0 then return "&offset=" + offset.ToStr()
    return ""
end function
