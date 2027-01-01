' uses: components/TemporaryCache.brs
sub Main()
    ok = true
    for each root in ["cachefs:/", "tmp:/"]
        for each saved in ["reg_integrations.json", "reg_iptvLists.json", "reg_prefs_primary.json", "reg_progress_primary.json", "music_playlists_primary.json", "iptv_history_primary.json", "cal_alternate.json", "../cal_primary.json"]
            if TempCache_Path(root, saved, "primary") <> "" then ok = false
        end for
        if TempCache_Path(root, "cal_primary.json", "primary") <> root + "cal_primary.json" then ok = false
    end for
    if TempCache_Path("cachefs:/p/", "0123456789abcdef0123456789abcdef.img", "primary") = "" then ok = false
    if TempCache_Path("cachefs:/p/", "0123456789abcdef0123456789abcdef.img.part", "primary") <> "" then ok = false
    if TempCache_Path("cachefs:/", "home_primary.json", "primary") = "" then ok = false
    if ok then print "ALL PASSED" else print "FAILED: unsafe cache scope"
end sub
