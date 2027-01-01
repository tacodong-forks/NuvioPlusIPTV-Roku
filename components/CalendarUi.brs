' The Calendar page in the main scene: loads it and opens titles.

sub Cal_Setup()
    m.calPage = m.top.findNode("calPage")
    m.calPage.observeField("event", "onCalendarEvent")
    m.nav.calendar = true
end sub

sub Cal_ShowPage(visible as boolean)
    if m.calPage = invalid then return
    m.calPage.visible = visible
    if visible
        Cal_Load(false)
    else
        Cal_Stop()
    end if
end sub

' The task checks what is due itself, so this costs little when nothing is.
sub Cal_Load(fresh as boolean)
    Cal_Stop()
    ' Never show another profile's titles while this one's load.
    pid = St_ActiveProfile().id
    if m.calPid <> invalid and m.calPid <> pid then m.calPage.view = { entries: [], left: 1, failed: 0, titles: 0, today: 0 }
    m.calPid = pid
    m.calTask = CreateObject("roSGNode", "CalendarTask")
    m.calTask.manifests = m.manifests
    m.calTask.fresh = fresh
    m.calTask.observeField("result", "onCalendarResult")
    m.calTask.control = "RUN"
end sub

' A title's page was closed: it may have been watched, added or removed.
sub Cal_Back()
    v = m.calPage.view
    if v <> invalid and v.left = 0 then Cal_Load(false)
end sub

sub Cal_Stop()
    if m.calTask = invalid then return
    m.calTask.unobserveField("result")
    m.calTask.quit = true
    m.calTask = invalid
end sub

sub onCalendarResult(event as object)
    m.lastAct = "onCalendarResult"
    if m.page = "calendar" then m.calPage.view = event.getData()
end sub

sub onCalendarEvent()
    m.lastAct = "onCalendarEvent"
    ev = m.calPage.event
    if ev = invalid then return
    if ev.action = "nav"
        focusNav()
    else if ev.action = "options"
        Cal_SelectionMenu(ev.item)
    else if ev.action = "refresh"
        Cal_Load(true)
    else if ev.action = "open"
        item = CreateObject("roSGNode", "ContentNode")
        item.title = ev.name
        item.HDPosterUrl = ev.poster
        item.addFields({ itemType: ev.kind, metaId: ev.id, videoId: "", background: "", metaLine: "", episodeLabel: "", progress: 0.0, logo: "", rating: "", fallback: "", portrait: ev.poster })
        openDetails(item)
    end if
end sub
