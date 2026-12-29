' uses: components/Util.brs components/Store.brs
sub Main()
    ok = true
    links = {}
    links.SetModeCaseSensitive()
    for i = 1 to 14
        links["v:tt" + i.ToStr()] = { at: i, stream: { url: "http://x/" + String(300, "a") + i.ToStr(), logo: String(900, "l"), name: "n" } }
    end for
    text = St_KeepText(links, 4000)
    kept = ParseJson(text)
    ok = Check("fits", (Len(text) <= 4000).ToStr(), "true") and ok
    ok = Check("newest stays", kept.DoesExist("v:tt14").ToStr(), "true") and ok
    ok = Check("oldest goes", kept.DoesExist("v:tt1").ToStr(), "false") and ok
    ok = Check("no logo", (kept["v:tt14"].stream.logo = invalid).ToStr(), "true") and ok
    ok = Check("url kept", Right(kept["v:tt14"].stream.url, 3), "a14") and ok
    ok = Check("delays", St_KeepText({ "tt1:1:1": { d: 500, t: 9 } }, 1200), "{" + chr(34) + "tt1:1:1" + chr(34) + ":{" + chr(34) + "d" + chr(34) + ":500," + chr(34) + "t" + chr(34) + ":9}}") and ok
    ok = Check("nothing", St_KeepText(invalid, 1200), "") and ok
    big = { "big": { at: 9, stream: { url: String(5000, "b") } }, "small": { at: 1, stream: { url: "http://x/s" } } }
    kept = ParseJson(St_KeepText(big, 4000))
    ok = Check("one too large", kept.DoesExist("big").ToStr() + kept.DoesExist("small").ToStr(), "falsetrue") and ok
    if ok then print "ALL PASSED"
end sub

function Check(name as string, got as string, want as string) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
