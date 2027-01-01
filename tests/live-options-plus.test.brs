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
    print "ALL PASSED"
end sub
