' Music's pages: Home, search, albums, playlists and artists. Each page is a small
' record in m.pages; Back returns to the one before. The focus is in one of three
' zones: the buttons at the top, the page's own buttons, and the rows.
sub init()
    for each id in ["glow", "glowTop", "head", "vinyl", "coverBg", "coverNote", "coverMask", "cover", "kind", "title", "line", "about", "rows", "top1", "chip", "chipBox", "chipMask", "chipArt", "chipName", "chipBy", "chipSign", "bar", "status", "find", "slide", "slideRows", "slideHead"]
        m[id] = m.top.findNode(id)
    end for
    Iptv_SetFont(m.kind, 21, true)
    Iptv_SetFont(m.title, 66, true)
    Iptv_SetFont(m.line, 28, false)
    Iptv_SetFont(m.about, 24, false)
    Iptv_SetFont(m.chipName, 20, true)
    Iptv_SetFont(m.chipBy, 17, false)
    m.chipBy.color = "0xBDBDBDFF"
    m.status.font.size = 30
    m.rows.rowLabelFont.size = 34
    m.headFont = m.rows.rowLabelFont
    m.headHan = false
    Mask_Apply(m.chipMask, 46, 46)
    m.box = Mui_Box(m.chipBox, "pkg:/images/pill60.9.png")
    m.rows.observeField("rowItemSelected", "onSelected")
    m.rows.observeField("rowItemFocused", "onFocused")
    m.find.observeField("event", "onFind")
    m.tabs = [
        { id: "home", b: Mui_Button(m.top1, "pkg:/images/ic_home.png", L("Inicio")) }
        { id: "search", b: Mui_Button(m.top1, "pkg:/images/ic_search.png", L("Buscar")) }
        { id: "settings", b: Mui_Button(m.top1, "pkg:/images/ic_settings.png", L("Ajustes")) }
    ]
    m.musicPid = Str_Of(St_ActiveProfile().id)
    m.cover.observeField("loadStatus", "onCover")
    m.topAt = 0
    m.barAt = 0
    m.bars = []
    m.zone = "top"
    m.pages = []
    m.shown = []
    m.home = { at: 0, shelves: [], error: "" }
    m.depth = 8
    m.limit = 500
    if App_Lite()
        m.depth = 4
        m.limit = 200
        m.glow.visible = false
        m.glowTop.visible = false
    end if
end sub

function MuS_Page() as dynamic
    return m.pages.Peek()
end function

' The commands of the main scene.
function MuS_Do(c as object) as dynamic
    if c.act = "home"
        if m.pages.Count() = 0
            MuS_Push({ kind: "home", id: "" })
        else if MuS_Page().kind = "home"
            if m.zone = "top" then m.topAt = 0
            MuS_Home()
        end if
    else if c.act = "search"
        MuSt_AddSearch(c.query)
        if MuS_Page() <> invalid and MuS_Page().kind = "search" then m.pages.Pop()
        MuS_Push({ kind: "search", id: "", query: c.query, tab: "all" })
    else if c.act = "open"
        it = c.item
        page = MuS_Page()
        if page <> invalid and page.kind = it.kind and page.id = it.id then return invalid
        MuS_Push({ kind: it.kind, id: it.id, head: { t: it.t, a: "", ai: "", n: Str_Of(it.a).Replace(" • ", "  ·  "), p: Str_Of(it.p), about: "" } })
    else if c.act = "stop"
        MuS_StopTask()
        m.find.callFunc("NuF_Do", { act: "stop" })
    else if c.act = "played"
        ' What was played last may be new on Home.
        if MuS_Page() <> invalid and MuS_Page().kind = "home" then MuS_Draw(true)
    end if
    return invalid
end function

