' uses: components/views/DetailsScreen.brs
sub Main()
    defs = []
    for each id in ["shuffle", "play", "trailer", "restart", "rate", "library", "origLang"]
        defs.Push({ id: id })
    end for
    actions = Det_ActionOrder(defs)
    expected = ["play", "library", "rate", "trailer", "shuffle", "restart", "origLang"]
    if actions.Count() <> expected.Count() then stop
    for i = 0 to expected.Count() - 1
        if actions[i].id <> expected[i] then stop
    end for
    if Det_ActionOrder(invalid).Count() <> 0 then stop
    if Det_First(0, 2) <> 0 or Det_First(1, 2) <> 0 or Det_First(2, 2) <> 1 or Det_First(43, 2) <> 42 then stop
    print "Detail layout: passed"
end sub
