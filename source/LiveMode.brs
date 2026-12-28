' Chooses how Live TV loads: normal or light (what App_Lite() answers).
' Light leaves things out (Xtream's full guide, long guides, part of the movies), so
' Automatic only picks it when this Roku has shown that it can't do a normal load.
' The choice is made once, in Main, before any screen exists; everything else reads
' it from m.global.liveLight. New evidence therefore counts from the next start.
' Main can't use components/Util.brs, so nothing here depends on it.

' ESTIMATES, not measured on a real Roku yet. All the limits are here.
function Lm_Limits() as object
    return {
        lowmb: 20 ' free MB during a load that count as running out
        lowtimes: 2 ' loads that got that low and finished, or stopped for no known reason
        failtimes: 3 ' loads in a row cut short, when we can't tell that it was memory
    }
end function

' auto, normal or light: what the person picked in Settings
function Lm_Choice() as string
    v = CreateObject("roRegistrySection", "nuviotv_perf").Read("live")
    if v <> "light" and v <> "normal" then v = "auto"
    return v
end function

sub Lm_SetChoice(v as string)
    sec = CreateObject("roRegistrySection", "nuviotv_perf")
    sec.Write("live", v)
    sec.Flush()
end sub

function Lm_Blank(sig = "" as string) as object
    return { sig: sig, fails: 0, lows: 0, light: false, why: "", mb: -1 }
end function

' What is known about this Roku with the playlists it has now
function Lm_State() as object
    out = Lm_Blank()
    raw = CreateObject("roRegistrySection", "nuviotv_perf").Read("liveState")
    j = invalid
    if raw <> "" then j = ParseJson(raw)
    if type(j) = "roAssociativeArray" then out.Append(j)
    return out
end function

sub Lm_SaveState(state as object)
    sec = CreateObject("roRegistrySection", "nuviotv_perf")
    text = FormatJson(state)
    if sec.Read("liveState") = text then return
    sec.Write("liveState", text)
    sec.Flush()
end sub

' The marker: the record of the load that is running, deleted when it ends
function Lm_File() as string
    return "cachefs:/live_loading.json"
end function

function Lm_Marker() as dynamic
    raw = ReadAsciiFile(Lm_File())
    if raw = "" then return invalid
    j = ParseJson(raw)
    if type(j) <> "roAssociativeArray" or type(j.rec) <> "roAssociativeArray" then return invalid
    return j
end function

' Called once by Main. True: load the light way.
function Lm_Start(args as dynamic) as boolean
    try
        state = Lm_State()
        mark = Lm_Marker()
        if mark <> invalid and mark.seen <> true
            kind = Lm_ExitKind(Lm_ExitCode(args))
            state = Lm_Judge(state, mark, kind)
            Lm_SaveState(state)
            mark.seen = true
            mark.rec.ended = false
            mark.rec.exit = kind
            WriteAsciiFile(Lm_File(), FormatJson(mark))
        end if
        return Lm_Light(Lm_Choice(), state)
    catch e
        print "LIVE MODE FAIL "; e.message
    end try
    return false
end function

function Lm_Light(choice as string, state as object) as boolean
    if choice = "auto" then return state.light = true
    return choice = "light"
end function

' The app was closed with Back: nothing went wrong.
sub Lm_Closed()
    DeleteFile(Lm_File())
end sub

function Lm_ExitCode(args as dynamic) as string
    v = invalid
    if type(args) = "roAssociativeArray" then v = args.lastExitOrTerminationReason
    if v = invalid or GetInterface(v, "ifString") = invalid then return ""
    return v
end function

' Why the app stopped last time, as Roku tells it. Old versions say nothing.
function Lm_ExitKind(code as string) as string
    c = UCase(code)
    if c = "EXIT_CHANNEL_MEM_LIMIT_FG" or c = "EXIT_OUT_OF_MEMORY" then return "memory"
    if Left(c, 23) = "EXIT_BRIGHTSCRIPT_CRASH" then return "crash"
    for each fine in ["EXIT_USER_NAV", "EXIT_POWER_MODE", "EXIT_SETTINGS_UPDATE", "EXIT_IDLE_AUTO_EXIT", "EXIT_BRIGHTSCRIPT_STOP", "EXIT_CHANNEL_MEM_LIMIT_BG"]
        if c = fine then return "user"
    end for
    return "unknown"
end function

' A normal load was cut short. What does it say about this Roku?
function Lm_Judge(state as object, mark as object, kind as string) as object
    rec = mark.rec
    if rec.method = "light" or kind = "user" then return state
    if state.sig <> mark.sig then state = Lm_Blank(mark.sig)
    limits = Lm_Limits()
    low = Lm_IsLow(rec)
    if low and kind = "unknown"
        ' Perhaps the person just left: that takes a second time
        state.lows = state.lows + 1
        state.mb = rec.low
        if state.lows < limits.lowtimes then return state
    end if
    if kind = "memory" or low
        state.light = true
        state.why = "memory"
        if low then state.mb = rec.low
        return state
    end if
    ' People often leave while the guide or the movies load, which can take minutes.
    ' If Roku doesn't say why the app stopped, only the channels count.
    if kind = "unknown" and rec.phase <> "channels" then return state
    state.fails = state.fails + 1
    if state.fails >= limits.failtimes
        state.light = true
        state.why = "stopped"
    end if
    return state
end function

function Lm_IsLow(rec as object) as boolean
    if rec.low = invalid or rec.low < 0 then return false
    return rec.low < Lm_Limits().lowmb
end function

' A load ran to its end.
function Lm_Finished(state as object, rec as object, sig as string) as object
    if rec.method = "light" then return state
    if state.sig <> sig then state = Lm_Blank(sig)
    state.fails = 0
    if rec.failed > 0 or not (rec.newlist or rec.newguide) then return state
    if Lm_IsLow(rec)
        state.lows = state.lows + 1
        state.mb = rec.low
        if state.lows >= Lm_Limits().lowtimes
            state.light = true
            state.why = "low"
        end if
    else if rec.newlist
        ' A whole normal load that went well, for example after someone picked Normal
        state = Lm_Blank(sig)
    end if
    return state
end function

function Lm_Sig(text as string) as string
    ba = CreateObject("roByteArray")
    ba.FromAsciiString(text)
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    return Left(digest.Process(ba), 12)
end function

' From here on: called by the loading Task, through components/LoadPerf.brs

sub Lm_Begin(rec as object, lists as string)
    sig = Lm_Sig(lists)
    state = Lm_State()
    ' Other playlists: forget what the old ones showed and try the normal way again
    if state.sig <> "" and state.sig <> sig then Lm_SaveState(Lm_Blank(sig))
    m.lmSig = sig
    Lm_Mark(rec)
end sub

sub Lm_Mark(rec as object)
    if m.lmSig <> invalid then WriteAsciiFile(Lm_File(), FormatJson({ sig: m.lmSig, rec: rec }))
end sub

' Another load may have started meanwhile and put its own marker there.
sub Lm_Unmark(rec as object)
    mark = Lm_Marker()
    if mark <> invalid and mark.rec.id = rec.id then DeleteFile(Lm_File())
    m.lmSig = invalid
end sub

sub Lm_End(rec as object)
    if m.lmSig = invalid then return
    ' The screen unpacks the channels on its own thread: that belongs to the load too
    if rec.shown > 0
        clock = CreateObject("roTimespan")
        while not m.top.ack and clock.TotalMilliseconds() < 20000
            sleep(250)
        end while
    end if
    Lm_SaveState(Lm_Finished(Lm_State(), rec, m.lmSig))
    Lm_Unmark(rec)
end sub