sub MuS_Push(page as object)
    page.items = []
    page.shelves = []
    page.more = ""
    page.message = ""
    page.focus = [0, 0]
    page.zone = "bar"
    page.barAt = 0
    if page.kind = "home" then page.zone = "top"
    MuS_Leaving()
    MuS_StopTask()
    m.pages.Push(page)
    ' Forget the oldest ones, but not the start page.
    if m.pages.Count() > m.depth then m.pages.Delete(1)
    m.zone = page.zone
    m.barAt = 0
    ' Where the focus goes once the page is here.
    m.landing = "bar"
    if page.kind = "search" then m.landing = "rows"
    if page.kind = "home" then m.landing = ""
    MuS_Load()
end sub

' Where the focus was, for coming back.
sub MuS_Leaving()
    old = MuS_Page()
    if old = invalid then return
    old.zone = m.zone
    old.barAt = m.barAt
    old.focus = m.rows.rowItemFocused
end sub

function MuS_Back() as boolean
    if m.pages.Count() < 2 then return false
    MuS_StopTask()
    m.landing = ""
    m.pages.Pop()
    page = MuS_Page()
    m.zone = page.zone
    m.barAt = page.barAt
    if page.kind = "home"
        MuS_Home()
    else if page.items.Count() + page.shelves.Count() = 0
        MuS_Load()
    else
        MuS_Draw(true)
    end if
    return true
end function

' Before another page or filter: an answer belongs to the page that asked.
sub MuS_StopTask()
    if m.task <> invalid
        m.task.unobserveField("result")
        m.task.control = "STOP"
        m.task = invalid
    end if
    for each page in m.pages
        if page.pending <> invalid
            page.more = page.pending
            page.pending = invalid
        end if
    end for
end sub

sub MuS_Ask(params as object)
    m.task = CreateObject("roSGNode", "MusicTask")
    m.task.params = params
    m.task.observeField("result", "onResult")
    m.task.control = "RUN"
end sub

sub MuS_Load()
    page = MuS_Page()
    if page.kind = "home"
        MuS_Home()
        return
    end if
    MuS_StopTask()
    page.items = []
    page.shelves = []
    page.more = ""
    page.focus = [0, 0]
    page.message = L("Cargando...")
    MuS_Draw(false)
    MuS_Ask({ kind: page.kind, id: page.id, query: Str_Of(page.query), tab: Str_Of(page.tab) })
end sub

' From memory for half an hour.
sub MuS_Home()
    page = MuS_Page()
    ' It's already on its way.
    if m.task <> invalid and m.task.params.kind = "home" then return
    MuS_StopTask()
    now = CreateObject("roDateTime").AsSeconds()
    page.message = ""
    if now - m.home.at < 1800
        MuS_Draw(true)
        return
    end if
    if m.home.shelves.Count() = 0 then page.message = L("Cargando...")
    m.parts = []
    MuS_Draw(true)
    MuS_Ask({ kind: "home" })
end sub

sub onResult(event as object)
    m.global.setField("uiAct", "MusicScreen.onResult")
    if m.task = invalid or not event.getRoSGNode().isSameNode(m.task) then return
    r = event.getData()
    page = MuS_Page()
    if r.kind = "home"
        MuS_HomeResult(page, r)
        return
    end if
    m.task = invalid
    if r.kind = "more"
        ' After an error the same part can be asked for again.
        if r.error <> "" then page.more = Str_Of(page.pending)
        page.pending = invalid
        if r.error <> "" then return
        page.more = Str_Of(r.more)
        fresh = MuS_Fresh(page.items, r.items)
        if fresh.Count() = 0 or page.items.Count() >= m.limit
            page.more = ""
            return
        end if
        from = page.items.Count()
        page.items.Append(fresh)
        MuS_Lines(m.rows.content, "", fresh, page.kind <> "search", from)
        MuS_Sizes()
        return
    end if
    page.message = r.error
    page.items = r.items
    page.shelves = r.shelves
    page.more = Str_Of(r.more)
    if r.head <> invalid and r.head.t <> ""
        ' The picture that's already there may be the better one.
        if r.head.p = "" then r.head.p = page.head.p
        page.head = r.head
    end if
    if r.error = "" and page.items.Count() + page.shelves.Count() = 0 then page.message = L("No se encontró nada.")
    if Str_Of(m.landing) <> "" and page.message = "" then m.zone = m.landing
    m.landing = ""
    MuS_Draw(false)
