sub Person_Load(person as object)
    Person_Cancel()
    task = CreateObject("roSGNode", "MetaTask")
    m.personTask = task
    task.person = person
    task.observeField("personResult", "onPersonResult")
    Sheet_Open({ title: person.name, photo: Str_Of(person.photo), subtitle: L("Cargando..."), items: [{ id: "close", label: L("Cancelar") }], width: 1460 }, "person", { person: person })
    task.control = "RUN"
end sub

sub Person_Cancel()
    if m.personTask = invalid then return
    m.personTask.unobserveField("personResult")
    m.personTask.control = "STOP"
    m.personTask = invalid
end sub

sub onPersonResult(event as object)
    if m.personTask = invalid or not event.getRoSGNode().isSameNode(m.personTask) then return
    m.personTask = invalid
    if m.sheetHandler <> "person" or not m.sheet.visible then return
    state = m.sheetData
    state.result = event.getData()
    state.filter = "all"
    state.bioPage = 0
    Person_Show(state)
end sub

sub Person_Show(state as object)
    r = state.result
    name = state.person.name
    photo = Str_Of(state.person.photo)
    subtitle = ""
    items = []
    if r.failed = true
        subtitle = L("No se pudo conectar")
        items.Push({ id: "retry", label: L("Reintentar") })
    else
        if r.name <> "" then name = r.name
        if r.photo <> "" then photo = r.photo
        subtitle = Mid(r.bio, state.bioPage * 480 + 1, 480).Trim()
        if Len(r.bio) > (state.bioPage + 1) * 480 then items.Push({ id: "bioNext", label: L("Siguiente") })
        if state.bioPage > 0 then items.Push({ id: "bioPrev", label: L("Volver") })
        for each filter in [["all", L("Todos")], ["movie", TypePlural("movie")], ["series", TypePlural("series")]]
            items.Push({ id: "filter:" + filter[0], label: filter[1], checked: filter[0] = state.filter })
        end for
        first = items.Count()
        for i = 0 to r.credits.Count() - 1
            credit = r.credits[i]
            if state.filter = "all" or state.filter = credit.kind then items.Push({ id: "credit:" + i.ToStr(), label: credit.name, badge: TypePlural(credit.kind) })
        end for
        if items.Count() = first then items.Push({ id: "empty", label: L("No hay elementos para mostrar") })
    end if
    items.Push({ id: "close", label: L("Cerrar") })
    Sheet_Open({ title: name, photo: photo, subtitle: subtitle, items: items, width: 1460 }, "person", state)
end sub

function Person_Choose(handler as string, choice as string, state as dynamic) as boolean
    if handler <> "person" then return false
    if choice = "retry"
        Person_Load(state.person)
    else if Left(choice, 7) = "filter:"
        state.filter = Mid(choice, 8)
        Person_Show(state)
    else if Left(choice, 7) = "credit:"
        Related_Title(state.result.credits[Mid(choice, 8).ToInt()])
    else if choice = "bioNext" or choice = "bioPrev"
        if choice = "bioNext" then state.bioPage++ else state.bioPage--
        Person_Show(state)
    else if choice = "empty"
        Person_Show(state)
    else
        Person_Cancel()
        focusCurrent()
    end if
    return true
end function
