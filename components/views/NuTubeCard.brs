' A video, channel or playlist: 316 x 264.
sub init()
    for each id in ["previewDelay", "previewLimit", "body", "frame", "mask", "art", "round", "face", "badgeBg", "badge", "track", "bar", "ring", "cue", "name", "sub"]
        m[id] = m.top.findNode(id)
    end for
    m.art.observeField("loadStatus", "NuCard_ArtStatus")
    m.previewDelay.observeField("fire", "NuCard_PreviewStart")
    m.previewLimit.observeField("fire", "NuCard_PreviewEnd")
    m.name.font.size = 26
    m.sub.font.size = 21
    m.badge.font.size = 22
    m.cardW = 316
    Mask_Apply(m.mask, 316, 178)
    Mask_Apply(m.round, 150, 150)
end sub

sub onContent()
    item = m.top.itemContent
    if item = invalid or not item.hasField("nu") then return
    if m.previewContent = invalid or not item.isSameNode(m.previewContent)
        NuCard_PreviewStop()
        if m.previewContent <> invalid
            m.previewContent.unobserveField("previewEnabled")
            m.previewContent.unobserveField("branding")
        end if
        m.previewContent = item
        if item.hasField("previewEnabled") then item.observeField("previewEnabled", "onFocus")
        if item.hasField("branding") then item.observeField("branding", "NuCard_Branding")
    end if
    d = item.nu
    channel = d.kind = "channel"
    m.videoCard = d.kind = "video"
    m.mask.visible = not channel
    m.round.visible = channel
    if channel
        m.art.uri = ""
        m.face.uri = Str_Of(d.p)
        m.name.horizAlign = "center"
    else
        m.face.uri = ""
        m.name.horizAlign = "left"
    end if
    m.sub.horizAlign = m.name.horizAlign
    NuCard_Branding()
    ' The channel's name can be long: views and age stay on the same line after it.
    about = Str_Of(d.c)
    if about <> "" and Str_Of(d.n) <> "" then about = about + "  ·  "
    Cjk_Text(m.sub, Str_Glyphs(about + Str_Of(d.n), true))
    text = Str_Of(d.l)
    if channel then text = L("Canal")
    if d.kind = "playlist" and text = "" then text = L("Listas")
    color = "0x0C0C0FE0"
    if d.live = true
        text = L("EN VIVO")
        color = "0xD32F2FFF"
    end if
    m.badge.visible = text <> ""
    m.badgeBg.visible = text <> ""
    if text <> ""
        m.badge.width = 0
        m.badge.text = text
        w = m.badge.boundingRect().width + 22
        if w < 44 then w = 44
        m.badge.width = w
        m.badgeBg.width = w
        m.badgeBg.blendColor = color
        m.badge.translation = [m.cardW - 12 - w, 124]
        m.badgeBg.translation = [m.cardW - 12 - w, 124]
    end if
    at = ToInt(d.at, 0)
    total = ToInt(d.d, 0)
    part = m.videoCard and d.live <> true and at > 0 and total > 0
    m.track.visible = part
    m.bar.visible = part
    if part
        if at > total then at = total
        m.bar.width = (m.cardW - 16) * at / total
    end if
    onFocus()
end sub

sub onFocus()
    on = m.top.itemHasFocus and m.top.rowHasFocus
    if m.top.rowListHasFocus = false then on = false
    repeats = 0
    if on then repeats = -1
    if m.name.repeatCount <> repeats then m.name.repeatCount = repeats
    m.ring.visible = on
    m.cue.visible = on and m.videoCard = true and (m.video = invalid or not m.video.visible)
    if not on or not Tr_Allowed()
        NuCard_PreviewStop()
    else if Tr_Allowed() and not Sound_Music() and m.previewArmed <> true
        m.previewArmed = true
        m.previewDelay.control = "start"
    end if
    if m.global.hasField("accent")
        m.ring.blendColor = m.global.accent
        m.bar.color = m.global.accent
    end if
end sub