end sub

function MuS_Fresh(have as object, more as object) as object
    known = {}
    for each it in have
        known[it.kind + it.id] = true
    end for
    out = []
    for each it in more
        if not known.DoesExist(it.kind + it.id) then out.Push(it)
    end for
    return out
end function

sub MuS_HomeResult(page as object, r as object)
    if r.part = true
        m.parts.Append(r.shelves)
        ' Parts only fill an empty page: they never replace the one on screen.
        if m.home.at > 0 then return
        m.home.shelves = m.parts
        page.message = ""
        if page.kind = "home" then MuS_Draw(true)
        return
    end if
    m.task = invalid
    if r.shelves.Count() > 0
        m.home = { at: CreateObject("roDateTime").AsSeconds(), shelves: r.shelves }
        page.message = ""
    else if m.home.shelves.Count() = 0
        page.message = r.error
        if page.message = "" then page.message = L("No se encontró nada.")
    end if
    if page.kind = "home" then MuS_Draw(true)
end sub

' ---- The rows ----

function MuS_Row(root as object, title as string, look as string) as object
    row = root.createChild("ContentNode")
    row.title = Str_Glyphs(title, true)
    row.addFields({ look: look })
    return row
end function

sub MuS_Node(row as object, it as object, look as string, n = 0 as integer)
    c = row.createChild("ContentNode")
    c.addFields({ mu: it, look: look, n: n })
end sub

sub MuS_Cards(root as object, title as string, items as object)
    if items.Count() = 0 then return
    row = MuS_Row(root, title, "card")
    for each it in items
        MuS_Node(row, it, "card")
    end for
end sub

' A list, one thing in each row. Only the first one has the title.
sub MuS_Lines(root as object, title as string, items as object, numbered as boolean, from = 0 as integer)
    n = from
    for each it in items
        n = n + 1
        shown = n
        if not numbered then shown = 0
        MuS_Node(MuS_Row(root, title, "line"), it, "line", shown)
        title = ""
    end for
end sub

function MuS_Content(page as object) as object
    root = CreateObject("roSGNode", "ContentNode")
    if page.kind = "home"
        MuS_Cards(root, L("Escuchado recientemente"), MuSt_List("Recent"))
        for each s in m.home.shelves
            MuS_Cards(root, s.t, s.items)
        end for
    else if page.kind = "artist"
        for each s in page.shelves
            if s.items[0].kind = "song" and s.all <> ""
                MuS_Lines(root, s.t, s.items, true)
                all = Mu_Item("playlist", s.all, L("Ver todas las canciones"))
                all.p = page.head.p
                all.a = page.head.t
                MuS_Lines(root, "", [all], false)
            else
                MuS_Cards(root, s.t, s.items)
            end if
        end for
    else if page.kind = "search" and page.tab = "all"
        groups = MuS_Groups(page.items)
        if page.items.Count() > 0 then MuS_Node(MuS_Row(root, L("Mejor resultado"), "top"), page.items[0], "top")
        MuS_Lines(root, L("Canciones"), groups.songs, false)
        MuS_Cards(root, L("Artistas"), groups.artists)
        MuS_Cards(root, L("Álbumes"), groups.albums)
        MuS_Cards(root, L("Videos"), groups.videos)
        MuS_Cards(root, L("Listas de reproducción"), groups.playlists)
    else
        MuS_Lines(root, "", page.items, page.kind <> "search")
    end if
    return root
end function

' A mixed search, sorted by what each thing is. The first one is shown on its own.
function MuS_Groups(items as object) as object
    out = { songs: [], videos: [], albums: [], artists: [], playlists: [] }
    for i = 1 to items.Count() - 1
        it = items[i]
        if it.kind = "song" and it.v = true
            out.videos.Push(it)
        else if it.kind = "song"
            if out.songs.Count() < 6 then out.songs.Push(it)
        else
            out[it.kind + "s"].Push(it)
        end if
    end for
    return out
