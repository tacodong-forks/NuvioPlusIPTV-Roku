' Setup Sync in the app: when it runs, and its rows in Settings > Live TV.
' Off until someone turns it on for this account in this profile. While it's
' off nothing is sent.

function SSync_Now() as dynamic
    if not Live_On() then return invalid
    address = Config_SetupSyncUrl()
    if address = "" then return invalid
    integ = St_Integrations()
    if not SSync_CanUse(integ, address, Config_NuvioServer()) then return invalid
    return { address: address, uid: SSync_Uid(integ.nuvioAccess), pid: Iptv_Pid() }
end function

function SSync_Is(a as dynamic, b as dynamic) as boolean
    if a = invalid or b = invalid then return false
    return a.uid = b.uid and a.pid = b.pid
end function

' Live TV opened.
sub SSync_Opened()
    who = SSync_Now()
    if who = invalid then return
    if not SSync_State(who.uid, who.pid).on then return
    SSync_Setup()
    s = m.ssync
    if SSync_Is(s.who, who) and s.clock <> invalid and s.clock.TotalSeconds() < 180 then return
    SSync_Start()
end sub

' Playlists changed here, on the TV or from the phone page.
sub SSync_Changed()
    who = SSync_Now()
    if who = invalid then return
    if not SSync_State(who.uid, who.pid).on then return
    SSync_Setup()
    SSync_Soon(2)
end sub

sub SSync_Setup()
    if m.ssync <> invalid then return
    m.ssync = { task: invalid, who: invalid, clock: invalid, again: false, waits: 0, repeats: 0, state: "", at: "" }
    m.ssyncSoon = m.top.createChild("Timer")
    m.ssyncSoon.observeField("fire", "onSSyncTimer")
    m.ssyncEvery = m.top.createChild("Timer")
    m.ssyncEvery.duration = 900
    m.ssyncEvery.repeat = true
    m.ssyncEvery.observeField("fire", "onSSyncTimer")
    m.ssyncEvery.control = "start"
end sub

sub SSync_Soon(seconds as integer)
    m.ssyncSoon.control = "stop"
    m.ssyncSoon.duration = seconds
    m.ssyncSoon.control = "start"
end sub

sub onSSyncTimer()
    m.lastAct = "onSSyncTimer"
    SSync_Start()
end sub

sub SSync_Start()
    who = SSync_Now()
    if who = invalid then return
    state = SSync_State(who.uid, who.pid)
    if not state.on then return
    SSync_Setup()
    s = m.ssync
    if s.task <> invalid
        s.again = true
        return
    end if
    ' The other account tasks can renew the sign-in too: take turns.
    if (m.accountTask <> invalid or m.pushTask <> invalid or m.progressTask <> invalid) and s.waits < 20
        s.waits = s.waits + 1
        SSync_Soon(3)
        return
    end if
    s.waits = 0
    s.again = false
    s.who = who
    s.clock = CreateObject("roTimespan")
    all = SSync_Local()
    if all = invalid
        SSync_Show("unreadableHere")
        return
    end if
    s.task = CreateObject("roSGNode", "SetupSyncTask")
    s.task.params = { address: who.address, uid: who.uid, pid: who.pid, all: all, base: state.base, gone: SSync_Gone(who.pid), leagues: Iptv_Store("Sports").leagues, leagueBase: state.leagueBase }
    s.task.observeField("result", "onSSyncDone")
    s.task.observeField("state", "onSSyncStopped")
    s.task.control = "RUN"
    SSync_Show("syncing")
end sub

sub onSSyncStopped(event as object)
    if event.getData() <> "stop" then return
    task = event.getRoSGNode()
    if m.ssync.task = invalid or not task.isSameNode(m.ssync.task) then return
    if type(task.result) = "roAssociativeArray" then return
    m.ssync.task = invalid
    SSync_Show("0")
end sub

sub onSSyncDone(event as object)
    m.lastAct = "onSSyncDone"
    s = m.ssync
    task = event.getRoSGNode()
    if s.task = invalid or not task.isSameNode(s.task) then return
    s.task = invalid
    SSync_Finish(task.result)
    if s.again then SSync_Soon(2)
end sub

