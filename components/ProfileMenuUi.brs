function Prof_MenuSection() as object
    return { id: "menuFeatures", label: L("Menú y funciones"), rows: [Set_Row("profMenu", L("Orden y visibilidad del menú"), "", ""), Set_Toggle("profMenuLine", L("Línea sobre TV en vivo"), "", St_Prefs().menuLine <> false), Set_Toggle("profNuTube", "NuTube", "", NuTube_On()), Set_Toggle("profMusic", L("Música"), "", Music_On())] }
end function

function Prof_MenuEvent(row as string) as boolean
    if row = "profMenu"
        Prof_MenuOpen()
    else if row = "profMenuLine"
        Prof_MenuSave("menuLine", St_Prefs().menuLine = false)
        Prof_MenuApply()
        refreshSettings()
    else if row = "profNuTube"
        NuSt_SetPref("on", not NuTube_On())
        NuTube_Apply()
        refreshSettings()
    else if row = "profMusic"
        MuSt_SetPref("on", not Music_On())
        Music_Apply()
        refreshSettings()
    else
        return false
    end if
    return true
end function

sub Prof_MenuApply()
    p = St_Prefs()
    cfg = { order: Prof_MenuSorted(p.menuOrder), hidden: p.menuHidden, line: p.menuLine <> false }
    if m.nav.menuConfig = invalid or FormatJson(m.nav.menuConfig) <> FormatJson(cfg) then m.nav.menuConfig = cfg
end sub

function Prof_MenuLabels() as object
    return { home: L("Inicio"), discover: L("Descubrir"), search: L("Buscar"), library: L("Biblioteca"), calendar: L("Calendario"), live: L("TV en vivo"), sports: L("Deportes"), vod: L("Bajo demanda"), nutube: "NuTube", music: L("Música") }
end function

sub Prof_MenuOpen(selected = "" as string)
    p = St_Prefs()
    hidden = p.menuHidden
    if type(hidden) <> "roAssociativeArray" then hidden = {}
    items = []
    labels = Prof_MenuLabels()
    for each id in Prof_MenuSorted(p.menuOrder)
        item = { id: id, label: labels[id], checked: hidden[id] <> true }
        ' Discover has its own setting, in Layout.
        if id = "discover" and m.nav.discover <> true
            item.checked = false
            item.badge = L("En Buscar")
        end if
        items.Push(item)
    end for
    items.Push({ id: "reset", label: L("Restaurar el orden habitual") })
    focus = Prof_MenuIndex(Prof_MenuSorted(p.menuOrder), selected)
    Sheet_Open({ title: L("Orden y visibilidad del menú"), items: items, side: true, focus: focus }, "profMenu", {})
end sub

function Prof_MenuChosen(handler as string, choice as string, data as dynamic) as boolean
    if handler = "profMenu"
        if choice = "reset"
            Prof_MenuSave("menuOrder", Prof_MenuOrder())
            Prof_MenuApply()
            Prof_MenuOpen()
        else
            order = Prof_MenuSorted(St_Prefs().menuOrder)
            index = Prof_MenuIndex(order, choice)
            if index < 0 then return true
            items = []
            if choice <> "home" then items.Push({ id: "toggle", label: L("Mostrar u ocultar en el menú") })
            if index > 0 then items.Push({ id: "up", label: L("Mover arriba") })
            if index < order.Count() - 1 then items.Push({ id: "down", label: L("Mover abajo") })
            labels = Prof_MenuLabels()
            Sheet_Open({ title: labels[choice], items: items, side: true }, "profMenuItem", { id: choice })
        end if
        return true
    end if
    if handler <> "profMenuItem" then return false
    p = St_Prefs()
    if choice = "toggle" and data.id <> "home"
        hidden = p.menuHidden
        if type(hidden) <> "roAssociativeArray" then hidden = {}
        hidden[data.id] = hidden[data.id] <> true
        Prof_MenuSave("menuHidden", hidden)
    else if choice = "up" or choice = "down"
        order = Prof_MenuSorted(p.menuOrder)
        delta = 1
        if choice = "up" then delta = -1
        if Prof_MenuMove(order, data.id, delta) then Prof_MenuSave("menuOrder", order)
    end if
    Prof_MenuApply()
    Prof_MenuOpen(data.id)
    return true
end function

sub Prof_MenuSave(key as string, value as dynamic)
    prefs = St_Prefs()
    prefs[key] = value
    St_SavePrefs(prefs)
end sub
