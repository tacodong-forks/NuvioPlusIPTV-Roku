sub Person_Init()
    m.personScreen = m.top.findNode("personScreen")
    m.personRows = m.personScreen.findNode("personCredits")
    m.personHero = m.personScreen.findNode("personHero")
    m.personFilters = m.personScreen.findNode("personFilters")
    m.personScreen.observeField("event", "onPersonControl")
    m.personHero.observeField("event", "onPersonControl")
    m.personFilters.observeField("event", "onPersonControl")
    m.personRows.observeField("rowItemFocused", "onPersonFocus")
    m.personRows.observeField("rowItemSelected", "onPersonCredit")
    m.personStack = []
end sub

sub Person_Open(person as object, castIndex as integer)
    if m.personStack.Count() >= 3 then m.personStack.Shift()
    origin = { ctx: m.ctx, data: m.details.data, extra: m.details.extra, status: m.details.status, trailer: m.details.trailer, view: m.details.callFunc("Det_SavePersonReturn", castIndex) }
    closeDetails(false, true)
    m.ctx = {}
    m.personStack.Push({ person: person, origin: origin, filter: "all", page: 0, focus: [0,0] })
    m.personScreen.visible = true
    Person_Load()
end sub

sub Person_Load()
    state = m.personStack.Peek()
    state.result = invalid
    if Key_Tmdb(St_Integrations()) = ""
        state.result = { noKey: true }
        Person_Render()
        Person_ControlsFocus()
        return
    end if
    Person_Render()
    Person_ControlsFocus()
    task = CreateObject("roSGNode", "MetaTask")
    m.personTask = task
    task.person = state.person
    task.observeField("personResult", "onPersonResult")
    task.control = "RUN"
end sub

sub onPersonResult(event as object)
    if m.personTask = invalid or not event.getRoSGNode().isSameNode(m.personTask) then return
    m.personTask = invalid
    if not m.personScreen.visible then return
    m.personStack.Peek().result = event.getData()
    Person_Render()
    Person_ControlsFocus()
end sub

sub Person_Render()
    state = m.personStack.Peek()
    r = state.result
    name = Str_Of(state.person.name)
    photo = Str_Of(state.person.photo)
    bio = ""
    life = ""
    status = L("Cargando...")
    hero = []
    filters = []
    root = CreateObject("roSGNode", "ContentNode")
    if r <> invalid
        if r.noKey = true
            status = L("Para ver sus películas y series necesitas TMDB activado.")
        else if r.failed = true
            status = L("No se pudo conectar")
            hero.Push({ id: "retry", label: L("Reintentar"), w: 240 })
        else
            status = ""
            if r.name <> "" then name = r.name
            if r.photo <> "" then photo = r.photo
            if r.born <> "" then life = Fmt_Date(r.born)
            if r.died <> "" then life = life + "  —  " + Fmt_Date(r.died)
            ' Names in letters the Roku can't write leave an empty start: "( , Name"
            bio = CreateObject("roRegex", "\(\s*[,;]\s*", "").ReplaceAll(r.bio, "(")
            if Len(bio) > 240
                bio = Left(Str_OneLine(bio), 240).Trim() + "…"
                hero.Push({ id: "bio", label: L("Leer más"), w: 240 })
            end if
            if r.hasMovies and r.hasSeries
                for each mode in [["all", L("Todos")], ["movie", TypePlural("movie")], ["series", TypePlural("series")]]
                    filters.Push({ id: mode[0], label: mode[1], on: mode[0] = state.filter, w: 212 })
                end for
            end if
            state.credits = []
            seen = {}
            for each credit in r.credits
                if (state.filter = "all" or credit.kind = state.filter) and not seen.DoesExist(credit.id)
                    state.credits.Push(credit)
                    seen[credit.id] = true
                end if
            end for
            start = state.page * 48
            finish = start + 47
            if finish >= state.credits.Count() then finish = state.credits.Count() - 1
            if start <= finish
                row = root.createChild("ContentNode")
                for i = start to finish
                    credit = state.credits[i]
                    Content_Item(row, { title: credit.name, poster: credit.poster, metaId: credit.id, kind: credit.kind })
                end for
            else
                status = L("No hay elementos para mostrar")
            end if
            if start > 0 then filters.Push({ id: "prev", label: L("Volver"), w: 210 })
            if finish + 1 < state.credits.Count() then filters.Push({ id: "next", label: L("Siguiente"), w: 210 })
        end if
    end if
    m.personScreen.findNode("portrait").uri = photo
    Cjk_Text(m.personScreen.findNode("personName"), name)
    Cjk_Text(m.personScreen.findNode("life"), life)
    Cjk_Text(m.personScreen.findNode("bio"), bio)
    Cjk_Text(m.personScreen.findNode("filmography"), L("Filmografía"))
    Cjk_Text(m.personScreen.findNode("personStatus"), status)
    m.personHero.cursor = 0
    if m.personFilters.cursor >= filters.Count() then m.personFilters.cursor = 0
    m.personHero.buttons = hero
    m.personFilters.buttons = filters
    m.personRows.content = root
    m.personRows.visible = root.getChildCount() > 0
    if m.personRows.visible then m.personRows.jumpToRowItem = state.focus
    Person_CreditLabel(state.focus)
