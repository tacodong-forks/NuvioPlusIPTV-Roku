' Live TV channels as rows of the app's own search: one with the channels of that name,
' and one with what is on now or in the next 24 hours.

sub LiveSearch_Halt()
    if m.liveSearch = invalid then return
    m.liveSearch.unobserveField("result")
    m.liveSearch.control = "STOP"
    m.liveSearch = invalid
end sub

sub LiveSearch_Start(query as string)
    LiveSearch_Halt()
    if m.livePage = invalid or Len(query) < 2 or Live_Lists().Count() = 0 then return
    m.liveSearch = CreateObject("roSGNode", "LiveSearchTask")
    m.liveSearch.params = { query: query, limit: 40 }
    m.liveSearch.observeField("result", "onLiveSearchRows")
    m.liveSearch.control = "RUN"
end sub

sub onLiveSearchRows(event as object)
    m.lastAct = "onLiveSearchRows"
    task = event.getRoSGNode()
    if m.liveSearch = invalid or not task.isSameNode(m.liveSearch) then return
    r = task.result
    if r.done
        m.liveSearch = invalid
        LiveSearch_AddRow(L("En la guía de TV"), r.programs)
    else
        LiveSearch_AddRow(L("TV en vivo"), r.names)
    end if
end sub

sub LiveSearch_AddRow(title as string, list as object)
    if list.Count() = 0 then return
    row = CreateObject("roSGNode", "ContentNode")
    row.title = title
    row.addFields({ shape: "landscape", key: "live" })
    now = CreateObject("roDateTime").AsSeconds()
    for each c in list
        it = row.createChild("ContentNode")
        it.title = c.n
        at = 0
        if c.byShow = true
            it.title = c.show.t
            if c.show.a > now
                at = c.show.a
                it.title = Live_ClockAt(at) + "  " + c.show.t
            end if
        end if
        it.HDPosterUrl = Str_Of(c.l)
        it.addFields({ itemType: "folder", channelKey: c.k, channelAt: at, hideTitle: false, progress: 0.0 })
    end for
    ' Above the films, unless someone is already moving through the results
    at = m.searchRoot.getChildCount()
    if not m.searchRows.isInFocusChain()
        at = 0
        while at < m.searchRoot.getChildCount() and m.searchRoot.getChild(at).hasField("shape")
            at = at + 1
        end while
    end if
    m.searchRoot.insertChild(row, at)
    LiveSearch_Rows()
    if not m.searchRows.visible
        m.searchRows.content = m.searchRoot
        m.searchRows.visible = true
        if m.searchFocus = "results" and m.page = "search" and m.area = "page" and not overlayOpen() then m.searchRows.setFocus(true)
    end if
end sub

' Channels are wide, films are tall. Also hides "no results" when there are channels.
sub LiveSearch_Rows()
    sizes = []
    heights = []
    wide = false
    for i = 0 to m.searchRoot.getChildCount() - 1
        if m.searchRoot.getChild(i).hasField("shape")
            wide = true
            sizes.Push([356, 200])
            heights.Push(280)
        else
            sizes.Push([220, 330])
            heights.Push(440)
        end if
    end for
    if wide then m.searchStatus.visible = false
    if not wide and not Bool_Of(m.liveSearchWide, false) then return
    m.liveSearchWide = wide
    if sizes.Count() = 0
        sizes = [[220, 330]]
        heights = [440]
    end if
    m.searchRows.rowItemSize = sizes
    m.searchRows.rowHeights = heights
end sub

' A program that has not started: show it in the guide instead of playing the channel
function LiveSearch_Select(item as object) as boolean
    if not item.hasField("channelAt") or item.channelAt <= CreateObject("roDateTime").AsSeconds() then return false
    m.area = "page"
    showPage("live")
    m.livePage.command = { action: "find", key: Str_Of(item.channelKey), at: item.channelAt }
    return true
end function
