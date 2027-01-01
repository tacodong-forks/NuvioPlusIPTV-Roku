' uses: components/LiveAccess.brs components/Util.brs components/Vod.brs
sub Main()
    if not LiveAccess_Adult("FR | XXX") or not LiveAccess_Adult("18 + Movies") then stop
    if LiveAccess_Adult("Adult Animation") or LiveAccess_Adult("Cartoons for Adults") or LiveAccess_Adult("Young Adult") then stop
    flags = { news: true }
    flags[LiveAccess_Key("one", "news")] = false
    if LiveAccess_GroupFlag(flags, "one", "news") or not LiveAccess_GroupFlag(flags, "two", "news") then stop
    if LiveAccess_Key("ab", "c") = LiveAccess_Key("a", "bc") then stop
    move = LiveAccess_Move(["A", "B", "C"], "A", "bottom")
    if move.before <> "C" or move.next <> "" then stop
    move = LiveAccess_Move(["A", "B", "C"], "C", "up")
    if move.before <> "A" or move.next <> "B" then stop
    if LiveAccess_Move(["A"], "A", "up") <> invalid then stop
    access = { locked: true, hidden: {}, excluded: {} }
    group = { name: "XXX", kind: "movie", lst: "one" }
    if Vod_Allowed(group, access) then stop
    access.locked = false
    if not Vod_Allowed(group, access) then stop
    access.hidden[Vod_HiddenKey(group)] = true
    if Vod_Allowed(group, access) then stop
    access.hidden = {}
    access.excluded.one = true
    if Vod_Allowed(group, access) then stop
    channels = { first: true, second: true }
    groups = { legacy: true }
    grouped = LiveAccess_Key("one", "news")
    groups[grouped] = false
    if LiveAccess_HiddenCount(channels, groups) <> 3 then stop
    LiveAccess_Restore(channels, groups, "channel", "first")
    if channels.DoesExist("first") or not channels.DoesExist("second") then stop
    parsed = LiveAccess_HiddenItem(grouped)
    if parsed.src <> "one" or parsed.group <> "news" then stop
    LiveAccess_Restore(channels, groups, "all", "")
    if LiveAccess_HiddenCount(channels, groups) <> 0 then stop
    cache = {}
    if LiveAccess_GroupAllowed(cache, "one", "XXX", {}, {}, {}, true, true) then stop
    if not LiveAccess_GroupAllowed(cache, "two", "XXX", {}, {}, { }, false, true) then stop
    if LiveAccess_GroupAllowed(cache, "one", "XXX", {}, {}, {}, false, true) then stop
    if LiveAccess_SortedPos([0, 4, 9, 40], 9) <> 2 then stop
    if LiveAccess_SortedPos([0, 4, 9, 40], 5) <> -1 then stop
    print "ALL PASSED"
end sub
