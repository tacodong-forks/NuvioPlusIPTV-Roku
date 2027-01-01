sub init()
    L_Texts(["trailerHint"])
    m.hero = m.top.findNode("hero")
    m.crewLabel = m.top.findNode("crewLabel")
    m.hero.findNode("backdrop").width = 1932
    m.hero.translation = [-12, 0]
    for each id in ["logo", "title", "description", "metaRow", "ratingsRow", "fadeBottom", "fadeLeft"]
        m[id] = m.hero.findNode(id)
    end for
    if m.logo <> invalid then m.logo.observeField("loadStatus", "Det_Logo")
    m.buttonRow = m.top.findNode("buttonRow")
    m.statusLabel = m.top.findNode("statusLabel")
    m.buttons = []
    m.index = 0
    m.top.observeField("focusedChild", "Det_Focus")
    m.video = m.top.findNode("trailerVideo")
    m.trailerHint = m.top.findNode("trailerHint")
    m.trailerTimer = m.top.findNode("trailerTimer")
    m.trailerTimer.observeField("fire", "startTrailer")
    m.video.observeField("state", "onTrailerState")
    m.top.observeField("visible", "onVisible")
    m.page = m.top.findNode("page")
    m.lower = m.top.findNode("lower")
    m.zone = "buttons"
    m.seasonIndex = 0
    m.epIndex = 0
    m.castIndex = 0
    m.tabIndex = 0
    m.tabNodes = []
    m.tabs = []
    m.orgNodes = []
    m.orgIndex = 0
    m.seasonNodes = []
    m.castNodes = []
    m.epGroup = invalid
    m.castGroup = invalid
    m.commentGroup = invalid
    m.commentNodes = []
    m.rowCache = {}
    m.epPool = []
    m.commentIndex = 0
    m.layoutInfo = { seasonsY: -1, episodesY: -1, castY: -1 }
    m.relatedClip = invalid
    m.opts = m.top.findNode("epOpts")
    m.optIndex = 0
    m.optActions = []
end sub

sub onTrailer()
    m.global.setField("uiAct", "DetailsScreen.onTrailer")
    stopTrailer()
    t = m.top.trailer
    if t = invalid or Str_Of(t.url) = "" then return
    delay = ToInt(t.delay, 7)
    if delay < 1 then delay = 1
    m.trailerTimer.duration = delay
    m.trailerTimer.control = "start"
end sub

sub startTrailer()
    m.global.setField("uiAct", "DetailsScreen.startTrailer")
    if m.trClip = invalid then Tr_Start(m.top.trailer, false)
end sub

function Tr_Allowed() as boolean
    return m.top.visible and m.top.isInFocusChain() and not m.opts.visible and m.zone = "buttons"
end function

sub onTrailerState()
    if m.global.hasField("uiAct") then m.global.setField("uiAct", "DetailsScreen.onTrailerState")
    state = m.video.state
    if Tr_State(state) then return
    if state = "playing"
        m.video.visible = true
        m.hero.videoMode = true
        m.hero.visible = false
        m.crewLabel.visible = false
        m.lower.visible = false
        m.buttonRow.visible = false
        m.statusLabel.visible = false
        m.trailerHint.visible = true
        m.top.trailerPlaying = true
    end if
end sub

sub stopTrailer()
    m.trailerTimer.control = "stop"
    Tr_Stop()
    Tr_Ended(false)
end sub

sub Tr_Ended(failed as boolean)
    m.video.visible = false
    m.hero.videoMode = false
    m.hero.visible = true
    m.crewLabel.visible = true
    m.lower.visible = true
    m.buttonRow.visible = true
    m.statusLabel.visible = true
    m.trailerHint.visible = false
    m.top.trailerPlaying = false
end sub

sub onVisible()
    if m.global.hasField("uiAct") then m.global.setField("uiAct", "DetailsScreen.onVisible")
    if not m.top.visible then stopTrailer()
end sub

sub onFocusIndex()
    m.global.setField("uiAct", "DetailsScreen.onFocusIndex")
    m.index = m.top.focusIndex
    if m.index < 0 or m.index >= m.buttons.Count() then m.index = 0
    m.zone = "buttons"
    paintLower()
    paint()
end sub

sub render()
    m.global.setField("uiAct", "DetailsScreen.render")
    d = m.top.data
    m.hero.data = d
    Det_HeroLayout()
end sub

sub Det_HeroLayout()
    if m.description = invalid then return
    m.title.translation = [160, 442]
    m.title.width = 1039
    m.ratingsRow.translation = [160, 802]
    m.description.setFields({ translation: [160, 832], width: 1039, height: 116, maxLines: 3 })
    m.metaRow.translation = [160, 985]
    m.fadeLeft.width = 1498
    m.fadeBottom.translation = [0, 410]
    m.fadeBottom.height = 670
    Det_Logo()
end sub

sub Det_Logo()
    if m.logo = invalid or m.logo.loadStatus <> "ready" then return
    w = m.logo.bitmapWidth
    h = m.logo.bitmapHeight
    if w <= 0 or h <= 0 then return
    k = 692.0 / w
    if h * k > 200 then k = 200.0 / h
    m.logo.setFields({ width: Int(w * k), height: Int(h * k), translation: [160, 592 - Int(h * k)] })
end sub