end function

' The heights and widths follow what each row holds.
sub MuS_Sizes()
    heights = []
    sizes = []
    labels = []
    han = false
    root = m.rows.content
    for i = 0 to root.getChildCount() - 1
        row = root.getChild(i)
        named = row.title <> ""
        if named and not han then han = Cjk_HasHan(row.title)
        h = 356
        w = 272
        if row.look = "line" then h = 96
        if row.look = "top" then h = 176
        if row.look <> "card" then w = 1704
        sizes.Push([w, h])
        if row.look = "card" then h = h + 14
        if named and row.look = "card"
            h = h + 62
        else if named
            h = h + 52
        end if
        ' Room above the next heading.
        if named and i > 0 and heights[i - 1] < 200 then heights[i - 1] = heights[i - 1] + 18
        heights.Push(h)
        labels.Push(named)
    end for
    if heights.Count() = 0 then return
    m.rows.rowItemSize = sizes
    m.rows.rowHeights = heights
    m.rows.showRowLabel = labels
    han = han and Cjk_Available()
    if han = m.headHan then return
    m.headHan = han
    font = m.headFont
    if han
        font = CreateObject("roSGNode", "Font")
        font.setFields({ uri: "pkg:/fonts/cjk.ttf", size: 34, fallbackGlyph: "u0020" })
    end if
    m.rows.rowLabelFont = font
end sub

' ---- Drawing a page ----

sub MuS_Draw(keep as boolean)
    page = MuS_Page()
    at = page.focus
    if m.drawn <> invalid and m.drawn.kind = page.kind and m.drawn.id = page.id and page.kind = "home" and m.top.isInFocusChain() and m.zone = "rows" then at = m.rows.rowItemFocused
    m.drawn = page
    root = MuS_Content(page)
    m.rows.content = invalid
    m.rows.numRows = 3
    if page.kind = "album" or page.kind = "playlist" or page.kind = "search" then m.rows.numRows = 9
    if page.kind = "artist" then m.rows.numRows = 7
    m.rows.content = root
    MuS_Sizes()
    m.has = root.getChildCount() > 0
    row = 0
    if keep and m.has and type(at) = "roArray" and at.Count() > 1
        if at[0] > 0 or at[1] > 0
            if at[0] < root.getChildCount()
                m.rows.jumpToRowItem = at
                row = at[0]
            end if
        end if
    end if
    if m.zone = "rows" and not m.has
        m.zone = "bar"
    end if
    MuS_Head()
    MuS_Place(row, false)
    m.status.visible = page.message <> "" and not m.has
    y = 640
    if page.kind = "home" then y = 520
    m.status.translation = [300, y]
    Cjk_Text(m.status, Str_Glyphs(page.message, true))
    MuS_Top()
    if m.top.isInFocusChain() and not m.find.visible then MuS_Focus()
end sub

' What the large part above the rows shows, or invalid when there's nothing.
function MuS_Featured(page as object) as dynamic
    if page.kind <> "home" then return invalid
    if m.home.shelves.Count() = 0 then return invalid
    return m.home.shelves[0].items[0]
end function

