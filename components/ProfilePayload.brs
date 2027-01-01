' sync_push_profiles replaces the list. Build from the fresh server rows, never
' from Roku's projected (and potentially stale) local list.
function Prof_Payload(rows as dynamic, edits as dynamic, gone as dynamic) as dynamic
    if type(rows) <> "roArray" then return invalid
    if type(edits) <> "roAssociativeArray" then edits = {}
    if type(gone) <> "roArray" then gone = []
    removed = {}
    for each id in gone
        index = ToInt(id, 0)
        if index > 1 then removed[index.ToStr()] = true
    end for
    keys = ["name", "avatar_color_hex", "uses_primary_addons", "uses_primary_plugins", "avatar_id", "avatar_url", "profile_background_id", "profile_background_url"]
    seen = {}
    out = []
    for each row in rows
        if type(row) <> "roAssociativeArray" then return invalid
        index = ToInt(row.profile_index, 0)
        id = index.ToStr()
        if index < 1 or index > 6 or seen.DoesExist(id) then return invalid
        seen[id] = true
        if not removed.DoesExist(id)
            entry = { profile_index: index }
            for each k in keys
                if not row.DoesExist(k) then return invalid
                entry[k] = row[k]
            end for
            edit = edits[id]
            if type(edit) = "roAssociativeArray"
                ' A different device may have created the same slot meanwhile.
                if edit.create = true then return invalid
                if Str_Of(edit.name).Trim() <> "" then entry.name = edit.name
                if Str_Of(edit.avatar_color_hex).Trim() <> "" then entry.avatar_color_hex = edit.avatar_color_hex
                if Str_Of(edit.avatar_id) <> ""
                    entry.avatar_id = edit.avatar_id
                    entry.avatar_url = invalid
                end if
                if Str_Of(edit.profile_background_id) <> ""
                    entry.profile_background_id = edit.profile_background_id
                    entry.profile_background_url = invalid
                end if
            end if
            out.Push(entry)
        end if
    end for
    if rows.Count() > 0 and not seen.DoesExist("1") then return invalid
    for each id in edits
        if not seen.DoesExist(id) and not removed.DoesExist(id)
            edit = edits[id]
            index = ToInt(id, 0)
            if type(edit) <> "roAssociativeArray" or edit.create <> true or index < 1 or index > 6 or Str_Of(edit.name).Trim() = "" then return invalid
            entry = { profile_index: index, name: edit.name, avatar_color_hex: "#3185F5", uses_primary_addons: false, uses_primary_plugins: false, avatar_id: invalid, avatar_url: invalid, profile_background_id: invalid, profile_background_url: invalid }
            if Str_Of(edit.avatar_color_hex) <> "" then entry.avatar_color_hex = edit.avatar_color_hex
            if Str_Of(edit.avatar_id) <> "" then entry.avatar_id = edit.avatar_id
            if Str_Of(edit.profile_background_id) <> "" then entry.profile_background_id = edit.profile_background_id
            out.Push(entry)
            seen[id] = true
        end if
    end for
    if out.Count() = 0 or not seen.DoesExist("1") then return invalid
    return out
end function

function Prof_CopyApplied(rows as dynamic, source as integer, target as integer) as boolean
    if type(rows) <> "roArray" or rows.Count() <> 1 then return false
    r = rows[0]
    if type(r) <> "roAssociativeArray" then return false
    return ToInt(r.source_profile_id, 0) = source and ToInt(r.target_profile_id, 0) = target and (r.tv_status = "copied" or r.tv_status = "unchanged")
end function

function Prof_Pending(edits as dynamic, gone as dynamic) as object
    if type(edits) <> "roAssociativeArray" then edits = {}
    if type(gone) <> "roArray" then gone = []
    return { edits: edits, gone: gone, dirty: edits.Count() > 0 or gone.Count() > 0 }
end function

