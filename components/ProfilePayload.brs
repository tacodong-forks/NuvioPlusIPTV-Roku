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
            index = Val(id)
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
