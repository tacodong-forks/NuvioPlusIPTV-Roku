' uses: components/Util.brs components/I18n.brs components/LiveMarks.brs
' The cases come from nuvio-fork-features, features/tivimate-guide/fixtures/title-marks.json
sub Main()
    cases = [
        ["Squawk Box ᴸᶦᵛᵉ", "Squawk Box", true, false]
        ["Morning Call ᴺᴱᵂ", "Morning Call", false, true]
        ["Game ʟɪᴠᴇ", "Game", true, false]
        ["Show ᴸᴵⱽᴱ ᴴᴰ", "Show ᴸᴵⱽᴱ ᴴᴰ", false, false]
        ["Match ᴴᴰ", "Match ᴴᴰ", false, false]
        ["ᴺᴱᵂ", "ᴺᴱᵂ", false, true]
        ["LIVE: NFL Football", "NFL Football", true, false]
        ["Live - Premier League", "Premier League", true, false]
        ["LIVE | Match of the Day", "Match of the Day", true, false]
        ["LIVE– Boxing", "Boxing", true, false]
        ["live:lowercase", "lowercase", true, false]
        ["Frasier (NEW)", "Frasier", false, true]
        ["[NEW] Bluey", "Bluey", false, true]
        ["NEW: The Simpsons", "The Simpsons", false, true]
        ["New Girl", "New Girl", false, false]
        ["News at Ten", "News at Ten", false, false]
        ["Live and Kicking", "Live and Kicking", false, false]
        ["LIVE: NEW: Final", "Final", true, true]
        ["NEW: Show (NEW)", "Show", false, true]
        ["Old  Spacing (NEW)", "Old Spacing", false, true]
        ["Nightly" + Chr(160) + "News (NEW)", "Nightly News", false, true]
        ["LIVE:", "LIVE:", true, false]
        ["  LIVE:  Spaced  Title  ", "Spaced  Title  ", true, false]
        ["", "", false, false]
    ]
    ok = true
    for each c in cases
        r = Marks_Of(c[0])
        if r.title <> c[1] or r.live <> c[2] or r.isNew <> c[3]
            print "FAILED "; c[0]; ": got ["; r.title; "] "; r.live; " "; r.isNew
            ok = false
        end if
    end for
    guide = { x: [{ a: 1, t: "NEW: Show" }, { a: 2, t: "News" }] }
    Marks_Guide(guide)
    if guide.x[0].t <> "Show" or guide.x[0].isNew <> true or guide.x[1].t <> "News" or guide.x[1].isNew <> invalid
        print "FAILED guide"
        ok = false
    end if
    if ok then print "ALL PASSED"
end sub