sub SSync_Finish(r as object)
    s = m.ssync
    who = SSync_Now()
    ' Signed out, another account or profile, or turned off meanwhile.
    if not SSync_Is(who, s.who)
        s.state = ""
        if who <> invalid then s.again = true
        return
    end if
    state = SSync_State(who.uid, who.pid)
    if not state.on then return
    if not Bool_Of(r.ok, false)
        why = Str_Of(r.why)
        if why = "http" then why = ToInt(r.code, 0).ToStr()
        SSync_Show(why)
        return
    end if
    all = SSync_Local()
    if all = invalid
        SSync_Show("unreadableHere")
        return
    end if
    merged = SSync_Merge(r.base, all, who.pid, r.text, SSync_Gone(who.pid))
    if not merged.ok
        SSync_Show("unreadable")
        return
    end if
    ' The leagues were exchanged: note it before the playlists may ask for another round.
    if SSL_Valid(r.leagues)
        saved = Iptv_Store("Sports")
        if FormatJson(saved.leagues) = FormatJson(r.sentLeagues)
            state.leagueBase = r.leagues
            if FormatJson(saved.leagues) <> FormatJson(r.leagues)
                saved.leagues = r.leagues
                Iptv_SaveStore("Sports", saved)
                if m.page = "sports" then Sports_Load(true)
            end if
        else
            ' A league was toggled during the request. Keep the on-screen edit
            ' and retry against the choices read by this request.
            state.leagueBase = r.sentLeagues
            if not SSL_Valid(state.leagueBase) then state.leagueBase = Sp_DefaultLeagues(Sp_Region())
            s.again = true
        end if
        SSync_SaveState(who.uid, who.pid, state)
    end if
    if merged.remoteChanged
        ' Playlists changed here while it was saving: combine and save again first.
        s.repeats = s.repeats + 1
        if s.repeats <= 3
            s.again = true
        else
            s.repeats = 0
            SSync_Show("again")
        end if
        return
    end if
    s.repeats = 0
    if merged.localChanged
        if type(ParseJson(FormatJson(merged.all))) <> "roArray"
            SSync_Show("unreadable")
            return
        end if
        St_Set("iptvLists", merged.all)
        if m.livePage <> invalid then m.livePage.reload = true
    end if
    if type(r.guides) = "roArray"
        had = St_Get("iptvGuides_" + who.pid, [])
        if FormatJson(had) <> FormatJson(r.guides)
            St_Set("iptvGuides_" + who.pid, r.guides)
            if m.livePage <> invalid then m.livePage.reload = true
        end if
    end if
    if type(r.follows) = "roAssociativeArray"
        old = Sf_Get()
        ' Per account: what another account doesn't follow was not removed here.
        was = St_Get("iptvFollowBase_" + who.pid, invalid)
        if type(was) <> "roAssociativeArray" or Str_Of(was.uid) <> Str_Of(who.uid) then was = { keys: invalid }
        new0 = Sf_Merge(old, r.follows, was.keys)
        St_Set("iptvFollowBase_" + who.pid, { uid: who.uid, keys: Sf_Keys(r.follows).Keys() })
        if FormatJson(new0) <> FormatJson(old)
            Sf_Save(new0)
            Sf_Changed()
            if m.page = "sports" then Sports_Load(false)
        end if
    end if
    state.base = merged.base
    SSync_SaveState(who.uid, who.pid, state)
    if FormatJson(merged.gone) <> FormatJson(SSync_Gone(who.pid)) then St_Set("syncgone_" + who.pid, merged.gone)
    now = CreateObject("roDateTime")
    now.ToLocalTime()
    s.at = Fmt_Clock(now)
    SSync_Show("ok")
end sub

sub SSync_Show(state as string)
    m.ssync.state = state
    if m.settingsOpen then refreshSettings()
end sub

function SSync_Status(who as object) as string
    s = m.ssync
    if s = invalid or not SSync_Is(s.who, who) or s.state = "" then return L("Todavía no se ha sincronizado.")
    if s.state = "syncing" then return L("Sincronizando...")
    if s.state = "ok" then return L("Última sincronización: {h}").Replace("{h}", s.at)
    if s.state = "401" then return L("Vuelve a iniciar sesión en Nuvio para sincronizar.")
    if s.state = "403" then return L("Setup Sync no está activado para esta cuenta de Nuvio.")
    if s.state = "413" then return L("Tu configuración es demasiado grande para sincronizarla.")
    if s.state = "429" then return L("Hoy ya se sincronizó demasiadas veces. Intenta mañana.")
    if s.state = "again" then return L("Otro dispositivo está guardando. Intenta de nuevo en un momento.")
    if s.state = "account" then return L("La cuenta de Nuvio cambió. Intenta de nuevo.")
    if s.state = "unreadable" then return L("No se pudo leer la configuración guardada. No se cambió nada.")
    if s.state = "unreadableHere" then return L("No se pudieron leer las listas de este Roku. No se cambió nada.")
    code = s.state.ToInt()
    if code <= 0 then return L("No se pudo conectar con Setup Sync.")
    return L("Setup Sync respondió con un error (HTTP {n}).").Replace("{n}", code.ToStr())
end function

sub SSync_Rows(rows as object)
    who = SSync_Now()
    if who = invalid then return
    on = SSync_State(who.uid, who.pid).on
    rows.Push(Set_Header(L("Sincronizar listas")))
    rows.Push(Set_Toggle("ssyncOn", L("Sincronizar con tu cuenta de Nuvio"), L("Guarda en línea las listas y contraseñas de este perfil. Lo que agregues o quites cambia en todos tus dispositivos."), on))
    if on then rows.Push(Set_Row("ssyncNow", L("Sincronizar ahora"), SSync_Status(who), ""))
end sub

function SSync_Row(row as string) as boolean
    if row <> "ssyncOn" and row <> "ssyncNow" then return false
    who = SSync_Now()
    if who <> invalid
        if row = "ssyncOn"
            state = SSync_State(who.uid, who.pid)
            state.on = not state.on
            SSync_SaveState(who.uid, who.pid, state)
        end if
        SSync_Start()
    end if
    refreshSettings()
    return true
end function
