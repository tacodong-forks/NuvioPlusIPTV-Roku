' The only writer for received live selections. The network Task returns
' candidates, not edits: reconcile with the settings as they are *now*.
sub SCR_ApplyFavorites(who as object, result as object)
    if not SSC_Current(SSync_Now(), who) then return
    if result.favs = invalid and result.groups = invalid then return
    pid = who.pid
    ledger = SCR_Ledger(pid)
    received = ledger[who.uid]
    if type(received) <> "roAssociativeArray" then received = {}
    before = FormatJson(received)
    changed = false
    if result.favs <> invalid
        key = "iptvFavs_" + pid
        favs = St_Get(key, [])
        if type(favs) = "roArray"
            merged = SCF_Favs(favs, SCR_Map(received.favs), result.favs)
            if SCR_Fits(merged.local, favs)
                received.favs = merged.base
                if FormatJson(favs) <> FormatJson(merged.local)
                    St_Set(key, merged.local)
                    changed = true
                end if
            end if
        end if
    end if
    if result.groups <> invalid
        key = "iptvCustomGroups_" + pid
        groups = St_Get(key, {})
        if type(groups) = "roAssociativeArray"
            merged = SCF_Groups(groups, SCR_Map(received.groups), result.groups)
            if SCR_Fits(merged.local, groups)
                received.groups = merged.base
                if FormatJson(groups) <> FormatJson(merged.local)
                    St_Set(key, merged.local)
                    changed = true
                end if
            end if
        end if
    end if
    if before <> FormatJson(received)
        ledger[who.uid] = received
        St_Set("syncReceived_" + pid, ledger)
    end if
    if changed and m.livePage <> invalid then m.livePage.command = { action: "receivedMembership" }
end sub

function SSync_ReceiveParams(p as object, state as object) as object
    p.receiveFavorites = state.favorites
    p.receiveCalendar = state.calendar
    if not state.favorites then return p
    aliases = SSync_Map()
    for each lst in Iptv_Lists()
        if lst.on = false or lst.liveEnabled = false then continue for
        if lst.type = "m3u" or lst.type = "xtream" then aliases[lst.id] = SSync_Key(lst)
    end for
    p.receiveAliases = aliases
    return p
end function

' A new playlist may have arrived in the same GET. Reproject the original
' selections after the channel cache lands, without making another request.
sub SCR_ChannelsReady()
    pending = m.receivePending
    if pending = invalid then return
    m.receivePending = invalid
    if not SSC_Current(SSync_Now(), pending.who) then return
    state = SSync_State(pending.who.uid, pending.who.pid)
    if not state.on or not state.favorites then return
    m.receiveTask = CreateObject("roSGNode", "SetupSyncTask")
    m.receiveWho = pending.who
    m.receiveTask.params = SSync_ReceiveParams({ operation: "project", pid: pending.who.pid, cloud: pending.cloud }, state)
    m.receiveTask.observeField("result", "onSCR_Projected")
    m.receiveTask.control = "RUN"
end sub

sub onSCR_Projected(event as object)
    task = event.getRoSGNode()
    if m.receiveTask = invalid or not m.receiveTask.isSameNode(task) then return
    m.receiveTask = invalid
    who = SSync_Now()
    if not SSC_Current(who, m.receiveWho) then return
    state = SSync_State(who.uid, who.pid)
    if state.on and state.favorites then SCR_ApplyFavorites(who, task.result)
end sub
