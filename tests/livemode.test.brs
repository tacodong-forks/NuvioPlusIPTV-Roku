' uses: source/LiveMode.brs
sub Main()
    ok = true
    sec = CreateObject("roRegistrySection", "nuviotv_perf")
    sec.Delete("live")
    sec.Delete("liveState")
    DeleteFile(Lm_File())
    home = { lastExitOrTerminationReason: "EXIT_USER_NAV" }
    memory = { lastExitOrTerminationReason: "EXIT_CHANNEL_MEM_LIMIT_FG" }
    crash = { lastExitOrTerminationReason: "EXIT_BRIGHTSCRIPT_CRASH" }

    ' A new Roku, and one where every load ends
    ok = Check("first start", Lm_Start(invalid), false) and ok
    ok = Check("no evidence", Lm_Start(memory), false) and ok

    ' Leaving with Home never counts, not even with little memory left
    for i = 1 to 10
        ok = Check("home", Cut("channels", 5, home), false) and ok
    end for

    ' Roku doesn't say why: only repeatedly, and only while the channels load
    for i = 1 to 10
        ok = Check("left during the guide", Cut("guide", 200, {}), false) and ok
    end for
    ok = Check("unknown 1", Cut("channels", 200, invalid), false) and ok
    ok = Check("unknown 2", Cut("channels", 200, {}), false) and ok
    Lm_SaveState(Lm_Finished(Lm_State(), Rec("guide", 200), "a"))
    ok = Check("a finished load starts over", Cut("channels", 200, {}), false) and ok
    ok = Check("unknown 2 again", Cut("channels", 200, {}), false) and ok
    ok = Check("unknown 3", Cut("channels", 200, {}), true) and ok
    ok = Check("why", Lm_State().why, "stopped") and ok
    ok = Check("stays", Lm_Start(home), true) and ok

    ' The same marker counts once
    Lm_SaveState(Lm_Blank("a"))
    Mark("channels", 200)
    Lm_Start(crash)
    Lm_Start(crash)
    ok = Check("counted once", Lm_State().fails, 1) and ok

    ' Crashes count in any part of the load; memory needs no repeating
    Lm_SaveState(Lm_Blank("a"))
    Cut("guide", 200, crash)
    Cut("guide", 200, crash)
    ok = Check("crash 3", Cut("guide", 200, crash), true) and ok
    Lm_SaveState(Lm_Blank("a"))
    ok = Check("out of memory", Cut("guide", 200, memory), true) and ok
    Lm_SaveState(Lm_Blank("a"))
    ok = Check("unknown, little memory", Cut("guide", 5, {}), false) and ok
    ok = Check("unknown, little memory again", Cut("guide", 5, {}), true) and ok
    Lm_SaveState(Lm_Blank("a"))
    ok = Check("unknown, memory not known", Cut("guide", -1, {}), false) and ok

    ' The person decides
    Cut("guide", 5, memory)
    Lm_SetChoice("normal")
    ok = Check("normal wins", Lm_Start(home), false) and ok
    Lm_SetChoice("auto")
    ok = Check("automatic remembers", Lm_Start(home), true) and ok
    Lm_SaveState(Lm_Finished(Lm_State(), Rec("guide", 200), "a"))
    ok = Check("a good normal load clears it", Lm_Start(home), false) and ok
    Lm_SetChoice("light")
    ok = Check("light wins", Lm_Start(home), true) and ok
    Lm_SetChoice("auto")

    ' Loads that end with little memory left
    st = Lm_Finished(Lm_Blank("a"), Rec("guide", 5), "a")
    ok = Check("low once", st.light, false) and ok
    saved = Rec("guide", 200)
    saved.newlist = false
    saved.newguide = false
    st = Lm_Finished(st, saved, "a")
    ok = Check("a saved copy says nothing", st.lows, 1) and ok
    ok = Check("low twice", Lm_Finished(st, Rec("guide", 5), "a").light, true) and ok
    st = Lm_Finished(Lm_Blank("a"), Rec("guide", 5), "a")
    st = Lm_Finished(st, Rec("guide", 200), "a")
    ok = Check("not in a row", Lm_Finished(st, Rec("guide", 5), "a").light, false) and ok
    ok = Check("exactly the limit", Lm_IsLow(Rec("guide", Lm_Limits().lowmb)), false) and ok

    ' Light loads say nothing about normal ones; other playlists start over
    picked = Lm_Blank("a")
    picked.light = true
    r = Rec("guide", 200)
    r.method = "light"
    ok = Check("light load ends", Lm_Finished(picked, r, "a").light, true) and ok
    Lm_SaveState(picked)
    Lm_Begin(r, "same")
    ok = Check("other playlists", Lm_State().light, false) and ok
    one = Lm_State().sig
    picked.sig = one
    Lm_SaveState(picked)
    Lm_Begin(r, "same")
    ok = Check("same playlists", Lm_State().light, true) and ok
    ok = Check("signature hides the address", Lm_Sig("http://user:pass@x") <> Lm_Sig("http://user:pass@y") and Len(one) = 12, true) and ok

    ' One load must not remove the marker of the next one
    other = Rec("channels", 200)
    other.id = "2"
    Lm_Mark(other)
    Lm_Unmark(r)
    ok = Check("newer marker kept", Lm_Marker().rec.id, "2") and ok
    WriteAsciiFile(Lm_File(), "{broken")
    ok = Check("damaged marker", Lm_Start(memory), true) and ok
    Lm_Closed()
    ok = Check("closed with Back", Lm_Marker() = invalid, true) and ok
    if ok then print "ALL PASSED"
end sub

function Rec(phase as string, low as integer) as object
    return { id: "1", method: "normal", phase: phase, low: low, failed: 0, newlist: true, newguide: true, laststep: "parse" }
end function

sub Mark(phase as string, low as integer)
    m.lmSig = "a"
    Lm_Mark(Rec(phase, low))
end sub

' A load is cut short and the app starts again
function Cut(phase as string, low as integer, args as dynamic) as boolean
    Mark(phase, low)
    return Lm_Start(args)
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got <> invalid
        if got = want then return true
    end if
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
