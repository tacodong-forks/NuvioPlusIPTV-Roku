function Prof_Overview(raw as dynamic) as dynamic
    if type(raw) <> "roAssociativeArray" then return invalid
    keys = ["addons", "plugins", "library_items", "watch_progress", "watched_items"]
    ids = {}
    totals = [0, 0, 0, 0, 0]
    for i = 0 to keys.Count() - 1
        bucket = raw[keys[i]]
        if bucket = invalid then continue for
        if type(bucket) <> "roAssociativeArray" then return invalid
        for each id in bucket
            totals[i] = totals[i] + ToInt(bucket[id], 0)
            Prof_OverviewId(ids, id)
        end for
    end for
    if type(raw.profiles) = "roAssociativeArray"
        for each id in raw.profiles
            Prof_OverviewId(ids, id)
        end for
    end if
    indexes = []
    for each id in ids
        indexes.Push(ids[id])
    end for
    indexes.Sort()
    out = []
    for each index in indexes
        id = index.ToStr()
        stats = []
        for each k in keys
            n = 0
            if type(raw[k]) = "roAssociativeArray" then n = ToInt(raw[k][id], 0)
            stats.Push(n.ToStr())
        end for
        label = L("Perfil ") + id
        if type(raw.profiles) = "roAssociativeArray" and type(raw.profiles[id]) = "roAssociativeArray"
            if Str_Of(raw.profiles[id].name) <> "" then label = raw.profiles[id].name
        end if
        out.Push({ id: id, label: label, badge: stats.Join(" / ") })
    end for
    stats = []
    for each n in totals
        stats.Push(n.ToStr())
    end for
    out.Unshift({ id: "total", label: L("Total"), badge: stats.Join(" / ") })
    return out
end function

sub Prof_OverviewId(ids as object, id as string)
    n = id.ToInt()
    if n > 0 and n.ToStr() = id then ids[id] = n
end sub

' Copy only Roku-mapped fields, never credentials, provider state or unrelated keys.
function Prof_CopyFields() as object
    return {
        playback: { feature: "player_settings", keys: ["preferred_audio_language", "secondary_preferred_audio_language", "subtitle_preferred_language", "subtitle_secondary_language", "subtitle_use_forced_subtitles", "subtitle_strip_sdh", "subtitle_show_only_preferred_languages", "pause_overlay_enabled", "osd_clock_enabled", "stream_auto_play_next_episode_enabled", "stream_auto_play_prefer_bingegroup_next_episode", "stream_auto_play_reuse_binge_group", "skip_intro_enabled", "auto_skip_segment_types", "still_watching_enabled", "still_watching_episode_threshold", "post_play_recommendations_enabled"] }
        layout: { feature: "layout_settings", keys: ["use_episode_thumbnails_in_cw", "show_unaired_next_up", "next_up_from_furthest_episode", "blur_continue_watching_next_up", "continue_watching_sort_mode", "continue_watching_click_action", "continue_watching_card_style"] }
    }
end function

function Prof_SelectFeatures(source as object, target as object, groups as object) as boolean
    changed = false
    definitions = Prof_CopyFields()
    for each group in groups
        if not definitions.DoesExist(group) then continue for
        def = definitions[group]
        from = source[def.feature]
        if type(from) <> "roAssociativeArray" then continue for
        dest = target[def.feature]
        if dest = invalid
            dest = {}
        else if type(dest) <> "roAssociativeArray"
            continue for
        end if
        for each k in def.keys
            if from.DoesExist(k) and FormatJson([dest[k]]) <> FormatJson([from[k]])
                dest[k] = from[k]
                target[def.feature] = dest
                changed = true
            end if
        end for
    end for
    return changed
end function
