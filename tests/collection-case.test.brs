' uses: components/Util.brs components/CollectionCase.brs
sub Main()
    raw = ParseJson("[{""id"":""a"",""pintotop"":true,""newField"":1,""other"":null,""folders"":[{""tileshape"":""POSTER"",""sources"":[{""addonid"":""x"",""catalogId"":""y"",""type"":""movie""}]}]}]")
    text = FormatJson(Coll_Cased(raw, Coll_Names()))
    for each want in ["""pinToTop"":true", """newField"":1", """other"":null", """tileShape"":""POSTER""", """addonId"":""x""", """catalogId"":""y""", """type"":""movie"""]
        if Instr(1, text, want) = 0
            print "FAILED "; want; " in "; text
            return
        end if
    end for
    print "ALL PASSED"
end sub
