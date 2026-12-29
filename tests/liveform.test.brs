' uses: components/Util.brs components/LiveForm.brs
sub Main()
    m.rawLists = {}
    a = Form_Links("http://p.example/live/u/p/12.m3u8")
    ok = Check("xtream raw", a.raw, "http://p.example/live/u/p/12.ts")
    ok = Check("xtream hls", a.hls, "http://p.example/live/u/p/12.m3u8") and ok
    a = Form_Links("http://p.example/u/p/12.ts?x=1")
    ok = Check("ts to hls", a.hls, "http://p.example/u/p/12.m3u8?x=1") and ok
    ok = Check("ts stays", a.raw, "http://p.example/u/p/12.ts?x=1") and ok
    ok = Check("plain playlist has one form", Form_Links("https://cdn.example/news/index.m3u8").raw, "") and ok

    url = "http://p.example/live/u/p/12.m3u8"
    ok = Check("starts with the playlist", Form_First("l1:12", url), url) and ok
    ok = Check("then the raw stream", Form_Other(url), "http://p.example/live/u/p/12.ts") and ok
    Form_Learn("l1:12", m.formRaw)
    ok = Check("remembered", Form_First("l1:99", url), "http://p.example/live/u/p/12.ts") and ok
    ok = Check("other way round", Form_Other(url), url) and ok
    ok = Check("another playlist", Form_First("l2:1", url), url) and ok
    Form_Learn("l1:12", false)
    ok = Check("forgotten", Form_First("l1:99", url), url) and ok
    ok = Check("no other form", Form_Other("https://cdn.example/a.m3u8"), "") and ok
    ok = Check("no decoder", Form_NoDecoder("decoder:pump:Unsupported AAC stream."), true) and ok
    ok = Check("other error", Form_NoDecoder("parsing failed"), false) and ok
    if ok then print "ALL PASSED"
end sub

function St_Get(key as string, fallback as dynamic) as dynamic
    return fallback
end function

sub St_Set(key as string, value as dynamic)
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": got "; got; ", want "; want
    return false
end function