sub onExtra()
    m.global.setField("uiAct", "DetailsScreen.onExtra")
    ex = m.top.extra
    m.lower.removeChildrenIndex(m.lower.getChildCount(), 0)
    m.seasonNodes = []
    m.castNodes = []
    m.orgNodes = []
    m.tabNodes = []
    m.epGroup = invalid
    m.castGroup = invalid
    m.commentGroup = invalid
    m.commentNodes = []
    m.rowCache = {}
    m.epPool = []
    m.commentIndex = 0
    m.layoutInfo = { seasonsY: -1, episodesY: -1, castY: -1 }
    m.relatedClip = invalid
    Cjk_Text(m.crewLabel, "")
    if ex = invalid
        m.zone = "buttons"
        m.page.translation = [0, 0]
        return
    end if
    Cjk_Text(m.crewLabel, Str_Of(ex.crew))
    m.seasonPosterMode = false
    y = 16
    seasons = ex.seasons
    if type(seasons) = "roArray" and seasons.Count() > 0
        if ex.seasonIndex <> invalid and not Bool_Of(ex.keep, false) then m.seasonIndex = ex.seasonIndex
        if m.seasonIndex >= seasons.Count() then m.seasonIndex = 0
        m.layoutInfo.seasonsY = y
        clip = Det_Clip(148, y, 1732, 346)
        chips = clip.createChild("Group")
        x = 0
        m.seasonPosterMode = Bool_Of(ex.seasonPosters, false)
        for i = 0 to seasons.Count() - 1
            if m.seasonPosterMode
                m.seasonNodes.Push(Season_PosterNode(chips, seasons[i], x))
                x = x + 232
            else
                chip = Mui_Box(chips, "pkg:/images/pill40.9.png")
                chip.g.translation = [x, 0]
                lbl = chip.g.createChild("Label")
                Iptv_SetFont(lbl, 32, false)
                lbl.height = 72
                lbl.vertAlign = "center"
                lbl.translation = [40, 0]
                Cjk_Text(lbl, Str_Of(seasons[i].label))
                w = Int(lbl.boundingRect().width)
                if w = 0 then w = Len(lbl.text) * 16
                chip.x = x
                chip.w = w + 80
                chip.label = lbl
                Mui_SizeBox(chip, chip.w, 72)
                m.seasonNodes.Push(chip)
                x = x + w + 112
            end if
        end for
        m.chips = chips
        m.chipOff = 0
        y = y + 104
        if m.seasonPosterMode then y = y + 246
        m.layoutInfo.episodesY = y
        clip = Det_Clip(148, y, 1732, 426)
        m.epGroup = clip.createChild("Group")
        buildEpisodes()
        y = y + 446
    end if
    if not Bool_Of(ex.keep, false)
        m.tabIndex = 0
        m.castIndex = 0
    end if
    m.tabs = []
    if type(ex.cast) = "roArray" and ex.cast.Count() > 0 then m.tabs.Push({ id: "cast", label: L("Creadores y reparto") })
    if type(ex.moreLike) = "roArray" and ex.moreLike.Count() > 0 then m.tabs.Push({ id: "more", label: L("Más como esto") })
    for each b in m.buttons
        if b.id = "trailer" then m.tabs.Push({ id: "trailer", label: L("Tráiler") })
    end for
    if type(ex.collection) = "roAssociativeArray" and type(ex.collection.items) = "roArray" and ex.collection.items.Count() > 0
        name = Str_Of(ex.collection.name)
        if name = "" then name = L("Colección")
        m.tabs.Push({ id: "coll", label: name })
    end if
    m.tabNodes = []
    if m.tabs.Count() > 0
        if m.tabIndex = invalid or m.tabIndex >= m.tabs.Count() then m.tabIndex = 0
        m.layoutInfo.castY = y
        tabsClip = Det_Clip(148, y, 1732, 82)
        m.tabsStrip = tabsClip.createChild("Group")
        tabsBox = m.tabsStrip
        x = 0
        for i = 0 to m.tabs.Count() - 1
            chip = Mui_Box(tabsBox, "pkg:/images/pill60.9.png")
            chip.g.translation = [x, 0]
            lbl = chip.g.createChild("Label")
            Iptv_SetFont(lbl, 28, true)
            lbl.setFields({ height: 60, vertAlign: "center", translation: [30, 0], text: m.tabs[i].label })
            w = Int(lbl.boundingRect().width)
            if w < 10 then w = Len(lbl.text) * 15
            if w > 700 then w = 700
            lbl.width = w
            chip.label = lbl
            chip.x = x
            chip.w = w + 60
            Mui_SizeBox(chip, chip.w, 60)
            m.tabNodes.Push(chip)
            x = x + w + 76
        end for
        y = y + 96
        m.relatedClip = Det_Clip(148, y, 1732, 372)
        buildRow()
        y = y + 388
    end if
    if type(ex.comments) = "roArray" and ex.comments.Count() > 0
        m.layoutInfo.commentsY = y
        heading = m.lower.createChild("Label")
        heading.setFields({ text: L("Comentarios"), translation: [148, y], width: 1732, font: "font:MediumBoldSystemFont" })
        clip = Det_Clip(148, y + 64, 1732, 470)
        m.commentGroup = clip.createChild("Group")
        for i = 0 to ex.comments.Count() - 1
            Comment_Node(ex.comments[i], i)
        end for
        y = y + 554
    end if
    Companies_Build(ex, y)
    if m.castIndex >= m.castNodes.Count() then m.castIndex = 0
    if m.zone = "seasons" and m.seasonNodes.Count() = 0 then m.zone = "buttons"
    if m.zone = "episodes" and Det_EpisodeCount() = 0 then m.zone = "buttons"
    if m.zone = "cast" and m.castNodes.Count() = 0 then m.zone = "buttons"
    if m.zone = "tabs" and m.tabNodes.Count() = 0 then m.zone = "buttons"
    if m.zone = "comments" and m.commentNodes.Count() = 0 then m.zone = "buttons"
    if m.zone = "orgs" and m.orgNodes.Count() = 0 then m.zone = "buttons"
    if m.orgIndex >= m.orgNodes.Count() then m.orgIndex = 0
    paintLower()
end sub

function Det_Clip(x as integer, y as integer, w as integer, h as integer) as object
    clip = m.lower.createChild("Group")
    clip.translation = [x, y]
    clip.clippingRect = [-6, -6, w + 6, h + 6]
    return clip
end function

sub buildEpisodes()
    if m.epGroup = invalid then return
    m.episodes = m.top.extra.seasons[m.seasonIndex].episodes
    if type(m.episodes) <> "roArray" then m.episodes = []
    if m.epIndex >= m.episodes.Count() then m.epIndex = 0
    m.epFirst = -1
    Det_PaintEpisodes()
end sub

