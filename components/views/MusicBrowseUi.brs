' Explore and Library use the normal Music rows, focus zones and detail stack.
function MuS_AccountPage(page as object) as boolean
    return page.kind = "library" or page.own = true
end function

sub MuS_AccountChanged(now as string, ended = false as boolean)
    if m.accountKey = now then return
    m.accountKey = now
    m.library = invalid
    m.homeLists = invalid
    m.curated = invalid
    m.home.at = 0
    if m.task <> invalid and (m.task.params.homeLists = true or m.task.params.kind = "curate") then MuS_StopTask()
    page = MuS_Page()
    if page = invalid then return
    if page.kind = "home" then MuS_Home()
    if MuS_AccountPage(page) then MuS_StopTask()
    for i = m.pages.Count() - 1 to 1 step -1
        if MuS_AccountPage(m.pages[i]) then m.pages.Delete(i)
    end for
    if MuS_AccountPage(page)
        m.topAt = 2
        MuS_Push({ kind: "library", id: "", tab: "playlists", ended: ended })
    end if
end sub

sub MuS_OpenTab(kind as string)
    if MuS_Page().kind = kind then return
    MuS_Leaving()
    MuS_StopTask()
    while m.pages.Count() > 1
        m.pages.Pop()
    end while
    saved = m.explore
    if kind = "library" then saved = m.library
    if kind = "discover" then saved = m.discover
    if saved = invalid
        MuS_Push({ kind: kind, id: "", tab: "playlists" })
        return
    end if
    m.pages.Push(saved)
    m.pageSerial = ToInt(m.pageSerial, 0) + 1
    m.zone = "top"
    m.barAt = saved.barAt
    if saved.loaded = true then MuS_Draw(true) else MuS_Load()
end sub

function MuS_AskPage(page as object, token = "" as string) as object
    if MuS_AccountPage(page)
        expected = "song"
        filter = ""
        if page.kind = "artist" then expected = "artist-detail"
        if page.kind = "album" then expected = "album-detail"
        if page.kind = "library"
            filter = page.tab
            expected = Left(filter, Len(filter) - 1)
        end if
        kind = "own"
        if token <> "" then kind = "ownmore"
        return { kind: kind, pid: m.musicPid, key: m.accountKey, id: page.id, tab: filter, expected: expected, token: token }
    end if
    return { kind: page.kind, id: page.id, query: Str_Of(page.query), tab: Str_Of(page.tab), params: Str_Of(page.params) }
end function

sub MuS_ExploreRows(root as object, page as object)
    for each s in page.shelves
        if s.items[0].kind = "mood"
            MuS_Grid(root, s.t, s.items, "mood", 4)
        else
            MuS_Cards(root, s.t, s.items)
        end if
    end for
    MuS_Cards(root, "", page.items)
end sub

sub MuS_Grid(root as object, title as string, items as object, look as string, columns as integer)
    row = invalid
    for each it in items
        if row = invalid or row.getChildCount() >= columns
            row = MuS_Row(root, title, look)
            title = ""
        end if
        MuS_Node(row, it, look)
    end for
end sub

sub MuS_LibraryRows(root as object, page as object)
    if page.tab = "playlists" then MuS_Cards(root, L("Tus listas de reproducción"), MuS_LocalCards())
    if m.accountKey = "" then return
    recent = []
    if page.sortMode = 3 then recent = MuSt_List("Recent")
    items = Mu_LibraryView(page.items, ToInt(page.sortMode, 0), "", recent)
    if page.tab = "songs"
        MuS_Lines(root, "", items, true)
        return
    end if
    cards = []
    if page.tab = "playlists"
        liked = Mu_Item("playlist", "VLLM", L("Música que me gusta"))
        liked.own = true
        liked.tint = "0x512C82FF"
        cards.Push(liked)
    end if
    cards.Append(items)
    if page.listMode = true then MuS_Lines(root, "", cards, false) else MuS_Grid(root, "", cards, "card", 5)
end sub

sub MuS_AppendPage(page as object, items as object, from as integer)
    if page.kind <> "library" or page.tab = "songs"
        MuS_Lines(m.rows.content, "", items, page.kind <> "search", from)
        return
    end if
    root = m.rows.content
    row = invalid
    if root.getChildCount() > 0 then row = root.getChild(root.getChildCount() - 1)
    for each it in items
        if row = invalid or row.getChildCount() >= 5 then row = MuS_Row(root, "", "card")
        MuS_Node(row, it, "card")
    end for
end sub
