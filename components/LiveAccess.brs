' Provider labels, with the same common non-adult exceptions as Android TV.
function LiveAccess_Adult(name as string) as boolean
    if m.liveAdultRegex = invalid
        m.liveAdultRegex = CreateObject("roRegex", "\bxxx\b|\badults?\b|\bporn|\b18\s*\+|\+\s*18\b|\berotic|\bplayboy\b|\bhustler\b|\bbrazzers\b|\bredlight\b|\bsexy?\b|\bnsfw\b", "i")
        m.liveNotAdultRegex = CreateObject("roRegex", "\b(adults?\s*[-:|/]?\s*(animations?|animated|anime|cartoons?|toons?|swim|comed(y|ies)|dramas?|education|contemporary|fiction)|(animations?|animated|anime|cartoons?|toons?)\s*[-:|/(\[]*\s*(for\s+)?adults?|(young|new)\s+adults?)\b", "i")
    end if
    return m.liveAdultRegex.IsMatch(m.liveNotAdultRegex.ReplaceAll(name, " "))
end function

function LiveAccess_Key(src as string, name as string) as string
    return "@" + Len(src).ToStr() + ":" + src + name
end function

' A pre-upgrade group preference applied to all matching names. Leave it intact
' until that particular playlist/group is edited, at which point its override wins.
function LiveAccess_GroupFlag(flags as object, src as string, name as string) as boolean
    key = LiveAccess_Key(src, name)
    if flags.DoesExist(key) then return flags[key] = true
    return flags.DoesExist(name)
end function

function LiveAccess_Move(list as object, key as string, direction as string) as dynamic
    at = -1
    for i = 0 to list.Count() - 1
        if list[i] = key then at = i
    end for
    if at < 0 then return invalid
    dest = at
    if direction = "up" then dest = at - 1
    if direction = "down" then dest = at + 1
    if direction = "top" then dest = 0
    if direction = "bottom" then dest = list.Count() - 1
    if dest < 0 or dest >= list.Count() or dest = at then return invalid
    list.Delete(at)
    before = ""
    after = ""
    if dest > 0 then before = list[dest - 1]
    if dest < list.Count() then after = list[dest]
    return { before: before, next: after }
end function

function LiveAccess_HiddenCount(channels as object, groups as object) as integer
    count = channels.Count()
    for each key in groups
        if groups[key] = true then count = count + 1
    end for
    return count
end function

function LiveAccess_HiddenItem(key as string) as object
    if Left(key, 1) = "@"
        cut = Instr(2, key, ":")
        if cut > 2
            size = Mid(key, 2, cut - 2).ToInt()
            if size >= 0 and cut + size < Len(key) then return { src: Mid(key, cut + 1, size), group: Mid(key, cut + size + 1) }
        end if
    end if
    return { src: "", group: key }
end function

sub LiveAccess_Restore(channels as object, groups as object, kind as string, key as string)
    if kind = "channel"
        channels.Delete(key)
    else if kind = "group"
        groups.Delete(key)
    else if kind = "all"
        channels.Clear()
        groups.Clear()
    end if
end sub

function LiveAccess_SortedPos(list as object, value as integer) as integer
    lo = 0
    hi = list.Count() - 1
    while lo <= hi
        mid = Int((lo + hi) / 2)
        if list[mid] = value then return mid
        if list[mid] < value then lo = mid + 1 else hi = mid - 1
    end while
    return -1
end function

function LiveAccess_GroupAllowed(cache as object, src as string, label as string, hidden as object, locks as object, unlocked as object, auto as boolean, hasPin as boolean) as boolean
    if label = "" then return true
    groups = cache[src]
    if groups = invalid
        groups = {}
        cache[src] = groups
    end if
    if not groups.DoesExist(label)
        locked = hasPin and (LiveAccess_GroupFlag(locks, src, label) or (auto and LiveAccess_Adult(label)))
        groups[label] = not LiveAccess_GroupFlag(hidden, src, label) and (not locked or unlocked.DoesExist(LiveAccess_Key(src, label)))
    end if
    return groups[label]
end function
