' NuTube's and Music's search: the keyboard at the left, and at the right the last searches
' or, while typing, what YouTube suggests.
sub init()
    for each id in ["title", "holder", "buttons", "panel", "wait"]
        m[id] = m.top.findNode(id)
    end for
    m.title.font.size = 38
    ' This one also takes the remote's microphone.
    m.kb = CreateObject("roSGNode", "DynamicMiniKeyboard")
    if m.kb <> invalid then m.kb.domain = "generic"
    if m.kb = invalid then m.kb = CreateObject("roSGNode", "MiniKeyboard")
    if m.kb.hasField("textEditBox") and m.kb.textEditBox <> invalid then m.kb.textEditBox.maxTextLength = 100
    m.holder.appendChild(m.kb)
    m.go = Mui_Button(m.buttons, "pkg:/images/ic_search.png", L("Buscar"), 72)
    m.clear = Mui_Button(m.buttons, "pkg:/images/ic_backspace.png", L("Borrar búsqueda"), 72)
    m.zone = "keys"
    m.items = []
    m.asked = ""
    m.kb.observeField("text", "onText")
    m.wait.observeField("fire", "onWait")
    m.panel.observeField("event", "onPanel")
end sub

function NuF_Do(c as object) as dynamic
    if c.act = "open"
        m.music = c.music = true
        m.localFilter = c.localFilter = true
        m.title.text = L("Buscar en YouTube")
        if m.music then m.title.text = L("Buscar en YouTube Music")
        if m.localFilter then m.title.text = L("Buscar en esta lista")
        m.zone = "keys"
        m.asked = ""
        ' From a page of results, its words are there to be changed.
        m.kb.text = Str_Of(c.query)
        if m.kb.hasField("textEditBox") and m.kb.textEditBox <> invalid then m.kb.textEditBox.cursorPosition = Len(m.kb.text)
        NuF_Recent()
        m.top.visible = true
        NuF_Focus()
        if m.kb.text <> "" then onText()
    else if c.act = "stop"
        if m.top.visible then NuF_Close()
    else if c.act = "focus"
        NuF_Focus()
    end if
    return invalid
end function

sub NuF_Close()
    m.wait.control = "stop"
    if m.task <> invalid then m.task.control = "STOP"
    m.task = invalid
    m.panel.callFunc("NuL_Do", { act: "release" })
    m.top.visible = false
end sub

sub NuF_Focus()
    if m.zone = "list" and m.items.Count() = 0 then m.zone = "keys"
    r = m.holder.boundingRect()
    m.buttons.translation = [160, Int(r.y + r.height) + 24]
    clear = not m.music and Str_Of(m.kb.text).Trim() <> ""
    if not clear and m.zone = "clear" then m.zone = "go"
    w = Mui_PaintButton(m.go, false, m.zone = "go", true)
    m.clear.g.visible = clear
    if clear
        m.clear.g.translation = [w + 22, 0]
        Mui_PaintButton(m.clear, false, m.zone = "clear")
    end if
    m.panel.callFunc("NuL_Do", { act: "quiet", on: m.zone <> "list" })
    if m.zone = "list"
        m.panel.setFocus(true)
    else if m.zone = "go" or m.zone = "clear"
        ' Its own node: the keyboard would keep the keys if this screen took the focus.
        m.buttons.setFocus(true)
    else
        m.kb.setFocus(true)
    end if
end sub

sub NuF_Show(title as string, empty as string)
    m.panel.callFunc("NuL_Do", { act: "open", w: 1120, title: title, items: m.items, empty: empty })
end sub

sub NuF_Recent()
    m.items = []
    if m.localFilter
        NuF_Show(L("Buscar en esta lista"), "")
        return
    end if
    if m.music then list = MuSt_List("Searches") else list = NuSt_List("Searches")
    for each q in list
        if IsStr(q) then m.items.Push({ id: "q:" + q, t: q })
    end for
    if m.items.Count() > 0 then m.items.Push({ id: "clear", t: L("Borrar búsquedas recientes") })
    NuF_Show(L("Búsquedas recientes"), L("Escribe para ver sugerencias."))
end sub

sub onText()
    m.global.setField("uiAct", "NuTubeFind.onText")
    if m.global.hasField("activity") then m.global.activity = true
    m.wait.control = "stop"
    ' Its answer will not be used, so the same words may be asked again.
    if m.task <> invalid then m.asked = ""
    m.task = invalid
    if not m.top.visible or m.localFilter then return
    if Str_Of(m.kb.text).Trim() = ""
        m.asked = ""
        NuF_Recent()
        NuF_Focus()
        return
    end if
    m.wait.control = "start"
end sub

sub onWait()
    m.global.setField("uiAct", "NuTubeFind.onWait")
    q = Str_Of(m.kb.text).Trim()
    if q = "" or q = m.asked then return
    m.asked = q
    name = "NuTubeTask"
    if m.music then name = "MusicTask"
    m.task = CreateObject("roSGNode", name)
    m.task.params = { kind: "suggest", query: q }
    m.task.observeField("result", "onSuggested")
    m.task.control = "RUN"
end sub

sub onSuggested(event as object)
    m.global.setField("uiAct", "NuTubeFind.onSuggested")
    if m.task = invalid or not event.getRoSGNode().isSameNode(m.task) then return
    m.task = invalid
    ' Chosen from the list meanwhile, so it stays as it is.
    if m.zone = "list" then m.asked = ""
    if not m.top.visible or m.zone = "list" then return
    m.items = []
    for each q in event.getData().items
        m.items.Push({ id: "q:" + q, t: q })
    end for
    NuF_Show(L("Sugerencias"), L("Sin sugerencias."))
    NuF_Focus()
end sub

sub NuF_Search(text as string)
    if text.Trim() = "" and not m.localFilter then return
    NuF_Close()
    m.top.event = { act: "search", query: text.Trim() }
end sub

sub onPanel(event as object)
    m.global.setField("uiAct", "NuTubeFind.onPanel")
    ev = event.getData()
    if ev.act = "pick"
        if ev.id = "clear"
            if m.music then MuSt_SaveList("Searches", []) else NuSt_SaveList("Searches", [])
            NuF_Recent()
            m.zone = "keys"
            NuF_Focus()
        else
            NuF_Search(Mid(ev.id, 3))
        end if
    else if ev.act = "left" or ev.act = "back"
        m.zone = "keys"
        NuF_Focus()
        ' What was typed last may not have been answered yet.
        if Str_Of(m.kb.text).Trim() <> m.asked then onText()
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "NuTubeFind.onKeyEvent")
    if not press then return true
    if m.global.hasField("activity") then m.global.activity = true
    if key = "back"
        NuF_Close()
        m.top.event = { act: "close" }
    else if key = "play" or key = "enter" or (key = "OK" and m.zone = "go")
        NuF_Search(Str_Of(m.kb.text))
    else if key = "OK" and m.zone = "clear"
        m.kb.text = ""
        m.zone = "keys"
        NuF_Focus()
    else if key = "right"
        if m.zone = "go" and m.clear.g.visible
            m.zone = "clear"
        else if m.items.Count() > 0
            m.zone = "list"
        end if
        NuF_Focus()
    else if key = "left" and m.zone = "clear"
        m.zone = "go"
        NuF_Focus()
    else if key = "down"
        m.zone = "go"
        NuF_Focus()
    else if key = "up"
        m.zone = "keys"
        NuF_Focus()
    end if
    return true
end function
