' uses: components/Config.brs components/I18n.brs components/Util.brs components/PlaybackOptions.brs components/views/LivePlayerOptions.brs
sub Main()
    cases = [
        { name: "Android speed choices", ok: Opt_Rates().Join(",") = "0.25,0.5,0.75,1,1.25,1.5,1.75,2" }
        { name: "field and HLS required", ok: Opt_SpeedAllowed(true, "hls", false, false) and not Opt_SpeedAllowed(false, "hls", false, false) }
        { name: "other transports excluded", ok: not Opt_SpeedAllowed(true, "dash", false, false) and not Opt_SpeedAllowed(true, "mp4", false, false) }
        { name: "pipe and replay excluded", ok: not Opt_SpeedAllowed(true, "hls", true, false) and not Opt_SpeedAllowed(true, "hls", false, true) }
        { name: "replay restarts and reload retains position", ok: Opt_RestartAt("replay", 55.0, 70.0) = 0 and Opt_RestartAt("reload", 55.9, -1.0) = 55 }
        { name: "speed keeps pending seek", ok: Opt_RestartAt("1.5", 55.0, 75.0) = 75 }
        { name: "legacy soft preserved", ok: Opt_BackOpacity(Opt_StyleLocal({ subBg: "soft" })) = 53 }
        { name: "legacy solid preserved", ok: Opt_BackOpacity(Opt_StyleLocal({ subBg: "solid" })) = 90 }
        { name: "independent alpha override", ok: Opt_BackOpacity(Opt_StyleLocal({ subBg: "solid", subBgOpacity: 0 })) = 0 }
        { name: "style reset defaults", ok: Opt_StyleLocal({}).edge = "shadow" and Opt_StyleLocal({}).textOpacity = 100 and Opt_BackOpacity(Opt_StyleLocal({})) = 0 }
        { name: "timing and language not style keys", ok: not Opt_StyleKeys().DoesExist("subDelay") and not Opt_StyleKeys().DoesExist("subLang") }
        { name: "legacy startup behavior", ok: Opt_StartupTimeout(invalid, true) = 14 and Opt_StartupTimeout(45, false) = 20 }
        { name: "custom timeout validated", ok: Opt_StartupTimeout(45, true) = 45 and Opt_StartupTimeout(12, true) = 14 }
        { name: "settings opacity steps", ok: Opt_PercentValues(5).Count() = 21 and Opt_PercentNames(10)[10] = "100%" }
    ]
    m.altIdx = 1
    rows = Live_FeedRows({ a: [{ n: "Test HD" }, { n: "Test SD" }] })
    cases.Push({ name: "backup feed selection", ok: rows.Count() = 2 and not rows[0].checked and rows[1].checked and rows[1].id = "1" })
    cases.Push({ name: "no backup UI for single feed", ok: Live_FeedRows({ a: [{ n: "Test HD" }] }).Count() = 0 })
    m.video = { videoFormat: "h264", audioFormat: "aac", streamingSegment: { width: 1280, height: 720 } }
    d = Live_StreamDetails()
    cases.Push({ name: "stream details from the decoder", ok: d.video = "H264" and d.audio = "AAC" and d.resolution = "1280 × 720" })
    m.video = {}
    cases.Push({ name: "missing stream details omitted", ok: Live_StreamDetails().resolution = "" and Live_StreamDetails().audio = "" })
    ok = true
    for each c in cases
        if not c.ok
            print "FAIL: "; c.name
            ok = false
        end if
    end for
    if ok then print "PASS: "; cases.Count(); " playback options cases" else stop
end sub

function Live_Alts(c as object) as object
    return c.a
end function
