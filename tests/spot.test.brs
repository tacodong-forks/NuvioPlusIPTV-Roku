' uses: components/Util.brs components/Playback.brs
sub Main()
    m.said = 0
    m.ctx = { keepSpot: 810, startedOver: false }
    ok = Spot_Now(0) = 810 and m.said = 0
    ok = Spot_Now(810) = 810 and ok
    ' The jump failed: still the saved place, and said once.
    ok = Spot_Now(12) = 810 and Spot_Now(40) = 810 and m.said = 1 and ok
    ok = Spot_Now(301) = 301 and Spot_Now(20) = 20 and ok
    ' The jump worked, so going back counts.
    m.ctx = { keepSpot: 810, startedOver: false }
    ok = Spot_Now(820) = 820 and Spot_Now(20) = 20 and ok
    m.ctx = { keepSpot: 0, startedOver: false }
    ok = Spot_Now(15) = 15 and m.said = 1 and ok
    if ok then print "ALL PASSED" else print "FAILED "; m.said
end sub

sub Toast_Show(text as string)
    m.said = m.said + 1
end sub
