' Shared by all trailer views. Only Tasks resolve sources or fetch media.
' A preview that starts by itself never interrupts music; one that was asked for does.
sub Tr_Start(t as dynamic, muted as boolean, asked = false as boolean)
    if t = invalid or Str_Of(t.url) = "" or not Tr_Allowed() then return
    if not asked and Sound_Music() then return
    m.trClip = t
    m.trMuted = muted
    m.trAsked = asked
    m.trRetried = false
    Tr_Prepare()
end sub

sub Tr_Prepare()
    t = m.trClip
    if Str_Of(t.source) <> "youtube"
        Tr_Play(t)
        return
    end if
    relay = CreateObject("roSGNode", "NuTubeRelay")
    relay.trailerUrl = t.url
    relay.trailerMp4 = t.format = "mp4"
    ' The old resolver supplies the User-Agent that obtained the stream.
    if type(t.headers) = "roArray"
        for each h in t.headers
            if LCase(Left(h, 11)) = "user-agent:" then relay.agent = Mid(h, 12).Trim()
        end for
    end if
    m.trRelay = relay
    relay.observeField("port", "Tr_OnPort")
    relay.control = "RUN"
end sub

sub Tr_OnPort(event as object)
    relay = event.getRoSGNode()
    if m.trRelay = invalid or not relay.isSameNode(m.trRelay) then return
    relay.unobserveField("port")
    if not Tr_Allowed() or (not m.trAsked and Sound_Music())
        Tr_Stop()
    else if relay.port < 1
        Tr_Fail()
    else
        t = {}
        t.Append(m.trClip)
        t.headers = []
        root = "http://127.0.0.1:" + relay.port.ToStr() + "/"
        if relay.trailerMp4
            t.url = root + "trailer.mp4"
        else
            t.url = root + Mid(t.url, 9)
        end if
        Tr_Play(t)
    end if
end sub

sub Tr_Play(t as object)
    if not m.trMuted and m.trSound = invalid and m.global.hasField("musicTaken")
        m.trSound = m.global.musicTaken + 1
        Sound_Take()
    end if
    m.video.mute = m.trMuted
    m.video.content = Trailer_Content(t)
    m.trPlaying = true
    m.video.control = "play"
end sub

sub Tr_Fail()
    if m.trClip = invalid then return
    Tr_StopAttempt()
    remaining = m.trClip.remaining
    if not m.trRetried and type(remaining) = "roArray" and remaining.Count() > 0 and Tr_Allowed()
        m.trRetried = true
        task = CreateObject("roSGNode", "TrailerTask")
        task.retry = true
        task.candidates = remaining
        m.trRetry = task
        task.observeField("result", "Tr_OnRetry")
        task.control = "RUN"
        return
    end if
    errorVisible = Tr_Allowed()
    Tr_Stop()
    if errorVisible then Tr_Ended(true)
end sub

sub Tr_OnRetry(event as object)
    task = event.getRoSGNode()
    if m.trRetry = invalid or not task.isSameNode(m.trRetry) then return
    task.unobserveField("result")
    m.trRetry = invalid
    if not Tr_Allowed() or (not m.trAsked and Sound_Music())
        Tr_Stop()
        return
    end if
    t = task.result
    if t = invalid or Str_Of(t.url) = ""
        Tr_Fail()
        return
    end if
    t.title = m.trClip.title
    m.trClip = t
    Tr_Prepare()
end sub

' True when this state no longer belongs to a playable attempt.
function Tr_State(state as string) as boolean
    if not Bool_Of(m.trPlaying, false) then return true
    if state = "playing" and not Tr_Allowed()
        Tr_Stop()
        Tr_Ended(false)
        return true
    end if
    if state = "finished" or state = "stopped"
        Tr_Stop()
        Tr_Ended(false)
        return true
    end if
    if state = "error"
        Tr_Fail()
        return true
    end if
    return false
end function

sub Tr_StopAttempt()
    if Bool_Of(m.trPlaying, false)
        m.trPlaying = false
        m.video.control = "stop"
        m.video.content = invalid
    end if
    if m.trRelay <> invalid
        m.trRelay.unobserveField("port")
        m.trRelay.quit = true
        m.trRelay = invalid
    end if
end sub

sub Tr_Stop()
    m.trClip = invalid
    if m.trRetry <> invalid
        m.trRetry.unobserveField("result")
        m.trRetry.control = "STOP"
        m.trRetry = invalid
    end if
    Tr_StopAttempt()
    if m.trSound <> invalid
        if m.global.musicTaken = m.trSound then m.global.musicReturned = m.trSound
        m.trSound = invalid
    end if
end sub
