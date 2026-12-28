' Original-language titles in the main scene: settings and the title page's button.

sub Ol_Rows(rows as object)
    rows.Push(Set_Toggle("origLang", L("Títulos en su idioma original"), L("Usa el idioma original en títulos, sinopsis, episodios y logos. Si el Roku no puede escribir ese alfabeto, solo cambia el logo."), Ol_On()))
    if not Ol_On() then return
    names = []
    for each code in Ol_Languages()
        names.Push(Ol_Name(code))
    end for
    value = L("Todos los idiomas")
    if names.Count() > 0 then value = Set_Short(names.Join(", "), 26)
    rows.Push(Set_Row("origLangs", L("Idiomas originales"), L("En qué idiomas originales se aplica."), value))
end sub

function Ol_Name(code as string) as string
    if code = "zh" then return "Chinese and Cantonese"
    name = Lang_CatalogName(code)
    if name = "" then return code
    return name
end function

function Ol_Row(row as string) as boolean
    if row = "origLang"
        St_SetPref("tmdbOriginal", not Ol_On())
        m.metaCache = {}
        refreshSettings()
        return true
    else if row = "origLangs"
        Ol_Picker(0)
        return true
    end if
    return false
end function

sub Ol_Picker(focus as integer)
    picked = {}
    for each code in Ol_Codes(Str_Of(St_Pref("tmdbOriginalOnly")))
        picked[code] = true
    end for
    items = [{ id: "all", label: L("Todos los idiomas"), checked: picked.Count() = 0 }]
    for each e in Lang_Catalog()
        code = LCase(e.code)
        if Instr(1, code, "-") = 0
            items.Push({ id: code, label: Ol_Name(code), checked: picked.DoesExist(code) })
            picked.Delete(code)
        end if
    end for
    ' One chosen on another device that this app doesn't list.
    for each code in picked
        items.Push({ id: code, label: Ol_Name(code), checked: true })
    end for
    ids = []
    for each it in items
        ids.Push(it.id)
    end for
    items.Push({ id: "close", label: L("Listo") })
    Sheet_Open({ title: L("Idiomas originales"), items: items, focus: focus }, "origLangs", ids)
end sub

function Ol_Sheet(handler as string, choice as string, data as dynamic) as boolean
    if handler <> "origLangs" then return false
    for i = 0 to data.Count() - 1
        if data[i] = choice
            list = []
            if choice <> "all" then list = Ol_Flip(Ol_Codes(Str_Of(St_Pref("tmdbOriginalOnly"))), choice)
            St_SetPref("tmdbOriginalOnly", Ol_Codes(list.Join(",")).Join(", "))
            m.metaCache = {}
            Ol_Picker(i)
            return true
        end if
    end for
    refreshSettings()
    focusCurrent()
    return true
end function

function Ol_Shown(meta as dynamic) as boolean
    return meta <> invalid and Bool_Of(meta.origOn, false)
end function

sub Ol_Button(buttons as object)
    if m.ctx.meta = invalid or Str_Of(m.ctx.meta.origKey) = "" then return
    text = L("Ver en idioma original")
    if Ol_Shown(m.ctx.meta) then text = L("Ver en tu idioma")
    buttons.Push({ id: "origLang", icon: "pkg:/images/ic_globe.png", label: text })
end sub

' Switches only this title, and loads it again.
sub Ol_Toggle()
    if m.metaTask <> invalid then return
    key = Str_Of(m.ctx.meta.origKey)
    St_SetPref("tmdbOriginalOff", Ol_Flip(Ol_List(Str_Of(St_Pref("tmdbOriginalOff"))), key).Join(", "))
    m.metaCache.Delete(m.ctx.metaId)
    m.details.status = L("Cargando información...")
    m.metaTask = CreateObject("roSGNode", "MetaTask")
    m.metaTask.manifests = m.manifests
    m.metaTask.kind = m.ctx.kind
    m.metaTask.metaId = m.ctx.metaId
    m.metaTask.withComments = true
    m.metaTask.observeField("meta", "onDetailsMeta")
    m.metaTask.observeField("comments", "onDetailsComments")
    m.metaTask.control = "RUN"
end sub