function Prof_Plan(rows as dynamic, pending as object) as object
    state = { edits: {}, gone: pending.gone, collision: false, collisionSlots: {}, out: invalid, issue: "" }
    state.edits.Append(pending.edits)
    if not pending.dirty then return state
    if type(rows) <> "roArray"
        state.issue = "retry"
        return state
    end if
    seen = {}
    for each row in rows
        if type(row) <> "roAssociativeArray"
            state.issue = "incomplete"
            return state
        end if
        index = ToInt(row.profile_index, 0)
        if index < 1 or index > 6 or seen.DoesExist(index.ToStr())
            state.issue = "incomplete"
            return state
        end if
        seen[index.ToStr()] = row
    end for
    if rows.Count() > 0 and not seen.DoesExist("1")
        state.issue = "incomplete"
        return state
    end if
    for each id in pending.edits
        edit = pending.edits[id]
        row = seen[id]
        if type(edit) = "roAssociativeArray" and edit.create = true and row <> invalid and Str_Of(row.name).Trim() <> ""
            state.edits.Delete(id)
            if Str_Of(row.name) <> Str_Of(edit.name)
                state.collision = true
                state.collisionSlots[id] = true
            end if
        end if
    end for
    gone = []
    for each index in pending.gone
        if ToInt(index, 0) > 1 and seen.DoesExist(ToInt(index, 0).ToStr()) then gone.Push(index)
    end for
    state.gone = gone
    if state.edits.Count() = 0 and gone.Count() = 0 then return state
    state.out = Prof_Payload(rows, state.edits, gone)
    if state.out = invalid then state.issue = "incomplete"
    return state
end function

function Prof_AfterPost(plan as object, code as integer) as object
    if plan.out <> invalid and code >= 200 and code < 300 then return Prof_Pending({}, [])
    return Prof_Pending(plan.edits, plan.gone)
end function

function Prof_Overlay(server as object, local as object, pending as object) as object
    out = []
    present = {}
    hidden = {}
    for each index in pending.gone
        hidden[ToInt(index, 0).ToStr()] = true
    end for
    for each row in server
        id = ToInt(row.remote, 0).ToStr()
        present[id] = true
        if not hidden.DoesExist(id)
            p = {}
            p.Append(row)
            edit = pending.edits[id]
            if type(edit) = "roAssociativeArray" and edit.create <> true
                if Str_Of(edit.name).Trim() <> "" then p.name = edit.name
                if Str_Of(edit.avatar_color_hex) <> "" then p.color = Mid(edit.avatar_color_hex, 2)
                for each q in local
                    if q.id = p.id
                        if Str_Of(edit.avatar_id) <> ""
                            p.avatar = q.avatar
                            p.avatarId = q.avatarId
                        end if
                        if Str_Of(edit.profile_background_id) <> ""
                            p.backgroundId = q.backgroundId
                            p.backgroundUrl = q.backgroundUrl
                        end if
                    end if
                end for
            end if
            out.Push(p)
        end if
    end for
    for each p in local
        id = ToInt(p.remote, 0).ToStr()
        if pending.edits.DoesExist(id) and not present.DoesExist(id) and not hidden.DoesExist(id) then out.Push(p)
    end for
    return out
end function

sub Prof_SavePending(pending as object)
    St_Set("profileEdits", pending.edits)
    St_Set("profilesGone", pending.gone)
    St_Set("profilesDirty", pending.dirty)
end sub

sub Prof_DiscardPending()
    Prof_SavePending(Prof_Pending({}, []))
end sub

' A phone edit can arrive during the pull or POST. Acknowledge only fields
' unchanged since the snapshot, and only deletions the server has accepted.
function Prof_Reconcile(before as object, after as object, latest as object) as object
    edits = {}
    for each id in latest.edits
        now = latest.edits[id]
        old = before.edits[id]
        keep = after.edits[id]
        if type(now) <> "roAssociativeArray" or type(old) <> "roAssociativeArray"
            edits[id] = now
            continue for
        end if
        diff = {}
        for each k in now
            stillPending = type(keep) = "roAssociativeArray" and keep.DoesExist(k)
            if stillPending or not old.DoesExist(k) or FormatJson([old[k]]) <> FormatJson([now[k]]) then diff[k] = now[k]
        end for
        if diff.Count() > 0 then edits[id] = diff
    end for
    cleared = {}
    retained = {}
    for each id in before.gone
        cleared[ToInt(id, 0).ToStr()] = true
    end for
    for each id in after.gone
        retained[ToInt(id, 0).ToStr()] = true
    end for
    gone = []
    for each id in latest.gone
        slot = ToInt(id, 0).ToStr()
        if not cleared.DoesExist(slot) or retained.DoesExist(slot) then gone.Push(id)
    end for
    return Prof_Pending(edits, gone)
end function
