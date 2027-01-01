' Settings > Tracking: the accounts, where lists and progress come from, and what
' each service adds once it's connected.

function Tracking_HasKey(service as string, integ as object) as boolean
    if service = "trakt" then return Key_TraktId(integ) <> ""
    if service = "simkl" then return Key_SimklId(integ) <> ""
    return Config_MdbClientId() <> ""
end function

function Tracking_On(service as string, integ as object) as boolean
    if service = "trakt" then return Str_Of(integ.traktToken) <> ""
    if service = "simkl" then return Str_Of(integ.simklToken) <> ""
    return Str_Of(integ.mdbAccess) <> "" or Str_Of(integ.mdbRefresh) <> ""
end function

function Tracking_Name(service as string) as string
    names = { trakt: "Trakt", simkl: "Simkl", mdblist: "MDBList" }
    return Str_Of(names[service])
end function

' This build has no key for the service, so there's nothing to connect to.
function Tracking_Missing(service as string, integ as object) as boolean
    if Tracking_HasKey(service, integ) or Tracking_On(service, integ) then return false
    showMessage(Tracking_Name(service), L("Esta versión no incluye la clave de {p}, así que no se puede conectar.").Replace("{p}", Tracking_Name(service)))
    return true
end function

function Tracking_Value(service as string, integ as object, user as string) as string
    if Tracking_On(service, integ)
        if user <> "" then return user
        return L("Conectado")
    end if
    if not Tracking_HasKey(service, integ) then return L("No disponible")
    return L("Conectar")
end function

sub TrackSet_Rows(page as object, integ as object, mdbAccount as string)
    page.rows.Push(Set_Row("trakt", "Trakt", L("Vincula tu cuenta de Trakt con un código."), Tracking_Value("trakt", integ, Str_Of(integ.traktUser))))
    page.rows.Push(Set_Row("simkl", "Simkl", L("Vincula tu cuenta de Simkl con un código."), Tracking_Value("simkl", integ, Str_Of(integ.simklUser))))
    page.rows.Push(Set_Row("mdbAccount", "MDBList", L("Conecta tu cuenta con un código QR, como en Nuvio. Con la cuenta no hace falta la clave."), Tracking_Value("mdblist", integ, Str_Of(integ.mdbUser))))
    page.rows.Push(Set_Toggle("scrobble", L("Registrar lo que veo"), L("Envía inicio, pausa y fin de cada título."), integ.scrobble))
    page.rows.Push(Set_Header(L("Fuentes")))
    page.rows.Push(Set_Row("libSource", L("Biblioteca desde"), L("De dónde salen las listas de la biblioteca. Con un servicio conectado, Mi lista se guarda allí."), Track_SourceName(Track_Pick(integ, "lib"))))
    page.rows.Push(Set_Row("cwSource", L("Seguir viendo desde"), L("De dónde sale la fila Seguir viendo. Trakt, MDBList y Simkl aparecen cuando conectas su cuenta."), Track_SourceName(Track_Pick(integ, "cw"))))
    moreNames = { tmdb: "TMDB", trakt: "Trakt", simkl: "Simkl" }
    moreName = moreNames[Str_Of(St_Pref("moreSource"))]
    if moreName = invalid then moreName = "TMDB"
    page.rows.Push(Set_Row("moreSource", L("Fuente de Más como esto"), L("De dónde salen las recomendaciones en la ficha y al terminar de ver algo."), moreName))
    page.rows.Push(Set_Row("rateSource", L("Calificaciones"), L("Dónde se guardan y de dónde se muestran tus calificaciones. Califica desde la ficha de cada título."), Rate_Name(Rate_Source(integ))))
    page.rows.Push(Set_Header("Trakt"))
    if Tracking_On("trakt", integ)
        note = L("Cuánto historial de Trakt aparece en Seguir viendo.")
        if Track_Pick(integ, "cw") <> "trakt" then note = L("Se usa cuando Seguir viendo sale de Trakt.")
        page.rows.Push(Set_Row("traktWindow", L("Historial de Seguir viendo"), note, TrackSet_Days(ToInt(integ.traktWindow, 60))))
    end if
    page.rows.Push(Set_Toggle("traktComments", L("Comentarios de Trakt"), L("Muestra comentarios de Trakt en la ficha."), Bool_Of(integ.traktComments, true)))
    page.rows.Push(Set_Toggle("traktTranslate", L("Traducir comentarios"), L("Traduce al idioma del canal los comentarios que están en otro idioma."), Bool_Of(integ.traktTranslate, true)))
    note = L("Porcentaje a partir del cual un título cuenta como visto.")
    if Tracking_On("simkl", integ)
        page.rows.Push(Set_Header("Simkl"))
        page.rows.Push(Set_Row("simklWatched", L("Umbral de visto"), note, ToInt(integ.simklWatched, 80).ToStr() + "%"))
    end if
    if Tracking_On("mdblist", integ)
        page.rows.Push(Set_Header("MDBList"))
        page.rows.Push(Set_Row("mdbLists", L("Listas en la biblioteca"), L("Elige qué listas de MDBList aparecen. La Watchlist siempre se muestra."), TrackSet_ListCount(integ)))
        page.rows.Push(Set_Row("mdbWatched", L("Umbral de visto"), note, ToInt(integ.mdbWatched, 80).ToStr() + "%"))
    end if
