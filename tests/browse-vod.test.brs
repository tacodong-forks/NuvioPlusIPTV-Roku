' uses: components/BrowseVodPages.brs components/Util.brs components/Vod.brs
sub Main()
    groups = [{ key: "a", kind: "movie", lst: "1", count: 30, name: "IPTV - Action" }, { key: "b", kind: "series", lst: "1", count: 5, name: "Shows" }, { key: "c", kind: "movie", lst: "2", count: 7, name: "Action" }]
    if BrowseVod_Pick(groups, "movie", "").Count() <> 2 then stop
    if BrowseVod_Pick(groups, "movie", "2")[0].key <> "c" then stop
    counts = BrowseVod_Counts(groups)
    if counts["1"] <> 35 or counts["2"] <> 7 then stop
    if BrowseVod_Name(groups[0]) <> "Action" then stop

    groups[2].name = "IPTV - Action"
    BrowseVod_MarkSame(groups)
    if groups[0].same <> true or groups[2].same <> true or groups[1].same = true then stop

    many = []
    for i = 0 to 9
        many.Push(i)
    end for
    if BrowseVod_Next(many, 0, 0, 0).Count() <> 6 then stop
    if BrowseVod_Next(many, 6, 1, 6).Count() <> 0 then stop
    last = BrowseVod_Next(many, 6, 2, 6)
    if last.Count() <> 4 or last[0] <> 6 then stop
    if BrowseVod_Next(many, 10, 9, 10).Count() <> 0 then stop
    if BrowseVod_Limit() mod BrowseVod_Cols() <> 0 then stop

    t = Chr(9)
    lines = ["M" + t + "Zulu" + t + "2020" + t + "", "M" + t + "alpha" + t + "" + t + "", "M" + t + "Mike" + t + "2024" + t + ""]
    if Vod_Split(Vod_Sorted(lines, "az")[0])[1] <> "alpha" then stop
    if Vod_Split(Vod_Sorted(lines, "za")[0])[1] <> "Zulu" then stop
    old = Vod_Sorted(lines, "old")
    if Vod_Split(old[0])[1] <> "Zulu" or Vod_Split(old[2])[1] <> "alpha" then stop
    new = Vod_Sorted(lines, "new")
    if Vod_Split(new[0])[1] <> "Mike" or Vod_Split(new[2])[1] <> "alpha" then stop
    if Vod_Sorted(lines, "")[0] <> lines[0] then stop
    print "ALL PASSED"
end sub
