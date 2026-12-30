sub init()
    L_Texts(["loading"])
    m.video = m.top.findNode("video")
    m.loading = m.top.findNode("loading")
    m.video.observeField("state", "onState")
    m.top.observeField("visible", "onTrailerVisible")
end sub

sub onTrailer()
    m.global.setField("uiAct", "TrailerPlayer.onTrailer")
    Tr_Stop()
    t = m.top.trailer
    if t = invalid or Str_Of(t.url) = "" then return
    m.loading.visible = true
    m.video.EnableCookies()
    m.video.SetCertificatesFile("common:/certs/ca-bundle.crt")
    Tr_Start(t, false, true)
end sub

function Tr_Allowed() as boolean
    return m.top.visible
end function

sub onTrailerVisible()
    if not m.top.visible then Tr_Stop()
end sub

sub Tr_Ended(failed as boolean)
    m.top.event = { type: "close", error: failed }
end sub

sub onState()
    m.global.setField("uiAct", "TrailerPlayer.onState")
    if Tr_State(m.video.state)
        if m.trClip <> invalid then m.loading.visible = true
        return
    end if
    m.loading.visible = m.video.state <> "playing"
    if m.video.state = "playing" then m.video.setFocus(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "TrailerPlayer.onKeyEvent")
    if not press then return false
    if key = "back"
        Tr_Stop()
        Tr_Ended(false)
        return true
    end if
    return false
end function