end sub

function TrackSet_Days(days as integer) as string
    if days <= 0 then return L("Todo el historial")
    return L("{n} días").Replace("{n}", days.ToStr())
end function

function TrackSet_MdbLists() as object
    list = St_ReadFile("mdblists_" + St_ActiveProfile().id)
    if type(list) <> "roArray" then return []
    return list
end function

function TrackSet_Hidden(integ as object) as object
    out = {}
    if type(integ.mdbHidden) = "roArray"
        for each id in integ.mdbHidden
            out[Str_Of(id)] = true
        end for
    end if
    return out
end function

function TrackSet_ListCount(integ as object) as string
    lists = TrackSet_MdbLists()
    if lists.Count() = 0 then return ""
    hidden = TrackSet_Hidden(integ)
    shown = 0
    for each e in lists
        if not hidden.DoesExist(Str_Of(e.id)) then shown = shown + 1
    end for
    return shown.ToStr() + " / " + lists.Count().ToStr()
end function

sub TrackSet_Open(row as string, integ as object, focus = -1 as integer)
    items = []
    title = ""
    note = ""
    if row = "traktWindow"
        title = L("Historial de Seguir viendo")
        note = L("Cuánto historial de Trakt aparece en Seguir viendo.")
        now = ToInt(integ.traktWindow, 60)
        for each days in [14, 30, 60, 90, 180, 365, 0]
            if days = now and focus < 0 then focus = items.Count()
            items.Push({ id: days.ToStr(), label: TrackSet_Days(days), checked: days = now })
        end for
    else if row = "mdbLists"
        title = L("Listas en la biblioteca")
        note = L("Elige qué listas de MDBList aparecen. La Watchlist siempre se muestra.")
        hidden = TrackSet_Hidden(integ)
        for each e in TrackSet_MdbLists()
            items.Push({ id: Str_Of(e.id), label: Str_Of(e.name), checked: not hidden.DoesExist(Str_Of(e.id)) })
        end for
        if items.Count() = 0
            note = L("Aún no hay listas. Elige MDBList en Biblioteca desde y sincroniza.")
            items.Push({ id: "sync", label: L("Sincronizar ahora") })
        end if
    else
        title = L("Umbral de visto")
        note = L("Porcentaje a partir del cual un título cuenta como visto.")
        now = ToInt(integ[row], 80)
        for n = 80 to 100
            if n = now then focus = items.Count()
            items.Push({ id: n.ToStr(), label: n.ToStr() + "%", checked: n = now })
        end for
    end if
    if focus < 0 then focus = 0
    Sheet_Open({ title: title, subtitle: note, items: items, focus: focus, side: true }, "tracking", { row: row })
end sub

sub Tracking_Connected(service as string, user as string)
    if user = "" then user = Tracking_Name(service)
    text = L("Conectado como {u}").Replace("{u}", user) + chr(10)
    items = [{ id: "sync", label: L("Sincronizar ahora") }]
    if service = "mdblist"
        text = text + L("Las calificaciones y las listas de MDBList usan tu cuenta.")
    else if service = "trakt"
        text = text + L("Sincroniza tu lista de seguimiento, progreso, seguir viendo, scrobbles y listas personales con Trakt.")
    else
        text = text + L("Conecta Simkl para sincronizar listas, historial, progreso de reproducción y scrobbles.")
        items.Push({ id: "how", label: L("Cómo funciona la sincronización") })
    end if
    items.Push({ id: "ask", label: L("Desconectar"), danger: true })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: Tracking_Name(service), subtitle: text, items: items, side: true }, "tracking", { service: service })
