
sub Sim_Watch()
    m.simTick = 0
    m.sim = CreateObject("roSGNode", "Timer")
    m.sim.duration = 1
    m.sim.repeat = true
    m.sim.observeField("fire", "Sim_Tick")
    m.sim.control = "start"
end sub

sub Sim_Tick()
    m.simTick++
    if m.simTick = 1
        print "SIM profile "; m.profiles.visible
        m.area = "page"
        showPage("live")
        focusPage()
    else if m.simTick = 7
        m.area = "page"
        showPage("sports")
        focusPage()
    else if m.simTick = 10
        print "SIM events "; FormatJson(m.sportsData.events); " found "; FormatJson(m.sportsData.found)
    end if
end sub
