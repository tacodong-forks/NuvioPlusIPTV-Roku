' uses: components/Util.brs components/I18n.brs components/MusicStore.brs components/MusicUi.brs
sub Main()
    m.activePid = "first"
    m.musicFor = "first"
    m.musicPid = "first"
    if not Music_IsCurrent() or MuSt_Key("Queue") <> "musicQueue_first" then stop
    m.activePid = "second"
    if Music_IsCurrent() or MuSt_Key("Queue") <> "musicQueue_first" then stop
    if MuSt_Key("Recent") <> "musicRecent_first" then stop
    m.musicFor = "second"
    m.musicPid = "second"
    if not Music_IsCurrent() or MuSt_Key("Queue") <> "musicQueue_second" then stop
    m.musicPid = invalid
    if MuSt_Key("Recent") <> "musicRecent_second" then stop
    print "ALL PASSED"
end sub

function St_ActiveProfile() as object
    return { id: m.activePid }
end function