end sub

sub Tracking_Chosen(choice as string, data as dynamic)
    if type(data) <> "roAssociativeArray" then data = {}
    service = Str_Of(data.service)
    row = Str_Of(data.row)
    integ = St_Integrations()
    if choice = "sync"
        Tracking_SyncNow()
    else if choice = "how"
        Sheet_Open({ title: "Simkl", subtitle: L("Nuvio revisa Simkl como máximo cada 15 minutos, así que un cambio hecho en otra app puede tardar ese tiempo en verse. Lo que cambias en Nuvio se envía enseguida. Usa Sincronizar ahora para revisar antes."), items: [{ id: "back", label: L("Volver") }], side: true }, "tracking", { service: service })
        return
    else if choice = "ask"
        name = Tracking_Name(service)
        items = [{ id: "back", label: L("Cancelar") }, { id: "drop", label: L("Desconectar"), danger: true }]
        Sheet_Open({ title: L("¿Desconectar {p}?").Replace("{p}", name), subtitle: L("Este perfil dejará de enviar y recibir datos de {p}. Tu historial en {p} se conserva.").Replace("{p}", name), items: items, focus: 0, side: true }, "tracking", { service: service })
        return
    else if choice = "back" and service <> ""
        user = Str_Of(integ.simklUser)
        if service = "trakt" then user = Str_Of(integ.traktUser)
        if service = "mdblist" then user = Str_Of(integ.mdbUser)
        Tracking_Connected(service, user)
        return
    else if choice = "drop"
        Tracking_Disconnect(service)
    else if row = "mdbLists" and choice <> ""
        TrackSet_ToggleList(choice, integ)
        lists = TrackSet_MdbLists()
        at = 0
        for i = 0 to lists.Count() - 1
            if Str_Of(lists[i].id) = choice then at = i
        end for
        TrackSet_Open(row, integ, at)
        return
    else if row <> "" and choice <> ""
        integ[row] = choice.ToInt()
        St_SaveIntegrations(integ)
        refreshSettings()
        if row = "traktWindow" then Tracking_SyncNow()
    end if
    focusCurrent()
end sub

sub TrackSet_ToggleList(id as string, integ as object)
    hidden = TrackSet_Hidden(integ)
    if hidden.DoesExist(id) then hidden.Delete(id) else hidden[id] = true
    integ["mdbHidden"] = hidden.Keys()
    St_SaveIntegrations(integ)
    refreshSettings()
    Progress_Soon()
end sub

sub Tracking_Disconnect(service as string)
    integ = St_Integrations()
    if service = "trakt"
        integ["traktToken"] = ""
        integ["traktRefresh"] = ""
        integ["traktExpires"] = 0
        integ["traktUser"] = ""
    else if service = "simkl"
        integ["simklToken"] = ""
        integ["simklRefresh"] = ""
        integ["simklExpires"] = 0
        integ["simklUser"] = ""
    else if service = "mdblist"
        integ["mdbAccess"] = ""
        integ["mdbRefresh"] = ""
        integ["mdbExpires"] = 0
        integ["mdbUser"] = ""
        if integ.mdbKey = "" then integ["mdbEnabled"] = false
        m.metaCache = {}
    end if
    St_SaveIntegrations(integ)
    refreshSettings()
end sub

sub Tracking_SyncNow()
    if m.trackSync <> invalid then return
    m.trackSync = CreateObject("roSGNode", "AccountTask")
    m.trackSync.mode = "trackSync"
    m.trackSync.observeField("result", "onTrackSynced")
    m.trackSync.control = "RUN"
    Toast_Show(L("Sincronizando..."))
end sub

sub onTrackSynced(event as object)
    m.lastAct = "onTrackSynced"
    r = event.getData()
    m.trackSync = invalid
    integ = St_Integrations()
    if Track_Pick(integ, "cw") = "nuvio" and Track_Pick(integ, "lib") = "local"
        Toast_Show(L("Elige este servicio en Fuentes para ver sus listas y tu progreso."))
    else if Bool_Of(r.ok, false)
        m.watchedCache = invalid
        refreshContinueRow()
        refreshSettings()
        if m.page = "library" then buildLibrary()
        Toast_Show(L("Sincronizado"))
    else
        Toast_Show(L("No se pudo sincronizar. Inténtalo de nuevo."))
    end if
end sub