sub MuS_Head()
    page = MuS_Page()
    h = invalid
    kind = ""
    round = page.kind = "artist"
    if page.kind = "home"
        it = MuS_Featured(page)
        if it <> invalid
            h = { t: it.t, n: Str_Of(it.a).Replace(" • ", "  ·  "), p: it.p, about: "" }
            kind = m.home.shelves[0].t
        end if
    else if page.kind <> "search"
        h = page.head
        if page.kind = "album" then kind = L("Álbum")
        if page.kind = "artist" then kind = L("Artista")
        if page.kind = "playlist" then kind = L("Lista de reproducción")
    end if
    m.head.visible = h <> invalid
    if h = invalid
        m.glow.uri = ""
        m.glowTop.uri = ""
    else
        pic = Str_Of(h.p)
        m.cover.uri = Mu_Sized(pic, 374)
        if not App_Lite()
            m.glow.uri = Mu_Sized(pic, 60)
            m.glowTop.uri = m.glow.uri
        end if
        m.vinyl.visible = page.kind = "home" or page.kind = "album"
        m.roundCover = round
        onCover()
        m.coverMask.maskUri = "pkg:/images/mask_square.png"
        if round then m.coverMask.maskUri = "pkg:/images/c/d220.png"
        Mask_Apply(m.coverMask, 374, 374)
        x = 584
        if m.vinyl.visible then x = 730
        w = 1840 - x
        about = Str_Of(h.about)
        Cjk_Text(m.kind, UCase(Str_Glyphs(kind, true)))
        m.kind.color = Mui_Color("accent")
        MuS_Fit(m.title, Str_Glyphs(h.t, true), w)
        ' The artist comes first in an album's line, with their page on a button.
        n = Nu_Join([Str_Of(h.a), Str_Of(h.n)])
        Cjk_Text(m.line, Str_Glyphs(n, true))
        Cjk_Text(m.about, Str_Glyphs(about, true))
        y = 168
        if about = "" then y = 210
        for each p in [[m.kind, 0], [m.title, 34], [m.line, 124], [m.about, 170]]
            p[0].width = w
            p[0].translation = [x, y + p[1]]
        end for
        m.barX = x
        m.barY = 444
        if about = "" then m.barY = 416
    end if
    if page.kind = "search"
        m.barX = 160
        m.barY = 138
    end if
    MuS_Bar()
end sub

' The title gets smaller before it's cut.
sub MuS_Fit(label as object, text as string, w as integer)
    for each size in [66, 54, 44]
        label.width = 0
        Cjk_Text(label, text)
        label.font.size = size
        if label.boundingRect().width <= w then exit for
    end for
    label.width = w
    label.height = 80
    label.vertAlign = "center"
end sub

' ---- The page's own buttons ----

sub MuS_Bar()
    page = MuS_Page()
    list = []
    if page.kind = "home"
        it = MuS_Featured(page)
        if it <> invalid
            if it.kind = "song"
                list.Push({ id: "play", icon: "ic_play", t: L("Reproducir") })
                if it.ali <> "" then list.Push({ id: "details", icon: "ic_info", t: L("Detalles") })
            else
                list.Push({ id: "open", icon: "ic_play", t: L("Abrir") })
            end if
        end if
    else if page.kind = "search"
        list.Push({ id: "find", icon: "ic_search", t: page.query })
        for each f in [["all", L("Todo")], ["songs", L("Canciones")], ["videos", L("Videos")], ["albums", L("Álbumes")], ["artists", L("Artistas")], ["playlists", L("Listas de reproducción")]]
            list.Push({ id: "t:" + f[0], icon: "", t: f[1], on: page.tab = f[0] })
        end for
    else
        if MuS_Playable(page).Count() > 0
            list.Push({ id: "play", icon: "ic_play", t: L("Reproducir") })
            list.Push({ id: "shuffle", icon: "ic_shuffle", t: L("Aleatorio") })
        end if
        if Str_Of(page.head.ai) <> "" then list.Push({ id: "artist", icon: "ic_profile", t: L("Ver el artista") })
    end if
    m.bar.removeChildrenIndex(m.bar.getChildCount(), 0)
    m.bars = []
    for each b in list
        text = b.t
        if Len(text) > 34 then text = Left(text, 33) + "..."
        if b.icon <> ""
            b.b = Mui_Button(m.bar, "pkg:/images/" + b.icon + ".png", "", 60)
        else
            b.b = Mui_Button(m.bar, "", "", 60)
            b.b.s = 0
            b.b.icon.visible = false
        end if
        Cjk_Text(b.b.label, Str_Glyphs(text, true))
        b.b.tw = Int(b.b.label.boundingRect().width)
        m.bars.Push(b)
    end for
    if m.barAt >= m.bars.Count() then m.barAt = 0
    if m.barX <> invalid then m.bar.translation = [m.barX, m.barY]
    MuS_PaintBar()
end sub