function Det_NewEpisode() as object
    g = m.epGroup.createChild("Group")
    frame = g.createChild("Poster")
    frame.setFields({ uri: "pkg:/images/card.9.png", width: 640, height: 414, blendColor: "0x242424FF" })
    pic = g.createChild("Poster")
    pic.setFields({ width: 640, height: 414, loadWidth: 640, loadHeight: 414, loadDisplayMode: "scaleToZoom" })
    fade = g.createChild("Poster")
    fade.setFields({ uri: "pkg:/images/grad_bottom.png", width: 640, height: 290, translation: [0, 124], loadDisplayMode: "scaleToFill" })
    Mask_Caps(g, 640, 414, 24, "0x0C0C0FFF", true)
    ring = g.createChild("Poster")
    ring.setFields({ uri: "pkg:/images/iring.9.png", width: 640, height: 414, visible: false, blendColor: m.top.accent })
    track = g.createChild("Rectangle")
    track.setFields({ translation: [32, 397], width: 576, height: 5, color: "0xFFFFFF40" })
    bar = g.createChild("Rectangle")
    bar.setFields({ translation: [32, 397], height: 5, color: m.top.accent })
    checked = g.createChild("Poster")
    checked.setFields({ uri: "pkg:/images/ic_check.png", width: 32, height: 32, translation: [576, 24], blendColor: m.top.accent })
    title = g.createChild("Label")
    title.setFields({ font: "font:MediumBoldSystemFont", width: 576, height: 54, vertAlign: "bottom" })
    title.font.size = 44
    body = g.createChild("Label")
    body.setFields({ font: "font:SmallSystemFont", width: 576, wrap: true, maxLines: 3, color: "0xE0E0E0FF" })
    body.font.size = 30
    info = g.createChild("Label")
    info.setFields({ font: "font:SmallSystemFont", translation: [32, 352], width: 576, height: 32, color: "0xD0D0D0FF" })
    info.font.size = 24
    return { g: g, pic: pic, ring: ring, track: track, bar: bar, checked: checked, title: title, body: body, info: info }
end function

sub Det_PaintEpisodes()
    if m.epGroup = invalid or m.episodes = invalid then return
    first = Det_First(m.epIndex, 2)
    if first <> m.epFirst
        m.epFirst = first
        hide = Bool_Of(m.top.extra.hideSpoilers, false)
        for slot = 0 to 2
            if slot = m.epPool.Count() then m.epPool.Push(Det_NewEpisode())
            n = m.epPool[slot]
            i = first + slot
            n.g.visible = i < m.episodes.Count()
            if n.g.visible
                e = m.episodes[i]
                spoil = hide and Ep_Spoiler(e)
                n.g.translation = [slot * 672, 0]
                n.pic.uri = Ep_Thumb(e, spoil, 640, 414)
                progress = e.progress
                if progress = invalid then progress = 0
                if progress > 1 then progress = 1
                n.track.visible = progress > 0.01
                n.bar.visible = n.track.visible
                if n.bar.visible then n.bar.width = Int(576 * progress)
                n.checked.visible = e.watched = true
                Cjk_Text(n.title, Str_Of(e.code) + "  " + Str_Of(e.name))
                Cjk_Text(n.body, Ep_Overview(e, spoil))
                Cjk_Text(n.info, Str_Of(e.meta))
                if Str_Of(e.rating) <> "" then Cjk_Text(n.info, "IMDb " + e.rating + "  ·  " + n.info.text)
                h = Int(n.body.boundingRect().height)
                if h > 130 then h = 130
                n.body.translation = [32, 344 - h]
                n.title.translation = [32, 288 - h]
            end if
        end for
    end if
    for i = 0 to m.epPool.Count() - 1
        m.epPool[i].ring.visible = m.zone = "episodes" and m.top.isInFocusChain() and first + i = m.epIndex
    end for
end sub

sub buildRow()
    if m.relatedClip = invalid then return
    ex = m.top.extra
    tabId = m.tabs[m.tabIndex].id
    if m.castGroup <> invalid then m.castGroup.visible = false
    cached = m.rowCache[tabId]
    if cached <> invalid
        m.castGroup = cached.group
        m.castNodes = cached.nodes
        m.rowStep = cached.stepX
        m.castGroup.visible = true
        return
    end if
    m.castGroup = m.relatedClip.createChild("Group")
    m.castNodes = []
    if tabId = "trailer"
        m.rowStep = 552
        card = Mui_Box(m.castGroup, "pkg:/images/card.9.png")
        Mui_SizeBox(card, 520, 292)
        Mui_PaintBox(card, Mui_Color("card"), false)
        if m.top.data <> invalid
            pic = card.g.createChild("Poster")
            pic.setFields({ width: 520, height: 292, loadWidth: 520, loadHeight: 292, loadDisplayMode: "scaleToZoom", uri: Img_Sized(Str_Of(m.top.data.background), "w780") })
        end if
        icon = card.g.createChild("Poster")
        icon.setFields({ uri: "pkg:/images/ic_play.png", width: 64, height: 64, translation: [228, 114] })
        m.castNodes.Push(card)
    else if tabId = "cast"
        m.rowStep = 300
        for i = 0 to ex.cast.Count() - 1
            Cast_Node(ex.cast[i], i)
        end for
    else
        list = ex.moreLike
        if tabId = "coll" then list = ex.collection.items
        m.rowStep = 552
        for i = 0 to list.Count() - 1
            Poster_Node(list[i], i)
        end for
    end if
    m.rowCache[tabId] = { group: m.castGroup, nodes: m.castNodes, stepX: m.rowStep }
end sub

sub Cast_Node(c as object, i as integer)
    g = m.castGroup.createChild("Group")
    g.translation = [i * 300, 0]
    ring = g.createChild("Poster")
    ring.setFields({ uri: "pkg:/images/c/d220.png", width: 208, height: 208, translation: [46, -4], blendColor: m.top.accent, visible: false })
    disc = g.createChild("Poster")
    disc.setFields({ uri: "pkg:/images/c/d220.png", width: 200, height: 200, translation: [50, 0], blendColor: "0x262626FF" })
    initial = g.createChild("Label")
    initial.setFields({ translation: [50, 0], width: 200, height: 200, horizAlign: "center", vertAlign: "center", color: "0x9E9E9EFF" })
    Iptv_SetFont(initial, 54, true)
    Cjk_Text(initial, UCase(Left(Str_Of(c.name), 1)))
    if Str_Of(c.photo) <> ""
        if Mask_On()
            mask = g.createChild("MaskGroup")
            mask.translation = [50, 0]
            mask.maskUri = "pkg:/images/c/d220.png"
            Mask_Apply(mask, 200, 200)
            pic = mask.createChild("Poster")
        else
            pic = g.createChild("Poster")
            pic.translation = [50, 0]
        end if
        pic.setFields({ width: 200, height: 200, loadWidth: 200, loadHeight: 200, loadDisplayMode: "scaleToZoom", uri: Str_Of(c.photo) })
        if not Mask_On()
            cut = g.createChild("Poster")
            cut.setFields({ uri: "pkg:/images/c/cut150.png", translation: [50, 0], width: 200, height: 200, blendColor: "0x0C0C0FFF" })
        end if
    end if
    name = g.createChild("Label")
    Iptv_SetFont(name, 28, true)
    name.setFields({ translation: [10, 218], width: 280, horizAlign: "center" })
    Cjk_Text(name, Str_Of(c.name))
    role = g.createChild("Label")
    Iptv_SetFont(role, 24, false)
    role.setFields({ translation: [10, 257], width: 280, horizAlign: "center", color: "0xB3B3B3FF" })
    Cjk_Text(role, Str_Of(c.role))
    m.castNodes.Push({ ring: ring })
