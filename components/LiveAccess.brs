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
