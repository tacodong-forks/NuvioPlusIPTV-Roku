' The original-language settings, the globe on a title's page, and what the screens show.

sub OrigUi_Rows(rows as object)
    s = Orig_Settings()
    rows.Push(Set_Toggle("origTitles", L("Preferir títulos y sinopsis en el idioma original"), L("Para los títulos, las sinopsis y los episodios de TMDB. Roku no tiene letras para el japonés, el coreano, el chino, el árabe y otros alfabetos: en esos títulos solo cambia el logo."), s.on))
    if not s.on then return
    names = L("Todos los idiomas")
    if s.langs.Count() > 0
        list = []
        for each code in s.langs
            list.Push(OrigUi_LangName(code))
        end for
        names = list.Join(", ")
    end if
    rows.Push(Set_Row("origLangs", L("Idiomas originales"), L("Los títulos en otros idiomas siguen en el idioma de la metadata."), Set_Short(names, 40)))
    if s.back.Count() > 0 then rows.Push(Set_Row("origBack", L("Títulos cambiados con el globo"), L("Se muestran en el idioma de la metadata."), s.back.Count().ToStr()))
end sub

function OrigUi_LangName(code as string) as string
    if code = "zh" then return L("Chino y cantonés")
    return Set_TmdbName(code)
end function

function OrigUi_Row(row as string) as boolean
    if row = "origTitles"
        OrigUi_Save("origTitles", not Orig_Settings().on)
    else if row = "origLangs"
        OrigUi_OpenLangs(0)
    else if row = "origBack"
        Sheet_Open({ title: L("Títulos cambiados con el globo"), items: [{ id: "clear", label: L("Mostrarlos en su idioma original") }], style: "cards", width: 900 }, "origBack", invalid)
    else
        return false
    end if
    return true
end function

sub OrigUi_Save(pref as string, value as dynamic)
    St_SetPref(pref, value)
    m.metaCache = {}
    refreshSettings()
end sub

sub OrigUi_OpenLangs(focus as integer)
    picked = {}
    for each code in Orig_Settings().langs
        picked[code] = true
    end for
    items = [{ id: "all", label: L("Todos los idiomas"), checked: picked.Count() = 0 }]
    for each e in Orig_Choices()
        items.Push({ id: e.code, label: OrigUi_LangName(e.code) + "  ·  " + UCase(e.code), checked: picked.DoesExist(e.code) })
    end for
    Sheet_Open({ title: L("Idiomas originales"), subtitle: L("Elige uno o más. Atrás para terminar."), items: items, focus: focus, style: "cards", width: 900 }, "origLangs", invalid)
end sub

function OrigUi_Sheet(handler as string, choice as string) as boolean
    if handler = "origBack"
        if choice = "clear" then OrigUi_Save("origBack", [])
        focusCurrent()
        return true
    end if
    if handler <> "origLangs" then return false
    if choice = ""
        focusCurrent()
        return true
    end if
    list = []
    focus = 0
    if choice <> "all"
        found = false
        for each code in Orig_Settings().langs
            if code = choice then found = true else list.Push(code)
        end for
        if not found then list.Push(choice)
        choices = Orig_Choices()
        for i = 0 to choices.Count() - 1
            if choices[i].code = choice then focus = i + 1
        end for
    end if
    OrigUi_Save("origLangs", Orig_Codes(list).Join(", "))
    OrigUi_OpenLangs(focus)
    return true
end function

' ---- The globe on a title's page

' "" when the option doesn't apply to the open title.
function OrigUi_Key() as string
    if m.ctx = invalid or type(m.ctx.meta) <> "roAssociativeArray" then return ""
    return Str_Of(m.ctx.meta.origKey)
end function

function OrigUi_SwitchedBack(key as string, back as object) as boolean
    for each k in back
        if k = key then return true
    end for
    return false
end function

sub OrigUi_Button(buttons as object)
    key = OrigUi_Key()
    s = Orig_Settings()
    if key = "" or not s.on then return
    if OrigUi_SwitchedBack(key, s.back)
        buttons.Push({ id: "origlang", icon: "pkg:/images/ic_globe.png", label: L("Mostrar en el idioma original") })
    else
        buttons.Push({ id: "origlang", icon: "pkg:/images/ic_globe.png", label: L("Mostrar en el idioma de la metadata"), on: true })
    end if
end sub

function OrigUi_Action(action as string) as boolean
    if action <> "origlang" then return false
    key = OrigUi_Key()
    if key = "" then return true
    back = Orig_Settings().back
    list = []
    for each k in back
        if k <> key then list.Push(k)
    end for
    if list.Count() = back.Count() then list.Push(key)
    St_SetPref("origBack", list)
    ' The same title can be saved under more than one id.
    stale = []
    for each id in m.metaCache
        if type(m.metaCache[id]) = "roAssociativeArray" and Str_Of(m.metaCache[id].origKey) = key then stale.Push(id)
    end for
    for each id in stale
        m.metaCache.Delete(id)
    end for
    m.details.status = L("Cargando información...")
    renderDetailButtons()
    m.metaTask = CreateObject("roSGNode", "MetaTask")
    m.metaTask.manifests = m.manifests
    m.metaTask.kind = m.ctx.kind
    m.metaTask.metaId = m.ctx.metaId
    m.metaTask.withComments = true
    m.metaTask.observeField("meta", "onOrigMeta")
    m.metaTask.observeField("comments", "onDetailsComments")
    m.metaTask.control = "RUN"
    return true
end function

sub onOrigMeta(event as object)
    m.lastAct = "onOrigMeta"
    task = event.getRoSGNode()
    if m.metaTask = invalid or not task.isSameNode(m.metaTask) then return
    meta = task.meta
    if type(meta) <> "roAssociativeArray" or Str_Of(meta.origKey) = ""
        ' TMDB didn't answer: keep the page as it is.
        m.metaTask = invalid
        m.details.status = L("No se pudieron cargar los detalles. Presiona OK para reintentar.")
        return
    end if
    onDetailsMeta(event)
    if Bool_Of(meta.origHidden, false) then m.details.status = L("Tu Roku no tiene letras para este idioma. El texto que falta sigue en el idioma de la metadata.")
end sub

' ---- What the screens show

' For the title's page, the sources and the player. The saved title doesn't change: finding streams uses it.
function OrigUi_Title() as string
    if type(m.ctx.meta) = "roAssociativeArray" and Str_Of(m.ctx.meta.origTitle) <> "" then return m.ctx.meta.origTitle
    return m.ctx.title
end function

' The big picture on Home and the top of a title's page.
function OrigUi_Hero(d as object, meta as dynamic) as object
    if type(meta) <> "roAssociativeArray" or not Bool_Of(meta.origOn, false) then return d
    if Str_Of(meta.origTitle) <> "" then d.title = meta.origTitle
    if Bool_Of(meta.origText, false) then d.description = Str_OneLine(meta.description)
    if Bool_Of(meta.origLogo, false) then d.logo = Img_Sized(Str_Of(meta.logo), "w500")
    return d
end function

' False for a title that was still loading when the settings changed.
function OrigUi_Fresh(meta as object) as boolean
    return meta.origTag = invalid or meta.origTag = Orig_Settings().tag
end function