end sub

sub Poster_Node(it as object, i as integer)
    card = Mui_Box(m.castGroup, "pkg:/images/card.9.png")
    card.g.translation = [i * 552, 0]
    Mui_SizeBox(card, 520, 292)
    Mui_PaintBox(card, Mui_Color("card"), false)
    pic = card.g.createChild("Poster")
    ' The existing related payload may only supply a portrait. Do not zoom off
    ' most of that poster or request additional metadata on the render thread.
    art = Str_Of(it.background)
    mode = "scaleToZoom"
    if art = ""
        art = Str_Of(it.poster)
        mode = "scaleToFit"
    end if
    pic.setFields({ width: 520, height: 292, loadWidth: 520, loadHeight: 292, loadDisplayMode: mode, uri: art })
    Mask_Caps(card.g, 520, 292, 24, "0x0C0C0FFF", true)
    name = card.g.createChild("Label")
    Iptv_SetFont(name, 28, true)
    name.setFields({ translation: [0, 304], width: 520 })
    Cjk_Text(name, Str_Of(it.name))
    year = card.g.createChild("Label")
    Iptv_SetFont(year, 22, false)
    year.setFields({ translation: [0, 340], width: 520, text: Str_Of(it.year), color: "0xB3B3B3FF" })
    card.ring.blendColor = m.top.accent
    m.castNodes.Push(card)
end sub

sub Companies_Build(ex as object, y as integer)
    m.orgNodes = []
    m.layoutInfo.orgsY = y
    if m.orgIndex = invalid then m.orgIndex = 0
    groups = []
    networks = 0
    if type(ex.networks) = "roArray" then networks = ex.networks.Count()
    order = [{ label: L("Productoras"), list: ex.companies, base: networks }, { label: L("Cadenas"), list: ex.networks, base: 0 }]
    if m.seasonNodes.Count() > 0 then order = [order[1], order[0]]
    for each groupSpec in order
        if type(groupSpec.list) = "roArray" and groupSpec.list.Count() > 0 then groups.Push(groupSpec)
    end for
    for gi = 0 to groups.Count() - 1
        grp = groups[gi]
        head = m.lower.createChild("Label")
        head.font = "font:MediumBoldSystemFont"
        head.font.size = 30
        head.color = "0xFFFFFFFF"
        head.translation = [148, y]
        Cjk_Text(head, grp.label)
        y = y + 56
        clip = Det_Clip(148, y, 1732, 112)
        row = clip.createChild("Group")
        x = 0
        for i = 0 to grp.list.Count() - 1
            c = grp.list[i]
            g = row.createChild("Group")
            g.translation = [x, 0]
            bg = g.createChild("Poster")
            bg.uri = "pkg:/images/card.9.png"
            bg.width = 280
            bg.height = 100
            bg.blendColor = "0xF2F2F2FF"
            ring = g.createChild("Poster")
            ring.uri = "pkg:/images/iring.9.png"
            ring.width = 280
            ring.height = 100
            ring.blendColor = m.top.accent
            ring.visible = false
            m.orgNodes.Push({ ring: ring, group: gi, id: grp.base + i, index: i, row: row, y: y })
            if Str_Of(c.logo) <> ""
                lg = g.createChild("Poster")
                lg.translation = [24, 16]
                lg.width = 232
                lg.height = 68
                lg.loadWidth = 232
                lg.loadHeight = 68
                lg.loadDisplayMode = "scaleToFit"
                lg.uri = Str_Of(c.logo)
            else
                nm = g.createChild("Label")
                nm.font = "font:SmallBoldSystemFont"
                nm.font.size = 22
                nm.color = "0x111111FF"
                nm.width = 280
                nm.height = 100
                nm.horizAlign = "center"
                nm.vertAlign = "center"
                nm.wrap = true
                nm.maxLines = 2
                Cjk_Text(nm, Str_Of(c.name))
            end if
            x = x + 304
        end for
        y = y + 130
    end for
end sub

sub paintLower()
    Seasons_Scroll()
    focus = m.top.isInFocusChain()
    for i = 0 to m.seasonNodes.Count() - 1
        n = m.seasonNodes[i]
        selected = i = m.seasonIndex
        focused = focus and selected and m.zone = "seasons"
        n.label.color = "0xB3B3B3FF"
        if n.bg <> invalid
            fill = Mui_Color("card")
            if selected
                fill = m.top.accent
                n.label.color = Ui_Ink(fill)
            end if
            Mui_PaintBox(n, fill, focused)
        else
            n.ring.visible = focused or selected
            n.ring.blendColor = "0xFFFFFF40"
            if focused then n.ring.blendColor = m.top.accent
            if selected then n.label.color = "0xFFFFFFFF"
        end if
    end for
    Det_PaintEpisodes()
    for i = 0 to m.castNodes.Count() - 1
        m.castNodes[i].ring.visible = focus and m.zone = "cast" and i = m.castIndex
    end for
    if m.castGroup <> invalid
        stepX = m.rowStep
        first = Det_First(m.castIndex, Int(1732 / stepX))
        m.castGroup.translation = [-first * stepX, 0]
    end if
    for i = 0 to m.commentNodes.Count() - 1
        m.commentNodes[i].ring.visible = focus and m.zone = "comments" and i = m.commentIndex
    end for
    if m.commentGroup <> invalid then m.commentGroup.translation = [-Det_First(m.commentIndex, 2) * 752, 0]
    for i = 0 to m.orgNodes.Count() - 1
        m.orgNodes[i].ring.visible = focus and m.zone = "orgs" and i = m.orgIndex
    end for
    for i = 0 to m.tabNodes.Count() - 1
        n = m.tabNodes[i]
        active = focus and m.zone = "tabs" and i = m.tabIndex
        color = Mui_Color("card")
        ink = "0xB3B3B3FF"
        if i = m.tabIndex
            color = Mui_Color("raised")
            ink = Mui_Color("text")
        end if
        if active then color = Mui_Color("focus")
        Mui_PaintBox(n, color, active)
        n.label.color = ink
    end for
    if m.tabNodes.Count() > 0
        chip = m.tabNodes[m.tabIndex]
        off = chip.x + chip.w - 1720
        if off < 0 then off = 0
        m.tabsStrip.translation = [-off, 0]
    end if
    target = 0
    if m.zone = "seasons" or m.zone = "episodes"
        y = m.layoutInfo.seasonsY
        if m.zone = "episodes" and m.seasonPosterMode then y = m.layoutInfo.episodesY - 240
        target = -(1080 + y - 112)
    else if m.zone = "cast" or m.zone = "tabs"
        target = -(1080 + m.layoutInfo.castY - 112)
    else if m.zone = "comments"
        target = -(1080 + m.layoutInfo.commentsY - 112)
    else if m.zone = "orgs"
        org = m.orgNodes[m.orgIndex]
        org.row.translation = [-Det_First(org.index, 5) * 304, 0]
        target = -(1080 + org.y - 176)
    end if
    m.page.translation = [0, target]
    m.statusLabel.visible = m.zone = "buttons" and not m.top.trailerPlaying
