' Shorts uses the existing transport, with one video node and a separate remote surface.
sub NuP_VideoNode(replace as boolean)
    if replace
        m.video.unobserveField("position")
        m.video.unobserveField("state")
        m.top.removeChild(m.video)
        m.video = invalid
        m.video = CreateObject("roSGNode", "Video")
        m.top.insertChild(m.video, 1)
    end if
    m.video.focusable = false
    m.video.enableUI = false
    m.video.EnableCookies()
    m.video.SetCertificatesFile("common:/certs/ca-bundle.crt")
    if m.video.hasField("suppressCaptions") then m.video.suppressCaptions = true
    m.video.notificationInterval = 0.5
    m.video.observeField("position", "onPosition")
    m.video.observeField("state", "onState")
end sub

sub NuP_ShortPaint()
    m.shortUi.visible = m.item.short = true
    if not m.shortUi.visible then return
    Cjk_Text(m.shortTitle, Str_Glyphs(Str_Of(m.item.t), true))
    Cjk_Text(m.shortChannel, Str_Glyphs(Str_Of(m.item.c), true))
    m.shortActions.removeChildrenIndex(m.shortActions.getChildCount(), 0)
    m.shortChoices = [{ id: "play", t: L("Reproducir") }]
    if m.video.state = "playing" then m.shortChoices[0].t = L("Pausar")
    if Str_Of(m.item.ci) <> "" then m.shortChoices.Push({ id: "channel", t: L("Abrir canal") })
    if m.info <> invalid and m.key <> "" then m.shortChoices.Push({ id: "like", t: L("Me gusta") })
    if m.details <> invalid and m.details.comments <> "" then m.shortChoices.Push({ id: "comments", t: L("Comentarios") })
    if m.shortSpot >= m.shortChoices.Count() then m.shortSpot = 0
    for i = 0 to m.shortChoices.Count() - 1
        b = Mui_Button(m.shortActions, "", m.shortChoices[i].t)
        b.g.translation = [0, i * 72]
        Mui_PaintButton(b, m.shortChoices[i].id = "like" and m.mine = "LIKE", i = m.shortSpot, true)
    end for
end sub

sub NuP_ShortMove(by as integer)
    if m.shorts = invalid then return
    at = m.shortIndex + by
    if at < 0 or at >= m.shorts.Count() then return
    m.shortIndex = at
    NuP_Start(m.shorts[at], 0)
end sub

function NuP_ShortKey(key as string) as boolean
    if m.item = invalid or m.item.short <> true then return false
    if key = "back"
        m.top.event = { action: "close" }
    else if key = "up" or key = "down"
        by = 1
        if key = "up" then by = -1
        NuP_ShortMove(by)
    else if key = "play"
        NuP_Toggle()
    else if key = "left" or key = "right"
        by = 1
        if key = "left" then by = -1
        m.shortSpot = (m.shortSpot + by + m.shortChoices.Count()) mod m.shortChoices.Count()
        NuP_ShortPaint()
    else if key = "OK"
        if m.over
            NuP_Start(m.item, 0)
        else if m.info <> invalid
            NuP_Press(m.shortChoices[m.shortSpot].id)
        end if
    end if
    return true
end function
