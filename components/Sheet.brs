sub Sheet_Open(cfg as object, handler as string, data as dynamic)
    hideExpanded()
    m.sheetHandler = handler
    m.sheetData = data
    if Left(handler, 4) = "live" or Left(handler, 6) = "sports" then cfg.side = true
    m.sheet.config = Str_CleanDeep(cfg, true)
    m.sheet.visible = true
    m.sheet.setFocus(true)
end sub

sub Sheet_Close()
    if m.sheetHandler = "personalLoading" then Personal_Cancel()
    m.sheet.visible = false
    m.sheet.setFocus(false)
    m.sheetHandler = ""
    focusCurrent()
end sub

sub onSheetClosed()
    m.lastAct = "onSheetClosed"
    if not m.sheet.visible then return
    if m.sheetHandler = "srcForm" then Source_FormCancel()
    if m.sheetHandler = "srcBox"
        Source_FormShow()
        return
    end if
    if m.sheetHandler = "message" and Bool_Of(m.exitAfterDialog, false) then m.top.exitApp = true
    if m.sheetHandler = "commentRead" or m.sheetHandler = "episodeComments" then EpisodeComments_Cancel()
    if m.sheetHandler = "commentRead" and ToInt(m.sheetData.episode, 0) > 0
        EpisodeComments_List(m.sheetData)
        return
    end if
    if Left(Str_Of(m.sheetHandler), 5) = "colTv" and ColSearch_Choose(m.sheetHandler, "cancel", m.sheetData) then return
    if m.sheetHandler = "shufflePreview"
        Shuffle_Open()
        return
    end if
    Sheet_Close()
end sub

sub onSheetChosen()
    m.lastAct = "onSheetChosen"
    if not m.sheet.visible then return
    choice = m.sheet.chosen
    handler = Str_Of(m.sheetHandler)
    data = m.sheetData
    m.sheet.visible = false
    m.sheet.setFocus(false)
    m.sheetHandler = ""
    if handler = "autoScope"
        if choice = "default" then choice = ""
        if choice = "" or choice = "all" or choice = "addons" then St_SetPref("autoplayLocalScope", choice)
        refreshSettings()
        focusCurrent()
        return
    end if
    if Conn_Sheet(handler, choice, data) then return
    if Live_Sheet(handler, choice, data) then return
    if SSync_Sheet(handler, choice, data) then return
    if Cal_SelectionSheet(handler, choice, data) then return
    if Prof_ParitySheet(handler, choice, data) then return
    if NuTube_Sheet(handler, choice, data) then return
    if Music_Sheet(handler, choice, data) then return
    if VodUi_Sheet(handler, choice, data) then return
    if BrowseVod_Sheet(handler, choice) then return
    if Ol_Sheet(handler, choice, data) then return
    if BrowseLib_Sheet(handler, choice, data) then return
    if handler = "personBio"
        if choice = "next"
            Person_Bio(data + 1)
        else if choice = "prev"
            Person_Bio(data - 1)
        else
            focusCurrent()
        end if
        return
    end if
    if Personal_Choose(handler, choice, data) then return
    if SearchSuggest_Choose(handler, choice, data) then return
    if ColTv_Choose(handler, choice, data) then return
    if Comment_Choose(handler, choice, data) then return
    if Shuffle_Choose(handler, choice, data) then return
    if Prof_MenuChosen(handler, choice, data) then return
    if Prof_WelcomeChosen(handler, choice) then return
    if Prof_ExtraChosen(handler, choice, data) then return
    if Profile_Chosen(handler, choice, data) then return
    if handler = "homeHideTitle"
        if choice = "yes" then Home_HideTitle(data.item) else focusCurrent()
    else if handler = "cw"
        Options_RunContinue(choice, data)
    else if handler = "poster"
        Options_RunPoster(choice, data)
    else if handler = "party"
        Party_RunMenu(choice)
    else if handler = "rateSource"
        if choice <> ""
            integ = St_Integrations()
            integ["rateSource"] = choice
            if choice = "off" then integ["rateSource"] = ""
            St_SaveIntegrations(integ)
            refreshSettings()
            Rate_Refresh(true)
        end if
        focusCurrent()
    else if handler = "moreSource"
        if choice <> ""
            St_SetPref("moreSource", choice)
            m.metaCache = {}
            refreshSettings()
        end if
        focusCurrent()
    else if handler = "rate"
        Rate_Choose(choice, data)
    else if handler = "tracking"
        Tracking_Chosen(choice, data)
    else if handler = "langPick"
        if choice <> "" and data <> invalid
            St_SetPref(data.pref, choice)
            if data.pref = "tmdbLanguage" then m.metaCache = {}
            refreshSettings()
        end if
        focusCurrent()
    else if handler = "subStyleReset"
        if choice = "reset"
            Set_ResetCaptionStyle()
            refreshSettings()
        end if
        focusCurrent()
    else if handler = "heroCats"
        HeroCats_Toggle(choice)
    else if handler = "accentPick"
        if choice = "custom"
            Accent_Custom()
            return
        end if
        Accent_Apply(choice)
        focusCurrent()
    else if handler = "accentCustom"
        if choice = "hex"
            showKeyboard("accentHex", L("Código del color, por ejemplo FF5CA8"), UCase(Str_Of(m.prefs.accent)), {})
            return
        end if
        Accent_Apply(choice)
        focusCurrent()
    else if handler = "uiLangPick"
        if choice <> ""
            UiLang_Apply(choice)
        else
            focusCurrent()
        end if
    else if handler = "discoverPick"
        chip = ""
        if data <> invalid then chip = Str_Of(data.chip)
        Disc_Chosen(chip, choice)
    else if handler = "message"
        if Bool_Of(m.exitAfterDialog, false) then m.top.exitApp = true
        focusCurrent()
    else
        focusCurrent()
    end if