end sub

function Season_PosterNode(parent as object, season as object, x as integer) as object
    g = parent.createChild("Group")
    g.translation = [x, 0]
    mask = g.createChild("MaskGroup")
    mask.maskUri = "pkg:/images/mask_poster.png"
    Mask_Apply(mask, 200, 300)
    base = mask.createChild("Rectangle")
    base.width = 200
    base.height = 300
    base.color = "0x262626FF"
    pic = mask.createChild("Poster")
    pic.width = 200
    pic.height = 300
    pic.loadWidth = 200
    pic.loadHeight = 300
    pic.loadDisplayMode = "scaleToZoom"
    pic.uri = Img_Sized(Str_Of(season.poster), "w342")
    Mask_Caps(g, 200, 300, 12, "0x0C0C0FFF")
    ring = g.createChild("Poster")
    ring.uri = "pkg:/images/iring.9.png"
    ring.width = 200
    ring.height = 300
    ring.visible = false
    lbl = g.createChild("Label")
    lbl.font = "font:SmallBoldSystemFont"
    lbl.font.size = 22
    lbl.color = "0xB3B3B3FF"
    lbl.translation = [0, 310]
    lbl.width = 200
    lbl.horizAlign = "center"
    Cjk_Text(lbl, Str_Of(season.label))
    return { ring: ring, label: lbl, x: x, w: 200 }
end function

sub Seasons_Scroll()
    if m.chips = invalid or m.seasonNodes.Count() = 0 then return
    if m.seasonIndex < 0 or m.seasonIndex >= m.seasonNodes.Count() then return
    view = 2000
    off = ToInt(m.chipOff, 0)
    n = m.seasonNodes[m.seasonIndex]
    if n.x + n.w - off > view then off = n.x + n.w - view
    if n.x < off then off = n.x
    if off < 0 then off = 0
    m.chipOff = off
    m.chips.translation = [-off, 0]
end sub

function lowerKey(key as string) as boolean
    if m.zone = "seasons"
        if key = "left" and m.seasonIndex > 0
            m.seasonIndex = m.seasonIndex - 1
            m.epIndex = 0
            buildEpisodes()
        else if key = "right" and m.seasonIndex < m.seasonNodes.Count() - 1
            m.seasonIndex = m.seasonIndex + 1
            m.epIndex = 0
            buildEpisodes()
        else if key = "down"
            if Det_EpisodeCount() > 0 then m.zone = "episodes" else if m.tabNodes.Count() > 0 then m.zone = "tabs" else if m.commentNodes.Count() > 0 then m.zone = "comments" else if m.orgNodes.Count() > 0 then m.zone = "orgs"
        else if key = "up" or key = "back"
            m.zone = "buttons"
        end if
    else if m.zone = "episodes"
        if key = "left" and m.epIndex > 0
            m.epIndex = m.epIndex - 1
        else if key = "right" and m.epIndex < Det_EpisodeCount() - 1
            m.epIndex = m.epIndex + 1
        else if key = "up"
            m.zone = "seasons"
        else if key = "down" and m.tabNodes.Count() > 0
            m.zone = "tabs"
        else if key = "down" and m.commentNodes.Count() > 0
            m.zone = "comments"
        else if key = "down" and m.orgNodes.Count() > 0
            m.zone = "orgs"
            m.orgIndex = 0
        else if key = "back"
            m.zone = "buttons"
        else if key = "OK"
            stopTrailer()
            m.top.selected = "ep:" + Str_Of(m.episodes[m.epIndex].id)
        else if key = "options"
            stopTrailer()
            Opts_Open()
            return true
        end if
    else if m.zone = "tabs"
        if key = "left" and m.tabIndex > 0
            m.tabIndex = m.tabIndex - 1
            m.castIndex = 0
            buildRow()
        else if key = "right" and m.tabIndex < m.tabNodes.Count() - 1
            m.tabIndex = m.tabIndex + 1
            m.castIndex = 0
            buildRow()
        else if key = "down" and m.castNodes.Count() > 0
            m.zone = "cast"
        else if key = "up"
            if Det_EpisodeCount() > 0 then m.zone = "episodes" else m.zone = "buttons"
        else if key = "back"
            m.zone = "buttons"
        end if
    else if m.zone = "comments"
        if key = "left" and m.commentIndex > 0
            m.commentIndex = m.commentIndex - 1
        else if key = "right" and m.commentIndex < m.commentNodes.Count() - 1
            m.commentIndex = m.commentIndex + 1
        else if key = "up"
            m.zone = "buttons"
            if Det_EpisodeCount() > 0 then m.zone = "episodes"
            if m.castNodes.Count() > 0 then m.zone = "cast"
        else if key = "down" and m.orgNodes.Count() > 0
            m.zone = "orgs"
            m.orgIndex = 0
        else if key = "back"
            m.zone = "buttons"
        else if key = "OK"
            stopTrailer()
            m.top.selected = "comments:" + m.commentIndex.ToStr()
        end if
    else if m.zone = "orgs"
        cur = m.orgNodes[m.orgIndex].group
        if key = "left" and m.orgIndex > 0 and m.orgNodes[m.orgIndex - 1].group = cur
            m.orgIndex = m.orgIndex - 1
        else if key = "right" and m.orgIndex < m.orgNodes.Count() - 1 and m.orgNodes[m.orgIndex + 1].group = cur
            m.orgIndex = m.orgIndex + 1
        else if key = "down"
            for i = m.orgIndex to m.orgNodes.Count() - 1
                if m.orgNodes[i].group > cur
                    m.orgIndex = i
                    exit for
                end if
            end for
        else if key = "up"
            moved = false
            for i = m.orgIndex to 0 step -1
                if not moved and m.orgNodes[i].group < cur
                    target = m.orgNodes[i].group
                    j = i
                    while j > 0 and m.orgNodes[j - 1].group = target
                        j = j - 1
                    end while
                    m.orgIndex = j
                    moved = true
                end if
            end for
            if not moved
                if m.commentNodes.Count() > 0
                    m.zone = "comments"
                else if m.castNodes.Count() > 0
                    m.zone = "cast"
                else if m.tabNodes.Count() > 0
                    m.zone = "tabs"
                else if Det_EpisodeCount() > 0
                    m.zone = "episodes"
                else
                    m.zone = "buttons"
                end if
            end if
        else if key = "back"
            m.zone = "buttons"
        else if key = "OK"
            stopTrailer()
            m.top.selected = "org:" + m.orgNodes[m.orgIndex].id.ToStr()
        end if
    else if m.zone = "cast"
        if key = "left" and m.castIndex > 0
            m.castIndex = m.castIndex - 1
        else if key = "right" and m.castIndex < m.castNodes.Count() - 1
            m.castIndex = m.castIndex + 1
        else if key = "up"
            m.zone = "tabs"
        else if key = "down" and m.commentNodes.Count() > 0
            m.zone = "comments"
        else if key = "down" and m.orgNodes.Count() > 0
            m.zone = "orgs"
            m.orgIndex = 0
        else if key = "back"
            m.zone = "buttons"
        else if key = "OK"
            stopTrailer()
            id = m.tabs[m.tabIndex].id
            if id = "trailer"
                m.top.selected = id
            else
                m.top.selected = id + ":" + m.castIndex.ToStr()
            end if
        end if
    end if
    paintLower()
    paint()
    return true
