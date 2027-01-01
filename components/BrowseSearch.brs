sub BrowseSearch_Init()
    m.searchRetry = m.top.findNode("searchRetry")
    m.searchRetry.observeField("event", "onBrowseSearchRetry")
    m.searchRetry.buttons = [{ id: "retry", label: L("Reintentar"), w: 320 }]
    m.searchField = m.top.findNode("browseSearchField")
    m.searchFieldText = m.top.findNode("browseSearchFieldText")
    m.searchClear = m.top.findNode("browseSearchClear")
    m.searchFieldRing = m.top.findNode("browseSearchFieldRing")
    m.searchClearRing = m.top.findNode("browseSearchClearRing")
    m.searchDiscoverRing = m.top.findNode("browseSearchDiscoverRing")
    m.searchKeyboardLayer = m.top.findNode("browseSearchKeyboardLayer")
    m.searchEditing = false
    m.recent.unobserveField("event")
    m.recent.observeField("event", "onBrowseSearchRecent")
    BrowseSearch_Paint()
end sub

sub BrowseSearch_Enter()
    m.searchEditing = false
    m.searchFocus = "field"
    Recent_Refresh()
    if Len(m.keyboard.text.Trim()) < 2 then BrowseSearch_Idle()
    BrowseSearch_Paint()
end sub

sub BrowseSearch_Idle()
    if m.recent.visible then return
    title = L("Empieza a buscar")
    if Disc_Where() = "off" then title = L("Descubrir está desactivado")
    m.searchStatus.text = title + Chr(10) + L("Escribe al menos 2 caracteres")
    m.searchStatus.visible = true
end sub

sub BrowseSearch_Paint()
    q = Str_Of(m.keyboard.text)
    hint = L("Buscar películas y series")
    if m.manifests.Count() = 0 and m.nav.vod
        hint = L("Buscar bajo demanda")
        if m.nav.live then hint = L("Buscar canales, programas y contenido bajo demanda")
    else if m.manifests.Count() = 0 and m.nav.live
        hint = L("Buscar canales y programas")
    end if
    Cjk_Text(m.searchFieldText, q)
    m.searchFieldText.color = "0xFFFFFFFF"
    if q = ""
        Cjk_Text(m.searchFieldText, hint)
        m.searchFieldText.color = "0xB0B0B0FF"
    end if
    start = 0
    if m.discoverButton.visible then start = 90
    m.searchField.translation = [start, 0]
    width = 1732 - start
    if q <> "" then width = width - 90
    m.searchFieldText.width = width - 56
    m.searchFieldRing.width = width + 8
    m.top.findNode("browseSearchFieldFill").width = width
    m.searchClear.visible = q <> ""
    m.searchKeyboardLayer.visible = m.searchEditing and m.page = "search"
    focus = m.area = "page" and m.page = "search" and not overlayOpen() and not m.searchEditing
    m.searchFieldRing.visible = focus and m.searchFocus = "field"
    m.searchClearRing.visible = focus and m.searchFocus = "clear"
    m.searchDiscoverRing.visible = focus and m.searchFocus = "button"
    for each ring in [m.searchFieldRing, m.searchClearRing, m.searchDiscoverRing]
        ring.blendColor = Mui_Color("accent")
    end for
end sub

sub BrowseSearch_Focus()
    if not m.searchEditing and (m.searchFocus = "keyboard" or (m.searchFocus = "recent" and not m.recent.visible)) then m.searchFocus = "field"
    if m.searchFocus = "clear" and not m.searchClear.visible then m.searchFocus = "field"
    if m.searchFocus = "button" and not m.discoverButton.visible then m.searchFocus = "field"
    if m.searchFocus = "results" and not searchHasResults() then m.searchFocus = "field"
    BrowseSearch_Paint()
    if m.searchEditing
        m.keyboard.setFocus(true)
    else if m.searchFocus = "retry" and m.searchRetry.visible
        m.searchRetry.setFocus(true)
    else if m.searchFocus = "results" and searchHasResults()
        m.searchRows.setFocus(true)
    else if m.searchFocus = "recent" and m.recent.visible
        m.recent.setFocus(true)
    else if m.searchFocus = "button" and m.discoverButton.visible
        m.discoverButton.setFocus(true)
    else if m.searchFocus = "clear"
        m.searchClear.setFocus(true)
    else
        if m.searchFocus <> "results" then m.searchFocus = "field"
        m.searchField.setFocus(true)
    end if