sub onSize()
    if m.body = invalid or m.top.width <= 0 then return
    w = Int(m.top.width)
    if w = m.cardW then return
    m.cardW = w
    ' Wider cards keep their height: the picture is cropped, never stretched.
    for each part in [m.frame, m.art, m.ring]
        part.width = w
    end for
    m.art.loadWidth = w
    Mask_Apply(m.mask, w, 178)
    m.round.translation = [Int((w - 150) / 2), 14]
    m.cue.translation = [Int((w - 92) / 2), 43]
    m.track.width = w - 16
    m.name.maxWidth = w - 12
    m.sub.width = w - 12
    if m.video <> invalid then m.video.width = w
    onContent()
end sub

function Tr_Allowed() as boolean
    node = m.top.itemContent
    if node = invalid or not node.hasField("previewEnabled") then return false
    return node.previewEnabled and m.top.itemHasFocus and m.top.rowHasFocus and m.top.rowListHasFocus and Nu_CanPreview(node.nu)
end function

sub NuCard_PreviewStart()
    if not Tr_Allowed() or Sound_Music() then return
    m.previewTask = CreateObject("roSGNode", "NuTubeTask")
    m.previewTask.params = { kind: "preview", id: m.top.itemContent.nu.id }
    m.previewTask.observeField("result", "NuCard_PreviewReady")
    m.previewTask.control = "RUN"
end sub

sub NuCard_PreviewReady(event as object)
    task = event.getRoSGNode()
    if m.previewTask = invalid or not task.isSameNode(m.previewTask) then return
    m.previewTask.unobserveField("result")
    m.previewTask = invalid
    r = event.getData()
    if not Tr_Allowed() or Sound_Music() or Str_Of(r.url) = "" or r.live = true then return
    m.video = CreateObject("roSGNode", "Video")
    m.video.setFields({ width: m.cardW, height: 178, enableUI: false, focusable: false, visible: false })
    m.body.insertChild(m.video, 2)
    m.video.observeField("state", "NuCard_PreviewState")
    m.previewLimit.control = "start"
    Tr_Start({ url: r.url, source: "youtube", format: "hls", headers: ["User-Agent: " + Nu_Agent()] }, true)
end sub

sub NuCard_PreviewState(event as object)
    if m.video = invalid or not event.getRoSGNode().isSameNode(m.video) then return
    state = event.getData()
    if Tr_State(state) then return
    if state = "playing"
        if Sound_Music() then NuCard_PreviewEnd(): return
        m.video.visible = true
        m.cue.visible = false
    end if
end sub

sub Tr_Ended(failed as boolean)
    NuCard_PreviewEnd()
end sub

sub NuCard_PreviewEnd()
    NuCard_PreviewStop()
    m.previewArmed = true ' Do not restart until focus returns.
    m.cue.visible = m.top.itemHasFocus and m.top.rowHasFocus and m.top.rowListHasFocus and m.videoCard = true
end sub

sub NuCard_PreviewStop()
    if m.previewDelay = invalid then return
    m.previewDelay.control = "stop"
    m.previewLimit.control = "stop"
    m.previewArmed = false
    if m.previewTask <> invalid
        m.previewTask.unobserveField("result")
        m.previewTask.control = "STOP"
        m.previewTask = invalid
    end if
    if m.video <> invalid
        m.video.unobserveField("state")
        Tr_Stop()
        m.body.removeChild(m.video)
        m.video = invalid
    end if
end sub

sub NuCard_Branding()
    node = m.top.itemContent
    if node = invalid or not node.hasField("nu") then return
    it = node.nu
    title = Str_Of(it.t)
    art = Str_Of(it.p)
    if node.hasField("branding") and node.branding <> invalid
        brand = node.branding
        if Str_Of(brand.title) <> "" then title = brand.title
        if Str_Of(brand.thumb) <> "" then art = brand.thumb
    end if
    Cjk_Text(m.name, Str_Glyphs(title, true))
    m.artFallback = Str_Of(it.p)
    if it.kind <> "channel" and m.art.uri <> art then m.art.uri = art
end sub

sub NuCard_ArtStatus()
    if m.art.loadStatus = "failed" and m.art.uri <> m.artFallback then m.art.uri = m.artFallback
end sub