end function

sub onStatus()
    m.global.setField("uiAct", "DetailsScreen.onStatus")
    m.statusLabel.text = m.top.status
end sub

sub Iptv_SetFont(label as object, size as integer, strong as boolean)
    label.font = "font:MediumSystemFont"
    if strong then label.font = "font:MediumBoldSystemFont"
    label.font.size = size
end sub

function Det_First(index as integer, visibleCount as integer) as integer
    if index < visibleCount then return 0
    return index - visibleCount + 1
end function

function Det_ActionOrder(defs as object) as object
    result = []
    if defs = invalid then return result
    order = ["play", "download", "library", "bell", "watched", "unwatched", "rate", "trailer", "shuffle"]
    for each id in order
        for each d in defs
            if d.id = id then result.Push(d)
        end for
    end for
    for each d in defs
        known = false
        for each id in order
            if id = d.id then known = true
        end for
        if not known then result.Push(d)
    end for
    return result
end function

sub buildButtons()
    prior = ""
    if m.index >= 0 and m.index < m.buttons.Count() then prior = m.buttons[m.index].id
    m.buttonRow.removeChildrenIndex(m.buttonRow.getChildCount(), 0)
    m.buttons = []
    m.index = 0
    for each d in Det_ActionOrder(m.top.buttons)
        b = Mui_Box(m.buttonRow, "pkg:/images/pill84.9.png")
        b.id = d.id
        b.icon = b.g.createChild("Poster")
        b.icon.uri = d.icon
        size = 44
        if d.id = "play" then size = 36
        b.icon.setFields({ width: size, height: size })
        b.label = b.g.createChild("Label")
        Iptv_SetFont(b.label, 32, true)
        ' An episode's name can be Chinese.
        Cjk_Text(b.label, Str_Glyphs(d.label, true).Trim())
        b.label.setFields({ height: 96, vertAlign: "center" })
        b.full = Int(b.label.boundingRect().width) + 128
        if b.full = 128 and d.label <> "" then b.full = Len(d.label) * 17 + 128
        if b.full > 580 then b.full = 580
        if d.id = prior then m.index = m.buttons.Count()
        m.buttons.Push(b)
    end for
    paint()
end sub

sub paint()
    if m.buttons = invalid then return
    focused = m.top.isInFocusChain() and m.zone = "buttons"
    x = 0
    offset = 0
    for i = 0 to m.buttons.Count() - 1
        b = m.buttons[i]
        active = focused and i = m.index
        wide = b.id = "play" or (active and b.label.text <> "")
        w = 96
        fill = Mui_Color("card")
        ink = Mui_Color("text")
        iconX = 26
        if wide
            w = b.full
            iconX = 36
        end if
        if b.id = "play"
            fill = "0xFFFFFFFF"
            ink = Ui_Ink(fill)
            iconX = 48
        else if active
            fill = Mui_Color("focus")
        end if
        b.icon.translation = [iconX, Int((96 - b.icon.height) / 2)]
        b.icon.blendColor = ink
        b.label.visible = wide
        b.label.color = ink
        b.label.translation = [iconX + b.icon.width + 14, 0]
        b.label.width = w - iconX - b.icon.width - 24
        Mui_SizeBox(b, w, 96)
        Mui_PaintBox(b, fill, active)
        b.g.translation = [x, 0]
        if active and x + w > 1726 then offset = x + w - 1726
        x = x + w + 24
    end for
    m.buttonRow.translation = [-offset, 0]
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    m.global.setField("uiAct", "DetailsScreen.onKeyEvent")
    if not press then return false
    if m.opts.visible then return Opts_Key(key)
    if m.top.trailerPlaying
        stopTrailer()
        ' The buttons were hidden: OK would press one nobody saw.
        if key = "back" or key = "OK" or key = "options" or key = "play" then return true
    else if m.trClip <> invalid
        stopTrailer()
    end if
    t = m.top.trailer
    if t <> invalid and Str_Of(t.url) <> ""
        m.trailerTimer.control = "stop"
        m.trailerTimer.control = "start"
    end if
    if m.zone <> "buttons" then return lowerKey(key)
    if key = "down"
        if m.seasonNodes.Count() > 0
            m.zone = "seasons"
        else if m.tabNodes.Count() > 0
            m.zone = "tabs"
        else if m.commentNodes.Count() > 0
            m.zone = "comments"
        else if m.orgNodes.Count() > 0
            m.zone = "orgs"
            m.orgIndex = 0
        else
            return true
        end if
        paintLower()
        paint()
        return true
    end if
    if key = "left"
        if m.index > 0 then m.index = m.index - 1
        paint()
        return true
    else if key = "right"
        if m.index < m.buttons.Count() - 1 then m.index = m.index + 1
        paint()
        return true
    else if key = "OK"
        if m.buttons.Count() > 0
            id = m.buttons[m.index].id
            if id <> "library" then stopTrailer()
            m.top.selected = id
        end if
        return true
    else if key = "play"
        stopTrailer()
        m.top.selected = "play"
        return true
    else if key = "options"
        if m.buttons.Count() > 0 and (m.buttons[m.index].id = "play" or m.buttons[m.index].id = "restart")
            stopTrailer()
            m.top.selected = "manual"
        end if
        return true
    else if key = "back"
        stopTrailer()
        m.top.back = true
        return true
    end if
    return key = "up" or key = "down"