end sub

sub BrowseSearch_Below()
    m.searchEditing = false
    m.searchFocus = "field"
    if searchHasResults() and m.searchRows.visible
        m.searchFocus = "results"
        if Str_Of(m.lastQuery) <> "" then St_AddSearch(m.lastQuery)
    else if m.searchRetry.visible
        m.searchFocus = "retry"
    else if m.recent.visible
        m.searchFocus = "recent"
    end if
    BrowseSearch_Focus()
end sub

function searchKey(key as string) as boolean
    if m.searchEditing
        if key <> "back" and key <> "down" and key <> "enter" then return false
        m.searchEditing = false
        m.searchFocus = "field"
        if key = "back"
            BrowseSearch_Focus()
        else
            q = m.keyboard.text.Trim()
            if Len(q) >= 2 and q <> m.lastQuery then runSearch(q)
            BrowseSearch_Below()
            if key = "down" then SearchSuggest_Show()
        end if
        return true
    end if
    if m.searchRetry.hasFocus()
        if key = "back" or key = "left"
            m.searchFocus = "field"
            BrowseSearch_Focus()
            return true
        end if
        return false
    end if
    if m.searchRows.hasFocus() or m.recent.hasFocus()
        first = not m.searchRows.hasFocus()
        if not first then first = m.searchRows.rowItemFocused[0] = 0
        if (key = "up" and first) or key = "left" or key = "back"
            m.searchFocus = "field"
            BrowseSearch_Focus()
            return true
        end if
        return false
    end if
    if key = "down"
        BrowseSearch_Below()
    else if key = "OK"
        if m.discoverButton.hasFocus()
            showPage("discover")
        else if m.searchClear.hasFocus()
            m.searchFocus = "field"
            m.keyboard.text = ""
            BrowseSearch_Focus()
        else
            m.searchEditing = true
            m.searchFocus = "keyboard"
            BrowseSearch_Focus()
        end if
    else if key = "left"
        if m.searchClear.hasFocus()
            m.searchFocus = "field"
        else if m.searchField.hasFocus() and m.discoverButton.visible
            m.searchFocus = "button"
        else
            focusNav()
        end if
        if m.area = "page" then BrowseSearch_Focus() else BrowseSearch_Paint()
    else if key = "right"
        if m.discoverButton.hasFocus()
            m.searchFocus = "field"
        else if m.searchClear.visible
            m.searchFocus = "clear"
        end if
        BrowseSearch_Focus()
    else if key = "back"
        focusNav()
        BrowseSearch_Paint()
    else
        return false
    end if
    return true
end function

function BrowseDiscover_Key(key as string) as boolean
    if m.discoverRows.hasFocus() and key = "up" and m.discoverRows.rowItemFocused[0] > 0 then return false
    if m.discoverRows.hasFocus() and (key = "back" or key = "up")
        m.discFocus = "bar"
        Disc_Focus()
        return true
    end if
    return Disc_Key(key)
end function

sub onBrowseSearchRecent()
    ev = m.recent.event
    if ev = invalid or m.page <> "search" then return
    if ev.type = "clear"
        St_ClearSearches()
    else if ev.type = "remove"
        St_RemoveSearch(Str_Of(ev.query))
    else if ev.type = "search"
        q = Str_Of(ev.query)
        St_AddSearch(q)
        m.keyboard.text = q
        runSearch(q)
        m.searchFocus = "results"
        return
    end if
    Recent_Refresh()
    if not m.recent.visible
        m.searchFocus = "field"
        BrowseSearch_Idle()
        BrowseSearch_Focus()
    end if
end sub

sub onBrowseSearchRetry()
    if m.page <> "search" or not m.searchRetry.visible then return
    choice = m.searchRetry.event
    if choice = "retry" or choice = "up"
        m.searchFocus = "field"
        if choice = "retry" then runSearch(Str_Of(m.lastQuery))
        BrowseSearch_Focus()
    end if
end sub