sub MuS_PaintBar()
    here = m.zone = "bar" and m.top.isInFocusChain()
    x = 0
    for i = 0 to m.bars.Count() - 1
        b = m.bars[i]
        b.b.g.translation = [x, 0]
        x = x + Mui_PaintButton(b.b, b.on = true, here and i = m.barAt, true) + 16
    end for
end sub

' ---- The buttons at the top ----

sub MuS_Top()
    page = MuS_Page()
    if page = invalid then return
    here = m.zone = "top" and m.top.isInFocusChain()
    x = 0
    for i = 0 to m.tabs.Count() - 1
        t = m.tabs[i]
        t.b.g.translation = [x, 0]
        x = x + Mui_PaintButton(t.b, t.id = page.kind, here and i = m.topAt) + 14
    end for
    m.chip.visible = m.song <> invalid
    if m.song = invalid then return
    focused = here and m.topAt = m.tabs.Count()
    fill = Mui_Color("card")
    if focused then fill = Mui_Color("focus")
    w = 400
    Mui_SizeBox(m.box, w, 62)
    Mui_PaintBox(m.box, fill, focused)
    m.chip.translation = [1840 - w, 34]
    m.chipSign.translation = [w - 48, 17]
end sub

' ---- What's playing ----

sub onPlayer()
    if m.top.player = invalid then return
    m.top.player.observeFieldScoped("state", "onState")
    onState()
end sub

sub onState()
    m.global.setField("uiAct", "MusicScreen.onState")
    s = m.top.player.state
    old = m.song
    m.song = s.song
    if m.song <> invalid
        Cjk_Text(m.chipName, Str_Glyphs(Str_Of(m.song.t), true))
        by = Str_Of(m.song.a)
        if s.status = "error" then by = s.message
        Cjk_Text(m.chipBy, Str_Glyphs(by, true))
        m.chipName.width = 270
        m.chipBy.width = 270
        pic = Mu_Sized(Str_Of(m.song.p), 120)
        if m.chipArt.uri <> pic then m.chipArt.uri = pic
        m.chipSign.uri = "pkg:/images/ic_pause.png"
        if s.status = "playing" then m.chipSign.uri = "pkg:/images/ic_eq.png"
        if s.status = "loading" then m.chipSign.uri = "pkg:/images/ic_music.png"
        m.chipSign.blendColor = Mui_Color("accent")
    else if m.topAt = m.tabs.Count()
        m.topAt = 0
    end if
    if (old = invalid) <> (m.song = invalid) then MuS_Top()
end sub

function MuS_Playable(page as object) as object
    if page.kind = "album" or page.kind = "playlist" then return Mu_SongsOf(page.items)
    for each s in page.shelves
        if s.items[0].kind = "song" then return Mu_SongsOf(s.items)
    end for
    return []
end function

' This page, as something that was played.
function MuS_AsItem(page as object) as object
    it = Mu_Item(page.kind, page.id, page.head.t)
    it.p = page.head.p
    it.a = page.head.a
    if it.a = "" then it.a = page.head.n
    return it
end function

sub MuS_PlayPage(index as integer, shuffle = false as boolean)
    page = MuS_Page()
    more = ""
    ' The next part may be on its way for the page.
    if page.kind = "playlist" or page.kind = "album" then more = Str_Of(page.pending)
    if more = "" then more = page.more
    m.top.event = { action: "play", songs: MuS_Playable(page), index: index, shuffle: shuffle, more: more, from: MuS_AsItem(page) }
end sub

' One song, then others like it.
sub MuS_PlaySong(it as object)
    m.top.event = { action: "play", songs: [it], index: 0, radio: true }
end sub

sub MuS_Open(it as object)
    page = MuS_Page()
    if it.kind <> "song"
        MuS_Do({ act: "open", item: it })
        return
    end if
    list = MuS_Playable(page)
    index = Nu_IndexOf(list, it.id)
    if (page.kind = "album" or page.kind = "playlist" or page.kind = "artist") and index >= 0
        MuS_PlayPage(index)
    else
        MuS_PlaySong(it)
    end if
