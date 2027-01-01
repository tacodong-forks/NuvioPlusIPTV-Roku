' A rebuild does not hold up a remote key or video callback. Use a short time
' budget and retain only the integer positions, as the former eager view did.
sub LiveView_Stop()
    if m.viewTimer <> invalid then m.viewTimer.control = "stop"
    m.viewBuild = invalid
end sub

sub LiveView_Start(first as integer, last as integer, plain as boolean)
    if m.viewTimer = invalid
        m.viewTimer = m.top.createChild("Timer")
        m.viewTimer.duration = 0.01
        m.viewTimer.repeat = true
        m.viewTimer.observeField("fire", "onLiveViewSlice")
    end if
    m.previewTimer.control = "stop"
    m.viewBuild = { at: first, last: last, plain: plain, parts: Plist_Parts(), part: 0 }
    m.viewTimer.control = "start"
end sub

sub onLiveViewSlice()
    scan = m.viewBuild
    if scan = invalid then return
    clock = CreateObject("roTimespan")
    at = scan.at
    for n = 0 to 511
        if at > scan.last then exit for
        if scan.plain
            m.view.Push(at)
        else if not m.hidden.DoesExist(m.allKeys[at])
            part = scan.parts[scan.part]
            while part <> invalid and at > part.to
                scan.part = scan.part + 1
                part = scan.parts[scan.part]
            end while
            if part = invalid or Groups_GroupAllowed(Str_Of(part.id), m.allGroups[at]) then m.view.Push(at)
        end if
        at = at + 1
        if n mod 16 = 15 and clock.TotalMilliseconds() >= 5 then exit for
    end for
    scan.at = at
    if at <= scan.last then return
    LiveView_Stop()
    LiveView_Render()
    if m.mode = "watch" and m.overlay.visible then Overlay_Show()
    request = m.liveViewRequest
    m.liveViewRequest = invalid
    if request <> invalid
        if request.kind = "find" then LiveSearch_Find(request.key, request.at)
        if request.kind = "play" then Live_PlayKey(request.key)
        if request.kind = "previous" then Watch_Previous()
    end if
end sub

function LiveView_Pos(idx as integer) as integer
    grp = m.groups[m.groupIdx]
    if grp <> invalid and grp.id = "all"
        return LiveAccess_SortedPos(m.view, idx)
    end if
    for i = 0 to m.view.Count() - 1
        if m.view[i] = idx then return i
    end for
    return -1
end function