end function


function Det_EpisodeCount() as integer
    if m.epGroup = invalid or m.episodes = invalid then return 0
    return m.episodes.Count()
end function

function Opts_Episode() as dynamic
    seasons = m.top.extra.seasons
    if type(seasons) <> "roArray" or m.seasonIndex >= seasons.Count() then return invalid
    eps = seasons[m.seasonIndex].episodes
    if type(eps) <> "roArray" or m.epIndex >= eps.Count() then return invalid
    return eps[m.epIndex]
end function

sub Opts_Open()
    if Opts_Episode() = invalid then return
    m.optIndex = 0
    Opts_Build()
    m.opts.visible = true
end sub

sub Opts_Close()
    m.opts.visible = false
    m.opts.removeChildrenIndex(m.opts.getChildCount(), 0)
    paintLower()
end sub

sub Opts_Build()
    e = Opts_Episode()
    if e = invalid then return
    seasons = m.top.extra.seasons
    eps = seasons[m.seasonIndex].episodes
    allSeen = true
    for each x in eps
        if x.watched <> true then allSeen = false
    end for
    acts = []
    if e.watched = true
        acts.Push({ id: "unwatched", icon: "ic_unwatched", label: L("Marcar como no visto") })
    else
        acts.Push({ id: "watched", icon: "ic_watched", label: L("Marcar como visto") })
    end if
    if allSeen
        acts.Push({ id: "seasonoff", icon: "ic_episodes", label: L("Marcar temporada como no vista") })
    else
        acts.Push({ id: "seasonon", icon: "ic_episodes", label: L("Marcar temporada como vista") })
    end if
    if m.epIndex > 0 then acts.Push({ id: "prev", icon: "ic_check", label: L("Marcar anteriores de esta temporada como vistos") })
    if ToInt(e.s, 0) > 1
        for each prior in seasons
            if prior.episodes.Count() > 0
                n = ToInt(prior.episodes[0].s, 0)
                if n > 0 and n < ToInt(e.s, 0)
                    acts.Push({ id: "prevseasons", icon: "ic_check", label: L("Marcar temporadas anteriores como vistas") })
                    exit for
                end if
            end if
        end for
    end if
    if m.top.extra.rateEp = true
        if ToInt(e.mine, 0) > 0
            acts.Push({ id: "rate", icon: "ic_star", label: L("Tu calificación") + "  " + ToInt(e.mine, 0).ToStr() + "/10" })
        else
            acts.Push({ id: "rate", icon: "ic_star", label: L("Calificar episodio") })
        end if
    end if
    if m.top.extra.episodeComments = true and ToInt(e.s, -1) >= 0 then acts.Push({ id: "comments", icon: "ic_comment", label: L("Comentarios") })
    acts.Push({ id: "play", icon: "ic_play", label: L("Reproducir") })
    acts.Push({ id: "manual", icon: "ic_sources", label: L("Reproducir manualmente") })
    if e.progress <> invalid and e.progress > 0.01 then acts.Push({ id: "restart", icon: "ic_replay", label: L("Desde el inicio") })
    m.optActions = acts
    if m.optIndex >= acts.Count() then m.optIndex = acts.Count() - 1
    o = m.opts
    o.removeChildrenIndex(o.getChildCount(), 0)
    bg = o.createChild("Rectangle")
    bg.width = 1920
    bg.height = 1080
    bg.color = "0x0C0C0FFF"
    art = o.createChild("Poster")
    art.width = 1920
    art.height = 1080
    art.loadWidth = 1280
    art.loadHeight = 720
    art.loadDisplayMode = "scaleToZoom"
    spoil = Bool_Of(m.top.extra.hideSpoilers, false) and Ep_Spoiler(e)
    art.uri = Ep_Thumb(e, spoil, 1280, 720)
    left = o.createChild("Poster")
    left.width = 1500
    left.height = 1080
    left.loadDisplayMode = "scaleToFill"
    left.uri = "pkg:/images/grad_left.png"
    bottom = o.createChild("Poster")
    bottom.width = 1920
    bottom.height = 520
    bottom.translation = [0, 560]
    bottom.loadDisplayMode = "scaleToFill"
    bottom.uri = "pkg:/images/grad_bottom.png"
    side = o.createChild("Rectangle")
    side.width = 640
    side.height = 1080
    side.translation = [1280, 0]
    side.color = "0x0C0C0F99"
    accent = m.top.accent
    code = o.createChild("Label")
    code.font = "font:MediumBoldSystemFont"
    code.font.size = 32
    code.color = accent
    code.translation = [120, 380]
    code.width = 1000
    sn = ToInt(e.s, -1)
    head = Str_Of(e.code)
    if sn >= 0 then head = "S" + sn.ToStr() + " " + head
    if Str_Of(e.rating) <> ""
        src = Str_Of(e.ratingSrc)
        if src = "" then src = "IMDb"
        head = head + "     " + src + " " + Str_Of(e.rating)
    end if
    code.text = head
    title = o.createChild("Label")
    title.font = "font:LargeBoldSystemFont"
    title.font.size = 64
    title.color = "0xFFFFFFFF"
    title.translation = [120, 430]
    title.width = 1060
    title.wrap = true
    title.maxLines = 2
    Cjk_Text(title, Str_Of(e.name))
    th = Int(title.boundingRect().height)
    if th < 80 then th = 80
    info = o.createChild("Label")
    info.font = "font:SmallSystemFont"
    info.font.size = 26
    info.color = "0xB3B3B3FF"
    info.translation = [120, 450 + th]
    info.width = 1060
    Cjk_Text(info, Str_Of(e.meta))
    desc = o.createChild("Label")
    desc.font = "font:SmallSystemFont"
    desc.font.size = 28
    desc.color = "0xE0E0E0FF"
    desc.translation = [120, 500 + th]
    desc.width = 1060
    desc.wrap = true
    desc.maxLines = 7
    desc.lineSpacing = 6
    Cjk_Text(desc, Ep_Overview(e, spoil))
    hint = o.createChild("Label")
    hint.font = "font:SmallestSystemFont"
    hint.font.size = 22
    hint.color = "0x8C8C8CFF"
    hint.translation = [120, 1000]
    hint.width = 1060
    hint.text = "<  " + (m.epIndex + 1).ToStr() + " / " + eps.Count().ToStr() + "  >"
    col = o.createChild("Group")
    y0 = 540 - Int(acts.Count() * 92 / 2)
    col.translation = [1340, y0]
    m.optNodes = []
    for i = 0 to acts.Count() - 1
        a = acts[i]
        g = col.createChild("Group")
        g.translation = [0, i * 92]
        pill = g.createChild("Poster")
        pill.uri = "pkg:/images/pill.9.png"
        pill.width = 500
        pill.height = 76
        ic = g.createChild("Poster")
        ic.uri = "pkg:/images/s/" + a.icon + "_36.png"
        ic.width = 36
        ic.height = 36
        ic.translation = [28, 20]
        lb = g.createChild("Label")
        lb.font = "font:SmallBoldSystemFont"
        lb.font.size = 26
        lb.translation = [82, 0]
        lb.width = 400
        lb.height = 76
        lb.vertAlign = "center"
        lb.wrap = true
        lb.maxLines = 2
        lb.text = a.label
        m.optNodes.Push({ pill: pill, icon: ic, label: lb })
    end for
    Opts_Paint()
