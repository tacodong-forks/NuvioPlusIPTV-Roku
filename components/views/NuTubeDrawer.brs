' What the drawer of NuTube's player shows: lists to pick from (captions, audio,
' quality, how the chat looks), and what can be done about the video. Back goes up a
' level, then closes it.

sub NuK_Open(level as string, c as object)
    m.level = level
    m.waiting = false
    c.act = "open"
    m.panel.callFunc("NuL_Do", c)
    m.panel.visible = true
    if level = "chatstyle" then NuC_Paint()
    NuP_Release()
    NuP_Focus()
end sub

sub NuK_Close()
    if not m.panel.visible then return
    m.level = ""
    m.sheetFrom = ""
    m.waiting = false
    m.panel.visible = false
    NuC_Paint()
    NuP_StopTask("comments")
    NuP_StopTask("replies")
    NuP_Focus()
    if m.bar.visible then NuP_ShowBar()
end sub

function NuK_Where() as integer
    return ToInt(m.panel.callFunc("NuL_Do", { act: "where" }), 0)
end function

sub NuK_Rows(items as object)
    m.panel.callFunc("NuL_Do", { act: "rows", items: items })
end sub

' The row that is ticked, to start on it.
function NuK_Ticked(items as object) as integer
    for i = 0 to items.Count() - 1
        if items[i].on = true then return i
    end for
    return 0
end function

sub NuK_Choices(level as string, title as string, items as object, subtitle = "" as string)
    NuK_Open(level, { title: title, subtitle: subtitle, items: items, focus: NuK_Ticked(items), modern: true })
end sub

sub NuK_Settings()
    m.sheetFrom = ""
    NuK_Open("settings", { title: L("Ajustes"), items: NuK_SetItems(), focus: m.settingsAt, modern: true })
end sub

function NuK_SetItems() as object
    quality = ToInt(NuSt_Prefs().quality, 0)
    text = L("Automática")
    if quality > 0 then text = quality.ToStr() + "p"
    out = [{ id: "quality", t: L("Calidad"), v: text }]
    if not m.info.live and m.video.hasField("playbackSpeed")
        text = L("Normal")
        if NuSt_Speed() <> 100 then text = NuK_SpeedName(NuSt_Speed())
        out.Push({ id: "speed", t: L("Velocidad"), v: text })
    end if
    sounds = NuP_Sounds()
    if sounds.Count() > 1
        text = ""
        for each sound in sounds
            if sound.id = Str_Of(m.video.audioTrack) then text = Nu_Join([sound.name, sound.lang])
        end for
        out.Push({ id: "audio", t: L("Audio"), v: text })
    end if
    if not m.info.live
        if m.chapters.Count() > 0 then out.Push({ id: "chapters", t: L("Capítulos"), v: m.chapters.Count().ToStr() })
        out.Push({ id: "loop", t: L("Repetir"), on: m.looping })
    else if m.details <> invalid
        if m.details.chat <> "" then out.Push({ id: "chatstyle", t: L("Aspecto del chat") })
        if m.details.comments <> "" then out.Push({ id: "comments", t: L("Comentarios") })
    end if
    if m.key <> "" and Str_Of(m.item.menu) <> "" then out.Push({ id: "notinterested", t: L("No me interesa") })
    if Str_Of(m.item.c) <> "" then out.Push({ id: "block", t: L("Ocultar este canal") })
    out.Push({ id: "details", t: L("Detalles y comentarios") })
    return out
end function

sub NuK_PickSetting(id as string)
    m.settingsAt = NuK_Where()
    m.sheetFrom = "settings"
    if id = "quality"
        NuK_Quality()
    else if id = "speed"
        NuK_Speed()
    else if id = "audio"
        NuK_Audio()
    else if id = "chapters"
        NuK_Chapters()
    else if id = "chatstyle"
        if not m.chatOn then NuC_Toggle()
        NuK_Choices("chatstyle", L("Aspecto del chat"), NuK_ChatItems(), L("Los cambios se ven al momento"))
    else if id = "loop"
        m.looping = not m.looping
        NuK_Rows(NuK_SetItems())
    else if id = "details"
        NuK_Details()
    else if id = "block" or id = "notinterested"
        NuK_Close()
        if id = "block"
            m.top.event = { action: "block", item: m.item }
        else
            m.top.event = { action: "do", act: "notinterested", id: m.item.id, title: "", menu: m.item.menu }
        end if
    else
        NuK_PickDetail(id)
    end if
end sub

' ---- Lists to pick from ----

sub NuK_Captions()
    items = [{ id: "-1", t: L("Desactivados"), on: m.track_ < 0 }]
    ' The app's language and English come first.
    for turn = 0 to 2
        for i = 0 to m.info.captions.Count() - 1
            c = m.info.captions[i]
            base = LCase(c.lang).Split("-")[0]
            place = 2
            if base = "en" then place = 1
            if base = Lang_UiCode() then place = 0
            if place = turn then items.Push({ id: i.ToStr(), t: Str_Of(c.name), on: i = m.track_ })
        end for
    end for
    NuK_Choices("captions", L("Subtítulos"), items)
end sub

sub NuK_Audio()
    items = []
    for each s in NuP_Sounds()
        name = s.name
        if name = "" then name = s.lang
        items.Push({ id: s.id, t: name, on: s.id = Str_Of(m.video.audioTrack) })
    end for
    NuK_Choices("audio", L("Audio"), items)
end sub

sub NuK_Quality()
    now = ToInt(NuSt_Prefs().quality, 0)
    items = [{ id: "0", t: L("Automática"), on: now = 0 }]
    for each top in [2160, 1440, 1080, 720, 480, 360]
        ' What it doesn't have stays out, but not the one that's picked.
        if m.info.top = 0 or top <= m.info.top or top = now then items.Push({ id: top.ToStr(), t: top.ToStr() + "p", on: top = now })
    end for
    if not m.tried then items.Push({ id: "light", t: L("El video no se ve bien: probar otra versión"), on: false })
    NuK_Choices("quality", L("Calidad"), items)
end sub

function NuK_SpeedName(percent as integer) as string
    return (percent / 100).ToStr() + "×"
end function

sub NuK_Speed()
    items = []
    for each speed in [25, 50, 75, 100, 125, 150, 175, 200]
        text = NuK_SpeedName(speed)
        if speed = 100 then text = L("Normal")
        items.Push({ id: speed.ToStr(), t: text, on: speed = NuSt_Speed() })
    end for
    NuK_Choices("speed", L("Velocidad"), items)
end sub

function NuK_ChatNames() as object
    names = {
        place: [["top_start", L("Arriba a la izquierda")], ["top_center", L("Arriba en el centro")], ["top_end", L("Arriba a la derecha")], ["center_start", L("A la izquierda")], ["center", L("En el centro")], ["center_end", L("A la derecha")], ["bottom_start", L("Abajo a la izquierda")], ["bottom_center", L("Abajo en el centro")], ["bottom_end", L("Abajo a la derecha")]]
        size: [["small", L("Pequeño")], ["medium", L("Mediano")], ["large", L("Grande")]]
        color: [["FFFFFF", L("Blanco")], ["D0D0D0", L("Gris claro")], ["FFE066", L("Amarillo")], ["7FE3FF", L("Cian")], ["8CFF9E", L("Verde")], ["FF9B9B", L("Rojo")]]
        back: [[0, "0%"], [25, "25%"], [50, "50%"], [75, "75%"], [90, "90%"]]
    }
    names.name = [["9BB8FF", L("Azul claro")]]
    names.name.Append(names.color)
    return names
end function

function NuK_NameOf(list as object, value as dynamic) as string
    for each one in list
        if one[0] = value then return one[1]
    end for
    return ""
end function

function NuK_ChatItems() as object
    look = NuC_Look()
    names = NuK_ChatNames()
    return [
        { id: "place", t: L("Posición"), v: NuK_NameOf(names.place, look.place) },
        { id: "size", t: L("Tamaño"), v: NuK_NameOf(names.size, look.size) },
        { id: "text", t: L("Color del texto"), v: NuK_NameOf(names.color, look.text) },
        { id: "name", t: L("Color del nombre"), v: NuK_NameOf(names.name, look.name) },
        { id: "back", t: L("Fondo"), v: ToInt(look.back, 50).ToStr() + "%" },
        { id: "done", t: L("Listo") }
    ]
end function

sub NuK_ChatNext(id as string, by as integer)
    names = NuK_ChatNames()
    list = names[id]
    if list = invalid then list = names.color
    look = NuC_Look()
    at = -1
    for i = 0 to list.Count() - 1
        if list[i][0] = look[id] then at = i
    end for
    if at < 0 and by < 0 then at = 0
    n = list.Count()
    look[id] = list[(at + by + n) mod n][0]
    NuSt_SetPref("chat", look)
    NuK_Rows(NuK_ChatItems())
    NuC_Paint()
end sub

' ---- About the video ----

sub NuK_AskMine()
    if m.key <> "" and m.mine = invalid
        m.mine = ""
        NuP_Ask("do", { kind: "do", act: "mine", id: m.item.id, pid: m.pid, key: m.key })
    end if
end sub

sub NuK_Details(focus = "" as string)
    if m.info = invalid then return
    NuK_AskMine()
    who = Str_Of(m.item.c)
    subs = ""
    title = m.item.t
    if m.details <> invalid
        subs = m.details.subs
        if m.details.t <> "" then title = m.details.t
        if m.details.c <> "" then who = m.details.c
    end if
    note = ""
    if m.key = "" then note = L("Inicia sesión en la página de NuTube para valorar o guardar.")
    items = NuK_DetailItems()
    at = 0
    for i = 0 to items.Count() - 1
        if items[i].id = focus then at = i
    end for
    NuK_Open("details", { title: title, subtitle: Nu_Join([who, subs]), items: items, focus: at, wide: true, cards: true, note: note })
end sub

function NuK_DetailItems() as object
    out = []
    d = m.details
    who = Str_Of(m.item.c)
    if m.key <> ""
        likes = ""
        if d <> invalid then likes = d.likes
        out.Push({ id: "like", t: L("Me gusta"), v: likes, on: m.mine = "LIKE" })
        out.Push({ id: "dislike", t: L("No me gusta"), on: m.mine = "DISLIKE" })
        if Str_Of(m.item.ci) <> ""
            if NuA_Subscribed(m.global.nutubeSubs, m.key, m.item.ci) then out.Push({ id: "unsubscribe", t: L("Suscrito"), d: who, on: true }) else out.Push({ id: "subscribe", t: L("Suscribirse"), d: who, on: false })
        end if
        out.Push({ id: "lists", t: L("Guardar en una lista") })
    else if Str_Of(m.item.ci) <> ""
        if NuSt_Follows(m.item.ci) then out.Push({ id: "follow", t: L("Dejar de seguir el canal"), d: who }) else out.Push({ id: "follow", t: L("Seguir el canal en este Roku"), d: who })
    end if
    if d <> invalid
        if d.comments <> "" and not m.info.live then out.Push({ id: "comments", t: L("Comentarios") })
        if m.queue.Count() > 0 then out.Push({ id: "queue", t: L("A continuación"), v: m.queue.Count().ToStr() })
        if d.related.Count() > 0 then out.Push({ id: "related", t: L("Videos relacionados") })
    end if
    if m.chapters.Count() > 0 then out.Push({ id: "chapters", t: L("Capítulos"), d: Nu_ChapterAt(m.chapters, m.place) })
    if m.info.about <> "" then out.Push({ id: "about", t: L("Descripción") })
    if Str_Of(m.item.ci) <> "" then out.Push({ id: "channel", t: L("Ver el canal"), d: who })
    if who <> "" then out.Push({ id: "block", t: L("No mostrar este canal"), d: L("Deja de aparecer en NuTube") })
    if not m.info.live
        out.Push({ id: "restart", t: L("Empezar desde el principio") })
        out.Push({ id: "sponsor", t: L("Saltar patrocinios (SponsorBlock)"), on: Bool_Of(NuSt_Prefs().sponsor, false) })
    end if
    if m.past.Count() > 0 then out.Push({ id: "previous", t: L("Video anterior"), d: Str_Of(m.past.Peek().t) })
    return out
end function

' Its rows again, with the focus where it is.
sub NuK_Refresh()
    if m.level = "details" and m.panel.visible then NuK_Rows(NuK_DetailItems())
    if m.level = "settings" and m.panel.visible then NuK_Rows(NuK_SetItems())
    if m.bar.visible then NuB_Buttons()
end sub

sub NuK_Videos(level as string, title as string, items as object)
    rows = []
    for i = 0 to items.Count() - 1
        it = items[i]
        if i < 40 then rows.Push({ id: i.ToStr(), t: it.t, d: Nu_Join([Str_Of(it.c), Str_Of(it.l), Str_Of(it.n)]), pic: it.p })
    end for
    NuK_Open(level, { title: title, items: rows, wide: true, cards: true })
end sub

sub NuK_Chapters()
    rows = []
    for i = 0 to m.chapters.Count() - 1
        c = m.chapters[i]
        here = m.place >= c.at
        if i < m.chapters.Count() - 1 then here = here and m.place < m.chapters[i + 1].at
        rows.Push({ id: c.at.ToStr(), t: c.t, d: Nu_Clock(c.at), on: here })
    end for
    NuK_Open("chapters", { title: L("Capítulos"), items: rows, focus: NuK_Ticked(rows), wide: true, cards: true })
end sub

' The description in pieces, so that the remote can go through a long one.
sub NuK_About()
    rows = []
    piece = ""
    lines = 0
    for each line in m.info.about.Split(Chr(10))
        line = line.Replace(Chr(13), "").Trim()
        if lines >= 6 or Len(piece) + Len(line) > 420 or (line = "" and piece <> "")
            if piece <> "" then rows.Push({ id: "", t: piece, lines: 12 })
            piece = ""
            lines = 0
        end if
        if line <> ""
            if piece <> "" then piece = piece + Chr(10)
            piece = piece + Left(line, 700)
            lines = lines + 1
        end if
    end for
    if piece <> "" then rows.Push({ id: "", t: piece, lines: 12 })
    NuK_Open("about", { title: L("Descripción"), items: rows, wide: true })
end sub

' ---- Comments ----

sub NuK_Comments(newest as boolean)
    m.newest = newest
    m.thread = { items: [], more: "" }
    m.commentsAt = 0
    m.asked_ = ""
    if newest then token = m.newestToken else token = m.details.comments
    NuK_Open("comments", { title: L("Comentarios"), items: [], wide: true, cards: true, busy: true, empty: L("Este video no tiene comentarios.") })
    NuP_Ask("comments", { kind: "comments", pid: m.pid, key: m.key, token: token })
end sub

function NuK_CommentRow(c as object) as object
    words = [c.who, c.n]
    if c.likes = "1"
        words.Push(L("1 me gusta"))
    else if c.likes <> ""
        words.Push(L("{n} me gusta").Replace("{n}", c.likes))
    end if
    if c.count <> "" then words.Push(L("{n} respuestas").Replace("{n}", c.count))
    if (m.level = "comments" or m.level = "replies") and m.key <> "" and NuK_CommentAction(c) <> "" then words.Push(L("Pulsa Derecha para cambiar Me gusta"))
    return { id: "comment", t: c.t, d: Nu_Join(words), lines: 6 }
end function

function NuK_CommentAction(c as object) as string
    if c.liked then return Str_Of(c.unlikeAction)
    return Str_Of(c.likeAction)
end function

function NuK_SortRow() as object
    text = L("Destacados")
    if m.newest then text = L("Más recientes")
    return { id: "sort", t: L("Ordenar por"), v: "<  " + text + "  >" }
end function

function NuK_CommentRows() as object
    rows = []
    if m.newestToken <> "" then rows.Push(NuK_SortRow())
    for each c in m.thread.items
        rows.Push(NuK_CommentRow(c))
    end for
    return rows
end function

sub NuK_Thread(r as object)
    if m.level <> r.kind then return
    if r.error <> ""
        NuP_Note(r.error)
        ' The next key near the end asks for the same part again.
        if r.kind = "replies" then m.replies.more = m.asked_ else m.thread.more = m.asked_
        m.panel.callFunc("NuL_Do", { act: "more", items: [], empty: r.error })
        return
    end if
    part = r.thread
    if r.kind = "replies"
        m.replies.more = part.more
        rows = []
        for each c in part.items
            m.replies.items.Push(c)
            rows.Push(NuK_CommentRow(c))
        end for
        m.panel.callFunc("NuL_Do", { act: "more", items: rows })
        return
    end if
    fresh = m.thread.items.Count() = 0
    if fresh and part.newest <> "" then m.newestToken = part.newest
    rows = []
    if fresh and m.newestToken <> "" and part.items.Count() > 0 then rows.Push(NuK_SortRow())
    for each c in part.items
        m.thread.items.Push(c)
        rows.Push(NuK_CommentRow(c))
    end for
    m.thread.more = part.more
    m.panel.callFunc("NuL_Do", { act: "more", items: rows })
end sub

sub NuK_Replies(c as object)
    m.replies = { more: "", items: [], parent: c }
    m.asked_ = ""
    NuK_Open("replies", { title: L("Respuestas"), subtitle: c.who + ": " + c.t, items: [], wide: true, cards: true, busy: true })
    NuP_Ask("replies", { kind: "replies", pid: m.pid, key: m.key, token: c.open })
end sub

' ---- The account's lists ----

sub NuK_Lists(r as object)
    m.lists = r.lists
    NuK_Open("lists", { title: L("Guardar en una lista"), items: NuK_ListRows(), wide: true, cards: true })
end sub

function NuK_ListRows() as object
    rows = []
    for each one in m.lists
        rows.Push({ id: one.id, t: one.t, on: one.has })
    end for
    rows.Push({ id: "new", t: L("Nueva lista de reproducción") })
    return rows
end function

' An answer about the account, passed on by the main scene.
sub NuK_Did(r as object, asked as object)
    if m.item = invalid or Str_Of(asked.video) <> m.item.id then return
    if r.act = "like" or r.act = "dislike" or r.act = "removelike"
        by = 0
        if r.act = "like" then by = 1 else if m.mine = "LIKE" then by = -1
        m.mine = "INDIFFERENT"
        if r.act <> "removelike" then m.mine = UCase(r.act)
        ' "1.2K" stays as it is: one more can't be seen in it.
        if m.details <> invalid and CreateObject("roRegex", "^[0-9]+$", "").IsMatch(m.details.likes)
            m.details.likes = (m.details.likes.ToInt() + by).ToStr()
        end if
    else if r.act = "lists"
        ' Only for who is still waiting for them.
        if m.waiting then NuK_Lists(r)
        return
    else if r.act = "add" or r.act = "remove"
        if m.level <> "lists" then return
        for each one in m.lists
            if one.id = asked.list then one.has = r.act = "add"
        end for
        NuK_Rows(NuK_ListRows())
        return
    else if r.act = "newlist"
        if m.level = "lists" then NuK_Details()
        return
    end if
    NuK_Refresh()
end sub

' ---- What the remote picks ----

sub onPanel(event as object)
    m.global.setField("uiAct", "NuTubePlayer.onPanel")
    ev = event.getData()
    if not m.panel.visible or m.info = invalid then return
    if ev.act = "back"
        NuK_Back()
    else if ev.act = "play"
        NuP_Toggle()
    else if ev.act = "near"
        if m.level = "comments" and m.tasks.comments = invalid and m.thread.more <> ""
            NuP_Ask("comments", { kind: "comments", pid: m.pid, key: m.key, token: m.thread.more })
            m.asked_ = m.thread.more
            m.thread.more = ""
        else if m.level = "replies" and m.tasks.replies = invalid and m.replies.more <> ""
            NuP_Ask("replies", { kind: "replies", pid: m.pid, key: m.key, token: m.replies.more })
            m.asked_ = m.replies.more
            m.replies.more = ""
        end if
    else if ev.act = "left" or ev.act = "right"
        by = 1
        if ev.act = "left" then by = -1
        if m.level = "chatstyle" and ev.id <> "done" then NuK_ChatNext(ev.id, by)
        if ev.id = "sort" and m.newest <> (by > 0) then NuK_Comments(by > 0)
        if ev.act = "right" and ev.id = "comment" and m.key <> "" and (m.level = "comments" or m.level = "replies") and m.tasks.commentlike = invalid
            at = ev.index
            list = m.thread.items
            if m.level = "replies" then list = m.replies.items
            if m.level = "comments" and m.newestToken <> "" then at = at - 1
            if at >= 0 and at < list.Count()
                token = NuK_CommentAction(list[at])
                if token <> "" then NuP_Ask("commentlike", { kind: "do", act: "commentlike", id: m.item.id, pid: m.pid, key: m.key, token: token })
            end if
        end if
    else if ev.act = "pick"
        NuK_Pick(ev.id, ev.index)
    end if
end sub

sub NuK_Back()
    if m.level = "replies"
        NuP_StopTask("replies")
        NuK_Open("comments", { title: L("Comentarios"), items: NuK_CommentRows(), focus: m.commentsAt, wide: true, cards: true })
    else if m.sheetFrom = "settings" and (m.level = "quality" or m.level = "speed" or m.level = "audio" or m.level = "chapters" or m.level = "chatstyle" or m.level = "comments" or m.level = "details")
        NuP_StopTask("comments")
        NuK_Settings()
    else if m.sheetFrom = "settingsDetails" and m.level = "details"
        NuK_Settings()
    else if m.sheetFrom = "bar"
        NuK_Close()
    else if m.level = "comments" or m.level = "related" or m.level = "queue" or m.level = "chapters" or m.level = "about" or m.level = "lists"
        NuP_StopTask("comments")
        NuK_Details(m.detailsAt)
    else
        NuK_Close()
    end if
end sub

sub NuK_Pick(id as string, index as integer)
    level = m.level
    if level = "settings"
        NuK_PickSetting(id)
    else if level = "details"
        if m.sheetFrom = "settings" then m.sheetFrom = "settingsDetails"
        m.detailsAt = id
        NuK_PickDetail(id)
    else if level = "captions"
        NuK_Close()
        NuP_PickCaptions(id.ToInt())
        NuP_ShowBar()
    else if level = "audio"
        NuK_Close()
        m.video.audioTrack = id
    else if level = "quality"
        NuK_Close()
        if id = "light"
            NuP_Shorter()
        else if id.ToInt() <> ToInt(NuSt_Prefs().quality, 0)
            NuSt_SetPref("quality", id.ToInt())
            m.top.event = { action: "settings" }
            ' The same video again, in its place.
            at = -1
            if m.moved and not m.info.live then at = Int(m.place)
            NuP_Start(m.item, at)
        end if
    else if level = "speed"
        NuK_Close()
        if id.ToInt() <> NuSt_Speed()
            NuSt_SetPref("speed", id.ToInt())
            NuP_Message(L("Cargando..."))
            NuP_Save()
            NuP_Open(m.url, Int(m.place))
            NuP_ShowBar()
        end if
    else if level = "chatstyle"
        if id = "done" then NuK_Close() else NuK_ChatNext(id, 1)
    else if level = "chapters"
        NuK_Close()
        NuP_SeekTo(id.ToInt())
    else if level = "related"
        NuP_Go(m.details.related[index])
    else if level = "queue"
        NuP_Go(m.queue[index])
    else if level = "comments"
        if id = "sort"
            NuK_Comments(not m.newest)
        else
            if m.newestToken <> "" then at = index - 1 else at = index
            c = m.thread.items[at]
            if c <> invalid and c.open <> ""
                m.commentsAt = index
                NuK_Replies(c)
            end if
        end if
    else if level = "lists"
        if id = "new"
            m.top.event = { action: "newlist", id: m.item.id }
            return
        end if
        for each one in m.lists
            if one.id = id
                act = "add"
                if one.has then act = "remove"
                m.top.event = { action: "do", act: act, id: m.item.id, list: id, title: one.t }
            end if
        end for
    end if
end sub

sub NuK_PickDetail(id as string)
    if id = "like" or id = "dislike"
        ' Not known yet: this could take away a like.
        if m.mine = "" or m.mine = invalid
            NuK_AskMine()
            NuP_Note(L("Cargando..."))
            return
        end if
        act = id
        if m.mine = UCase(id) then act = "removelike"
        m.top.event = { action: "do", act: act, id: m.item.id, title: "", key: m.key }
    else if id = "subscribe" or id = "unsubscribe"
        m.top.event = { action: "do", act: id, id: m.item.ci, title: Str_Of(m.item.c) }
    else if id = "lists"
        m.waiting = true
        m.top.event = { action: "do", act: "lists", id: m.item.id, title: "" }
    else if id = "follow"
        m.top.event = { action: "follow", id: m.item.ci, title: Str_Of(m.item.c) }
        NuK_Refresh()
    else if id = "comments"
        m.newestToken = ""
        NuK_Comments(false)
    else if id = "related"
        NuK_Videos("related", L("Videos relacionados"), m.details.related)
    else if id = "queue"
        NuK_Videos("queue", L("A continuación"), m.queue)
    else if id = "chapters"
        NuK_Chapters()
    else if id = "about"
        NuK_About()
    else if id = "channel" or id = "block"
        m.top.event = { action: id, item: m.item }
    else if id = "restart"
        NuK_Close()
        NuP_SeekTo(0)
    else if id = "sponsor"
        NuSt_SetPref("sponsor", not Bool_Of(NuSt_Prefs().sponsor, false))
        NuP_LoadSegments()
        NuK_Refresh()
    else if id = "previous"
        m.queue.Unshift(m.item)
        NuP_Start(m.past.Pop())
    end if
end sub
