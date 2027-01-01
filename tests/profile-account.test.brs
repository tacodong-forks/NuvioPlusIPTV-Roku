' uses: components/Config.brs components/Util.brs components/I18n.brs components/ProfileAccountData.brs
sub Main()
    raw = { addons: { "12": 3, "2": 7 }, plugins: { "2": 1 }, profiles: { "1": { name: "Example" } }, watched_items: { "12": 2 } }
    rows = Prof_Overview(raw)
    CheckProfile(rows.Count() = 4 and rows[1].label = "Example" and rows[2].id = "2" and rows[3].id = "12", "union and numeric sort")
    CheckProfile(rows[0].badge = "10 / 1 / 0 / 0 / 2" and rows[2].badge = "7 / 1 / 0 / 0 / 0", "totals and missing counts")
    CheckProfile(Prof_Overview({ addons: [] }) = invalid, "malformed buckets")
    from = { player_settings: { skip_intro_enabled: { "type": "boolean", "value": true }, api_key: "source" }, layout_settings: { use_episode_thumbnails_in_cw: true }, provider_credentials: { key: "source" }, livetv: { playlist: "source" } }
    dst = { player_settings: { api_key: "target" } }
    CheckProfile(Prof_SelectFeatures(from, dst, ["playback", "provider_credentials", "livetv"]), "copy selected playback")
    CheckProfile(dst.player_settings.skip_intro_enabled["value"] = true and dst.player_settings.api_key = "target" and dst.Count() = 1, "only selected allowed settings")
    CheckProfile(not Prof_SelectFeatures(from, dst, ["playback"]), "identical copy does not write")
    CheckProfile(Prof_SelectFeatures(from, dst, ["layout"]) and dst.layout_settings.use_episode_thumbnails_in_cw = true, "copy to a missing group")
    if m.failed = invalid then print "ALL PASSED"
end sub

sub CheckProfile(pass as boolean, name as string)
    if pass then print "PASS "; name else m.failed = true: print "FAILED "; name
end sub
