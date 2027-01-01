sub Prof_WatchRows(rows as object, pr as object)
    rows.Push(Set_Toggle("liveSet:watchKeepLists", L("Mantener la lista abierta al cambiar de canal"), "", Bool_Of(pr.watchKeepLists, false)))
    if not App_Lite() then rows.Push(Set_Toggle("liveSet:watchHomeListings", L("Ocultar canales sin programación en Inicio"), "", Bool_Of(pr.watchHomeListings, false)))
    rows.Push(Set_Row("liveSet:watchBar", L("Fondo de los controles"), "", Prof_WatchBarName(Str_Of(pr.watchBar))))
    rows.Push(Set_Toggle("liveSet:watchCaptions", L("Subtítulos activados por defecto"), "", Bool_Of(pr.watchCaptions, false)))
    rows.Push(Set_Toggle("liveSet:watchCatchHls", L("Preferir HLS para programas anteriores"), "", Bool_Of(pr.watchCatchHls, true)))
    rows.Push(Set_Row("liveSet:watchClock", L("Mostrar reloj"), "", Prof_WatchClockName(Str_Of(pr.watchClock))))
    if pr.watchClock = "always"
        rows.Push(Set_Row("liveSet:watchClockPos", L("Posición del reloj"), "", Prof_WatchCornerName(Str_Of(pr.watchClockPos))))
        rows.Push(Set_Row("liveSet:watchClockSize", L("Tamaño del reloj"), "", Live_SizeName(Str_Of(pr.watchClockSize))))
        rows.Push(Set_Row("liveSet:watchClockOpacity", L("Opacidad del reloj"), "", ToInt(pr.watchClockOpacity, 70).ToStr() + "%"))
        rows.Push(Set_Toggle("liveSet:watchClockBg", L("Fondo del reloj"), "", Bool_Of(pr.watchClockBg, true)))
    end if
end sub

function Prof_WatchOption(name as string, pr as object) as boolean
    options = { watchBar: ["light", "normal", "dark"], watchClock: ["always", "controls", "never"], watchClockPos: ["tl", "tr", "bl", "br"], watchClockSize: ["compact", "normal", "large"], watchClockOpacity: [30, 50, 70, 100] }
    if not options.DoesExist(name) then return false
    Iptv_SetPref(name, Live_Cycle(options[name], pr[name]))
    return true
end function

function Prof_WatchClockName(value as string) as string
    if value = "always" then return L("Siempre")
    if value = "never" then return L("Nunca")
    return L("Con los controles")
end function

function Prof_WatchBarName(value as string) as string
    if value = "light" then return L("Claro")
    if value = "dark" then return L("Oscuro")
    return L("Normal")
end function

function Prof_WatchCornerName(value as string) as string
    if value = "tl" then return L("Arriba a la izquierda")
    if value = "bl" then return L("Abajo a la izquierda")
    if value = "br" then return L("Abajo a la derecha")
    return L("Arriba a la derecha")
end function

function Prof_HomeListings(items as dynamic, onlyListings as boolean) as object
    if type(items) <> "roArray" then return []
    if not onlyListings then return items
    out = []
    for each item in items
        if Str_Of(item.now).Trim() <> "" then out.Push(item)
    end for
    return out
end function
