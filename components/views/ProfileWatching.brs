sub Prof_WatchClockInit()
    m.watchClock = m.watch.createChild("Group")
    m.watchClockBg = m.watchClock.createChild("Rectangle")
    m.watchClockBg.width = 240
    m.watchClockBg.height = 62
    m.watchClockBg.color = "0x000000CC"
    m.watchClockText = Bar_Label(m.watchClock, 0, 0, 34, true, "text")
    m.watchClockText.width = 240
    m.watchClockText.height = 62
    m.watchClockText.horizAlign = "center"
end sub

sub Prof_WatchPaintClock()
    mode = Str_Of(m.prefs.watchClock)
    m.barClock.visible = mode <> "never" and mode <> "always"
    m.watchClock.visible = mode = "always"
    if not m.watchClock.visible then return
    corner = Str_Of(m.prefs.watchClockPos)
    x = 1632
    if corner = "tl" or corner = "bl" then x = 48
    y = 48
    if corner = "bl" or corner = "br"
        y = 970
        if m.bar.visible then y = 592
    end if
    m.watchClock.translation = [x, y]
    m.watchClock.opacity = ToInt(m.prefs.watchClockOpacity, 70) / 100.0
    size = 34
    if m.prefs.watchClockSize = "compact" then size = 26
    if m.prefs.watchClockSize = "large" then size = 42
    m.watchClockText.font.size = size
    m.watchClockText.text = Fmt_Clock(Live_LocalNow())
    m.watchClockBg.visible = Bool_Of(m.prefs.watchClockBg, true)
end sub