end sub

sub MuS_Pressed()
    page = MuS_Page()
    if m.bars.Count() = 0 then return
    id = m.bars[m.barAt].id
    if page.kind = "home"
        it = MuS_Featured(page)
        if id = "details"
            album = Mu_Item("album", it.ali, it.al)
            album.p = it.p
            album.a = it.a
            it = album
        end if
        MuS_Open(it)
    else if id = "find"
        MuS_Find(page.query)
    else if Left(id, 2) = "t:"
        page.tab = Mid(id, 3)
        MuS_Load()
    else if id = "play"
        MuS_PlayPage(0)
    else if id = "shuffle"
        n = MuS_Playable(page).Count()
        MuS_PlayPage(Rnd(n) - 1, true)
    else if id = "artist"
        MuS_Do({ act: "open", item: Mu_Item("artist", page.head.ai, page.head.a) })
    end if
end sub

sub MuS_Find(query as string)
    m.find.callFunc("NuF_Do", { act: "open", query: query, music: true })
end sub

sub onFind(event as object)
    m.global.setField("uiAct", "MusicScreen.onFind")
    ev = event.getData()
    if ev.act = "search" then MuS_Do({ act: "search", query: ev.query })
    MuS_Focus()
end sub

' Under the picture its corners would show.
sub onCover()
    m.coverBg.visible = not Bool_Of(m.roundCover, false) and m.cover.loadStatus <> "ready"
    m.coverNote.visible = m.coverBg.visible
end sub

function MuS_Focused() as dynamic
    at = m.rows.rowItemFocused
    if type(at) <> "roArray" or at.Count() < 2 or m.rows.content = invalid then return invalid
    row = m.rows.content.getChild(at[0])
    if row = invalid then return invalid
    card = row.getChild(at[1])
    if card = invalid then return invalid
    return card.mu
end function

function MuS_IsLine() as boolean
    row = m.rows.content.getChild(m.rows.rowItemFocused[0])
    return row <> invalid and row.look <> "card"
end function

sub onSelected()
    m.global.setField("uiAct", "MusicScreen.onSelected")
    it = MuS_Focused()
    if it <> invalid then MuS_Open(it)
end sub

sub onFocused()
    page = MuS_Page()
    at = m.rows.rowItemFocused
    if page = invalid or type(at) <> "roArray" or at.Count() < 2 or m.rows.content = invalid then return
    if m.zone = "rows" then MuS_Place(at[0], true)
    if page.more = "" or m.task <> invalid or at[0] < m.rows.content.getChildCount() - 12 then return
    from = "browse"
    if page.kind = "search" then from = "search"
    page.pending = page.more
    MuS_Ask({ kind: "more", from: from, token: page.more })
    page.more = ""
end sub

' The large part goes away once the focus is some rows down, so that more rows fit.
sub MuS_Place(row as integer, slowly as boolean)
    page = MuS_Page()
    y = 140
    small = true
    if page.kind = "search"
        y = 224
    else if m.head.visible
        last = 0
        if page.kind = "album" or page.kind = "playlist" then last = 1
        if m.zone <> "rows" or row <= last
            y = 560
            small = false
        end if
    end if
    m.bar.visible = not (small and page.kind <> "search")
    opacity = 1
    if small then opacity = 0
    if m.placed = y and m.head.opacity = opacity then return
    m.slide.control = "stop"
    if slowly and m.placed <> invalid
        m.slideRows.keyValue = [m.rows.translation, [152, y]]
        m.slideHead.keyValue = [m.head.opacity, opacity]
        m.slide.control = "start"
    else
        m.rows.translation = [152, y]
        m.head.opacity = opacity
    end if
    m.placed = y
end sub

' ---- The focus ----