end sub

sub Opts_Paint()
    for i = 0 to m.optNodes.Count() - 1
        n = m.optNodes[i]
        if i = m.optIndex
            n.pill.blendColor = "0xFFFFFFFF"
            n.icon.blendColor = "0x0C0C0FFF"
            n.label.color = "0x0C0C0FFF"
        else
            n.pill.blendColor = "0xFFFFFF26"
            n.icon.blendColor = "0xFFFFFFFF"
            n.label.color = "0xFFFFFFFF"
        end if
    end for
end sub

function Opts_Key(key as string) as boolean
    if key = "up"
        if m.optIndex > 0 then m.optIndex = m.optIndex - 1
        Opts_Paint()
    else if key = "down"
        if m.optIndex < m.optActions.Count() - 1 then m.optIndex = m.optIndex + 1
        Opts_Paint()
    else if key = "left" or key = "right"
        n = Det_EpisodeCount()
        if key = "left" and m.epIndex > 0 then m.epIndex = m.epIndex - 1 else if key = "right" and m.epIndex < n - 1 then m.epIndex = m.epIndex + 1
        Opts_Build()
    else if key = "OK"
        e = Opts_Episode()
        a = m.optActions[m.optIndex]
        Opts_Close()
        if e <> invalid then m.top.selected = "epact:" + a.id + ":" + Str_Of(e.id)
    else if key = "back" or key = "options"
        Opts_Close()
    end if
    return true
end function

sub Comment_Node(c as object, i as integer)
    g = m.commentGroup.createChild("Group")
    g.translation = [i * 752, 0]
    bg = g.createChild("Poster")
    bg.uri = "pkg:/images/card.9.png"
    bg.width = 720
    bg.height = 460
    bg.blendColor = "0x1E1E22FF"
    ring = g.createChild("Poster")
    ring.uri = "pkg:/images/iring.9.png"
    ring.width = 720
    ring.height = 460
    ring.blendColor = m.top.accent
    ring.visible = false
    user = g.createChild("Label")
    user.font = "font:SmallBoldSystemFont"
    user.font.size = 24
    user.color = "0xFFFFFFFF"
    user.translation = [36, 36]
    user.width = 648
    Cjk_Text(user, Str_Of(c.user))
    parts = []
    if ToInt(c.rating, 0) > 0 then parts.Push(ToInt(c.rating, 0).ToStr() + "/10")
    likes = ToInt(c.likes, 0)
    if likes = 1
        parts.Push(L("1 me gusta"))
    else if likes > 1
        parts.Push(L("{n} me gusta").Replace("{n}", likes.ToStr()))
    end if
    if Str_Of(c.date) <> "" then parts.Push(Fmt_Date(Str_Of(c.date)))
    if Bool_Of(c.translated, false) then parts.Push(L("Traducido"))
    meta = g.createChild("Label")
    meta.font = "font:SmallestSystemFont"
    meta.font.size = 20
    meta.color = "0x9E9E9EFF"
    meta.translation = [36, 78]
    meta.width = 648
    meta.text = parts.Join("  ·  ")
    body = g.createChild("Label")
    body.font = "font:SmallestSystemFont"
    body.font.size = 22
    body.color = "0xD6D6E0FF"
    body.translation = [36, 124]
    body.width = 648
    body.height = 296
    body.wrap = true
    body.maxLines = 10
    if Bool_Of(c.spoiler, false)
        body.color = "0x8C8C96FF"
        Cjk_Text(body, L("Este comentario tiene spoilers. Presiona OK para leerlo."))
    else
        Cjk_Text(body, Str_Of(c.text))
    end if
    m.commentNodes.Push({ ring: ring })
end sub

function Ep_Spoiler(e as object) as boolean
    if e.watched = true then return false
    if e.progress <> invalid and e.progress > 0.01 then return false
    return true
end function

function Ep_Thumb(e as object, spoil as boolean, w as integer, h as integer) as string
    url = Str_Of(e.thumb)
    if not spoil or url = "" or Left(LCase(url), 4) <> "http" then return url
    return "https://wsrv.nl/?url=" + url.EncodeUriComponent() + "&w=" + w.ToStr() + "&h=" + h.ToStr() + "&fit=cover&blur=24"
end function

function Ep_Overview(e as object, spoil as boolean) as string
    if spoil and Str_Of(e.overview) <> "" then return L("Descripción oculta para evitar spoilers.")
    return Str_Of(e.overview)
end function

sub Det_Focus()
    if m.trClip <> invalid and not Tr_Allowed() then stopTrailer()
    paint()
    paintLower()
end sub

function Det_SavePersonReturn(at as integer) as object
    return { cast: at, season: m.seasonIndex, episode: m.epIndex, button: m.index, tab: m.tabIndex }
end function

sub Det_RestorePersonReturn(state as object)
    m.seasonIndex = state.season
    m.epIndex = state.episode
    m.index = state.button
    m.tabIndex = state.tab
    if m.seasonNodes.Count() > 0 then buildEpisodes()
    at = state.cast
    if at < 0 or at >= m.castNodes.Count() then return
    m.zone = "cast"
    m.castIndex = at
    paintLower()
    paint()
end sub