end sub

sub Person_ControlsFocus()
    if m.personRows.visible
        m.personRows.setFocus(true)
    else if m.personHero.buttons.Count() > 0
        m.personHero.setFocus(true)
    else if m.personFilters.buttons.Count() > 0
        m.personFilters.setFocus(true)
    else
        m.personScreen.setFocus(true)
    end if
end sub

sub onPersonControl(event as object)
    if not m.personScreen.visible then return
    choice = event.getData()
    state = m.personStack.Peek()
    if choice = "back"
        Person_Back()
    else if choice = "menu"
        focusNav()
    else if choice = "retry"
        Person_Load()
    else if choice = "bio"
        Person_Bio(0)
    else if choice = "aboveCredits" or (choice = "down" and event.getRoSGNode().isSameNode(m.personHero))
        if m.personFilters.buttons.Count() > 0
            m.personFilters.setFocus(true)
        else if choice = "aboveCredits" and m.personHero.buttons.Count() > 0
            m.personHero.setFocus(true)
        else if m.personRows.visible
            m.personRows.setFocus(true)
        end if
    else if choice = "up" and m.personHero.buttons.Count() > 0
        m.personHero.setFocus(true)
    else if choice = "down" and m.personRows.visible
        m.personRows.setFocus(true)
    else if choice = "all" or choice = "movie" or choice = "series" or choice = "next" or choice = "prev"
        if choice = "next"
            state.page++
        else if choice = "prev"
            state.page--
        else
            state.filter = choice
            state.page = 0
        end if
        state.focus = [0,0]
        Person_Render()
        if choice = "next" or choice = "prev"
            m.personRows.setFocus(true)
        end if
    end if
end sub

sub Person_CreditLabel(at as object)
    item = getRowItem(m.personRows, at)
    name = ""
    if item <> invalid then name = item.title
    Cjk_Text(m.personScreen.findNode("creditName"), name)
end sub

sub onPersonFocus(event as object)
    if m.personScreen.visible and m.personRows.isInFocusChain()
        m.personStack.Peek().focus = event.getData()
        Person_CreditLabel(event.getData())
    end if
end sub

sub onPersonCredit(event as object)
    if not m.personScreen.visible then return
    at = event.getData()
    item = getRowItem(m.personRows, at)
    if item = invalid then return
    state = m.personStack.Peek()
    state.focus = at
    state.inCredit = true
    m.personScreen.visible = false
    Related_Title(state.credits[state.page * 48 + at[1]], true)
end sub

function Person_CreditBack() as boolean
    if m.personStack.Count() = 0 then return false
    state = m.personStack.Peek()
    if state.inCredit <> true then return false
    state.inCredit = false
    if m.streamsOpen then closeStreams(false)
    closeDetails(false, true)
    m.ctx = {}
    m.personScreen.visible = true
    Person_Render()
    m.personRows.setFocus(true)
    return true
end function

sub Person_StopTask()
    if m.personTask <> invalid
        m.personTask.unobserveField("personResult")
        m.personTask.control = "STOP"
        m.personTask = invalid
    end if
end sub

sub Person_Leave()
    if m.personStack.Count() = 0 then return
    Person_StopTask()
    m.personStack.Clear()
    m.personScreen.visible = false
    m.personRows.content = invalid
    if m.sheetHandler = "personBio"
        m.sheetHandler = ""
        m.sheet.visible = false
    end if
end sub

sub Person_Back()
    Person_StopTask()
    origin = m.personStack.Pop().origin
    m.personScreen.visible = false
    m.personRows.content = invalid
    m.ctx = origin.ctx
    m.detailsOpen = true
    m.details.data = origin.data
    origin.extra.keep = true
    m.details.extra = origin.extra
    m.details.status = origin.status
    renderDetailButtons()
    m.details.trailer = origin.trailer
    m.details.visible = true
    m.details.callFunc("Det_RestorePersonReturn", origin.view)
    if m.ctx.trailer = invalid and m.ctx.meta <> invalid then startTrailerLookup(m.ctx.meta)
    focusCurrent()
end sub

sub Person_Bio(page as integer)
    state = m.personStack.Peek()
    pages = state.result.bioPages
    if page < 0 or page >= pages.Count() then return
    items = []
    if page + 1 < pages.Count() then items.Push({ id: "next", label: L("Siguiente") })
    if page > 0 then items.Push({ id: "prev", label: L("Volver") })
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: state.result.name, subtitle: pages[page], items: items, width: 1460 }, "personBio", page)
end sub