function MuS_Focus(unused = invalid as dynamic) as dynamic
    if m.find.visible
        m.find.callFunc("NuF_Do", { act: "focus" })
        return invalid
    end if
    if m.zone = "bar" and m.bars.Count() = 0 then m.zone = "top"
    if m.zone = "rows" and m.has <> true then m.zone = "top"
    if m.zone = "rows"
        m.rows.setFocus(true)
        at = m.rows.rowItemFocused
        if type(at) = "roArray" and at.Count() > 1 then MuS_Place(at[0], true)
    else
        m.rows.setFocus(false)
        m.top.setFocus(true)
        MuS_Place(0, true)
    end if
    MuS_Top()
    MuS_PaintBar()
    return invalid
end function

sub MuS_Zone(zone as string)
    m.zone = zone
    MuS_Focus()
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "MusicScreen.onKeyEvent")
    if not press then return false
    if m.global.hasField("activity") then m.global.activity = true
    page = MuS_Page()
    if page = invalid then return false
    if key = "back"
        if page.kind = "home" and m.zone <> "top"
            if m.zone = "rows" then m.rows.jumpToRowItem = [0, 0]
            MuS_Zone("top")
        else if not MuS_Back()
            MuS_Leave()
        end if
        return true
    end if
    if key = "options"
        it = m.song
        if m.zone = "rows" then it = MuS_Focused()
        if it <> invalid then m.top.event = { action: "options", item: it }
        return true
    end if
    if key = "play"
        it = invalid
        if m.zone = "rows" then it = MuS_Focused()
        if it <> invalid and it.kind = "song" and m.song = invalid
            MuS_Open(it)
        else
            m.top.event = { action: "toggle" }
        end if
        return true
    end if
    if key = "fastforward" or key = "rewind"
        m.top.event = { action: key }
        return true
    end if
    if m.zone = "rows"
        if key = "up"
            if m.bars.Count() > 0 then MuS_Zone("bar") else MuS_Zone("top")
            return true
        else if key = "left"
            MuS_Leave()
            return true
        else if key = "right"
            ' A song is the whole line. Roku keeps * for itself while music plays.
            it = MuS_Focused()
            if it <> invalid and it.kind = "song" and MuS_IsLine() then m.top.event = { action: "options", item: it }
            return true
        end if
        return key = "down"
    end if
    if m.zone = "bar"
        if key = "left"
            if m.barAt = 0
                MuS_Leave()
            else
                m.barAt = m.barAt - 1
            end if
            MuS_PaintBar()
        else if key = "right"
            if m.barAt < m.bars.Count() - 1 then m.barAt = m.barAt + 1
            MuS_PaintBar()
        else if key = "up"
            MuS_Zone("top")
        else if key = "down"
            if m.has then MuS_Zone("rows")
        else if key = "OK"
            MuS_Pressed()
        else
            return false
        end if
        return true
    end if
    if key = "left"
        if m.topAt = 0
            MuS_Leave()
        else
            m.topAt = m.topAt - 1
        end if
        MuS_Top()
    else if key = "right"
        last = m.tabs.Count() - 1
        if m.song <> invalid then last = last + 1
        if m.topAt < last then m.topAt = m.topAt + 1
        MuS_Top()
    else if key = "down"
        if m.bars.Count() > 0
            MuS_Zone("bar")
        else if m.has
            MuS_Zone("rows")
        end if
    else if key = "OK"
        MuS_TopPressed()
    else
        return false
    end if
    return true
end function

sub MuS_TopPressed()
    if m.topAt = m.tabs.Count()
        m.top.event = { action: "now" }
        return
    end if
    id = m.tabs[m.topAt].id
    if id = "settings"
        m.top.event = { action: "settings" }
    else if id = "search"
        query = ""
        if MuS_Page().kind = "search" then query = MuS_Page().query
        MuS_Find(query)
    else
        ' Pressed on Home: read it again.
        if MuS_Page().kind = "home"
            if m.task <> invalid then return
            m.home.at = 0
        end if
        while m.pages.Count() > 1
            m.pages.Pop()
        end while
        m.zone = "top"
        MuS_Page().focus = [0, 0]
        MuS_Home()
    end if
end sub

sub MuS_Leave()
    m.top.event = { action: "nav" }
    MuS_Top()
    MuS_PaintBar()
end sub