end sub

function Options_FocusedItem() as dynamic
    rows = activeRows()
    if rows = invalid or not rows.isInFocusChain() then return invalid
    focus = rows.rowItemFocused
    item = getRowItem(rows, focus)
    if item = invalid then return invalid
    row = rows.content.getChild(focus[0])
    return { item: item, row: row, rows: rows, cw: Cw_IsRow(row) }
end function

function Options_Open() as boolean
    target = Options_FocusedItem()
    if target = invalid then return false
    item = target.item
    if item.itemType = "folder" and item.hasField("channelKey") and Str_Of(item.channelKey) <> "" then return Live_HomeSheet(item)
    if item.itemType = "folder" or item.itemType = "seeall" then return false
    if target.cw
        items = [{ id: "details", label: L("Ir a detalles") }]
        if Str_Of(St_Pref("autoplayMode")) <> "manual" or Bool_Of(St_Pref("reuseLink"), false) then items.Push({ id: "manual", label: L("Reproducir manualmente") })
        items.Push({ id: "restart", label: L("Empezar desde el principio") })
        items.Push({ id: "watched", label: L("Marcar como visto") })
        items.Push({ id: "remove", label: L("Eliminar") })
        Sheet_Open({ title: item.title, subtitle: L("Elige qué hacer con este elemento."), items: items, style: "tv" }, "cw", target)
        return true
    end if
    items = [{ id: "details", label: L("Ir a detalles") }]
    if Personal_Available() and (Left(item.metaId, 2) = "tt" or Left(item.metaId, 5) = "tmdb:") then items.Push({ id: "manageLists", label: L("Administrar listas") })
    if St_InLibrary(item.metaId)
        items.Push({ id: "library", label: L("Eliminar de biblioteca") })
    else
        items.Push({ id: "library", label: L("Añadir a biblioteca") })
    end if
    if m.page = "home" and Home_TitleKey(item.itemType, item.metaId) <> "" then items.Push({ id: "hidehome", label: L("Ocultar del inicio") })
    kind = LCase(item.itemType)
    if kind = "movie" or kind = "series" or kind = "tv"
        if St_IsWatched(item.metaId)
            items.Push({ id: "watched", label: L("Marcar como no visto") })
        else
            items.Push({ id: "watched", label: L("Marcar como visto") })
        end if
    end if
    if Left(Str_Of(item.metaId), 4) = "iptv" then items.Push({ id: "fixmatch", label: L("Corregir coincidencia") })
    Sheet_Open({ title: item.title, subtitle: L("Acciones del título"), items: items, style: "tv" }, "poster", target)
    return true
end function

sub Options_RunContinue(choice as string, target as object)
    item = target.item
    if choice = "details"
        openDetails(item)
    else if choice = "manual"
        openDetails(item)
        m.details.visible = false
        m.ctx.direct = true
        m.ctx.forceManual = true
        runDetailAction("play")
    else if choice = "restart"
        openDetails(item)
        m.details.visible = false
        m.ctx.direct = true
        m.ctx.restartSame = true
        runDetailAction("restart")
    else if choice = "watched"
        Cw_MarkWatched(item)
    else if choice = "remove"
        St_RemoveProgress(item.metaId)
        refreshContinueRow()
        if m.page = "library" then buildLibrary()
        focusCurrent()
    else
        focusCurrent()
    end if
end sub

sub Options_RunPoster(choice as string, target as object)
    pt = CreateObject("roTimespan")
    m.lastAct = "Options_RunPoster"
    Options_RunPoster_Run(choice, target)
    Perf_Log("Options_RunPoster", pt)
