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
        for each row in rows
            key = row.id.ToStr()
            if source = "trakt"
                response = Trakt_Get("/users/me/lists/" + key + "/items?extended=full&limit=100", integ)
                entries = invalid
                if type(response.json) = "roArray" then entries = Track_TraktItems(response.json)
            else
                response = Mdb_Read("/lists/" + key + "/items?limit=100&unified=true", integ)
                entries = Track_MdbItems(response.json)
            end if
            if entries <> invalid and response.code >= 200 and response.code < 300
                result.memberships[key] = false
                for each item in entries
                    if item.id = req.entry.id then result.memberships[key] = true
                end for
                ' A full first page cannot establish that an unseen title is absent.
                if entries.Count() >= 100 and result.memberships[key] = false then result.memberships.Delete(key)
            end if
        end for
        if req.action = "member" then result.memberships[Str_Any(req.id)] = req.add = true
    end if
    result.ok = true
    return result
end function
