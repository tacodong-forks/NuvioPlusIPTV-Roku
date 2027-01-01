function Iptv_PrefDefaults() as object
    return { size: "normal", nums: true, logos: true, names: true, twoLine: false, times: true, preview: true, nowLine: true, markPlaying: true, lastGroup: true, startLast: false, reverseZap: false, barSecs: 5, reconnect: true, backup: true, epgShift: 0, listHours: 12, epgHours: 6, rememberTracks: true, tmdbArt: true, "on_demand_addon_posters": true, "updateBanners": true, "modern_flags": true, watchBar: "dark", watchCaptions: false, watchCatchHls: true, watchClock: "controls", watchClockPos: "tr", watchClockSize: "normal", watchClockOpacity: 70, watchClockBg: true, pin: "" }
end function

function Iptv_Prefs() as object
    d = Iptv_PrefDefaults()
    p = St_Get("iptvPrefs_" + Str_Of(St_ActiveProfile().id), invalid)
    if type(p) = "roAssociativeArray"
        for each k in p
            d[k] = p[k]
        end for
    end if
    return d
end function

sub Iptv_SetPref(name as string, value as dynamic)
    key = "iptvPrefs_" + Str_Of(St_ActiveProfile().id)
    p = St_Get(key, invalid)
    if type(p) <> "roAssociativeArray" then p = {}
    p[name] = value
    St_Set(key, p)
end sub

function Iptv_Store(kind as string) as object
    v = St_Get("iptv" + kind + "_" + Str_Of(St_ActiveProfile().id), invalid)
    if type(v) = "roAssociativeArray" then return v
    return {}
end function

sub Iptv_SaveStore(kind as string, v as object)
    St_Set("iptv" + kind + "_" + Str_Of(St_ActiveProfile().id), v)
end sub

function Iptv_SizeSpec(size as string) as object
    if size = "compact" then return { step: 73, h: 63, title: 22, time: 17, name: 22, num: 18, logoW: 80, logoH: 44, nameW: 220 }
    if size = "large" then return { step: 108, h: 96, title: 29, time: 22, name: 28, num: 24, logoW: 120, logoH: 74, nameW: 280 }
    return { step: 91, h: 79, title: 24, time: 18, name: 24, num: 20, logoW: 93, logoH: 62, nameW: 250 }
end function

sub Iptv_SetFont(label as object, size as integer, bold as boolean)
    if bold then label.font = "font:MediumBoldSystemFont" else label.font = "font:MediumSystemFont"
    label.font.size = size
end sub

sub Iptv_FontSizes(root as object, sizes as object)
    for each id in sizes
        n = root.findNode(id)
        if n <> invalid and n.font <> invalid then n.font.size = sizes[id]
    end for
end sub

function Iptv_Reminders() as object
    v = St_Get("iptvReminders_" + Str_Of(St_ActiveProfile().id), invalid)
    if type(v) = "roArray" then return v
    return []
end function

sub Iptv_SaveReminders(list as object)
    St_Set("iptvReminders_" + Str_Of(St_ActiveProfile().id), list)
end sub

function Iptv_ReminderMap() as object
    out = {}
    for each r in Iptv_Reminders()
        out[Str_Of(r.k) + "|" + ToInt(r.a, 0).ToStr()] = true
    end for
    return out
end function

function Iptv_LoginsLocked() as boolean
    prefs = Iptv_Prefs()
    return Str_Of(prefs.pin) <> "" and Bool_Of(prefs.lock_logins, false)
end function