end sub

sub Options_RunPoster_Run(choice as string, target as object)
    item = target.item
    if choice = "details"
        openDetails(item)
        return
    end if
    if choice = "manageLists"
        Personal_Open(item.metaId, item.itemType)
        return
    end if
    if choice = "hidehome"
        Sheet_Open({ title: item.title, items: [{ id: "no", label: L("Cancelar") }, { id: "yes", label: L("Ocultar del inicio"), danger: true }], side: true }, "homeHideTitle", target)
        return
    end if
    if choice = "fixmatch"
        VodUi_FixStart(item)
        return
    end if
    if choice = "library"
        poster = Details_Poster(item)
        entry = { id: item.metaId, kind: item.itemType, name: item.title, poster: poster }
        meta = m.metaCache[item.metaId]
        if type(meta) = "roAssociativeArray"
            entry.released = Str_Any(meta.releaseInfo)
            entry.genres = meta.genres
        end if
        added = St_ToggleLibrary(entry)
        if added then Toast_Show(L("Agregado a Mi lista.")) else Toast_Show(L("Quitado de Mi lista."))
        if m.page = "library" then buildLibrary()
    else if choice = "watched"
        Watched_Toggle(item)
    end if
    focusCurrent()
end sub

sub Cw_MarkWatched(item as object)
    kind = LCase(item.itemType)
    if kind = "tv" then kind = "series"
    s = -1
    e = -1
    if item.hasField("cwSeason") then s = item.cwSeason
    if item.hasField("cwEpisode") then e = item.cwEpisode
    if s < 0 or e <= 0
        found = CreateObject("roRegex", ":(\d+):(\d+)$", "").Match(Str_Of(item.videoId))
        if found.Count() > 2
            s = found[1].ToInt()
            e = found[2].ToInt()
        end if
    end if
    entry = { id: item.metaId, kind: kind, title: item.title, season: invalid, episode: invalid }
    if kind = "series" and s >= 0 and e > 0
        entry.season = s
        entry.episode = e
    end if
    St_SetWatched([entry], true)
    St_RemoveProgress(item.metaId)
    refreshContinueRow()
    if m.page = "library" then buildLibrary()
    Toast_Show(L("Marcado como visto."))
    focusCurrent()
end sub

sub Watched_Toggle(item as object)
    id = item.metaId
    watched = not St_IsWatched(id)
    kind = LCase(item.itemType)
    if kind = "tv" then kind = "series"
    entries = [{ id: id, kind: kind, title: item.title, season: invalid, episode: invalid }]
    if kind = "series"
        meta = m.metaCache[id]
        if meta <> invalid and type(meta.videos) = "roArray"
            for each v in meta.videos
                if type(v) = "roAssociativeArray" and ToInt(v.season, 0) > 0 and ToInt(v.episode, 0) > 0
                    entries.Push({ id: id, kind: kind, title: item.title, season: ToInt(v.season, 0), episode: ToInt(v.episode, 0) })
                end if
            end for
        end if
    end if
    St_SetWatched(entries, watched)
    if watched
        St_RemoveProgress(id)
        refreshContinueRow()
        Toast_Show(L("Marcado como visto."))
    else
        Toast_Show(L("Marcado como no visto."))
    end if
    Watched_Refresh(id, watched)
end sub

sub Watched_Refresh(id as string, watched as boolean)
    for each rows in [m.homeRows, m.libraryRows, m.searchRows]
        root = rows.content
        if root <> invalid
            for i = 0 to root.getChildCount() - 1
                row = root.getChild(i)
                for j = 0 to row.getChildCount() - 1
                    it = row.getChild(j)
                    if it.hasField("metaId") and it.metaId = id and it.hasField("watched") then it.watched = watched
                end for
            end for
        end if
    end for
end sub

sub Home_HideTitle(item as object)
    key = Home_TitleKey(item.itemType, item.metaId)
    if key = "" then return
    found = Home_HiddenTitles()
    found[key] = true
    St_Set("hiddenHomeTitles_" + St_ActiveProfile().id, found)
    loadHome()
end sub

' Only there while something is hidden: the way to bring it back.
sub Home_HiddenRow(layout as object)
    n = Home_HiddenTitles().Count()
    if n > 0 then layout.rows.Push(Set_Row("hiddenTitles", L("Volver a mostrar los títulos ocultos"), L("Regresa al inicio los títulos que ocultaste en este perfil."), n.ToStr()))
end sub

sub Home_ShowHidden()
    St_Set("hiddenHomeTitles_" + St_ActiveProfile().id, {})
    refreshSettings()
    loadHome()
    Toast_Show(L("Los títulos ocultos volvieron al inicio"))
end sub
