' uses: components/Util.brs components/Addon.brs components/tasks/StreamTask.brs
function Vod_IsRef(id as string) as boolean
    return Left(id, 4) = "vod:"
end function

sub Main()
    ids = ["tt1", "tmdb:2", "vod:3"]
    any = { base: "https://a.test/manifest.json", manifest: { resources: ["stream"], types: ["movie"] } }
    imdb = { base: "https://b.test", manifest: { resources: [{ name: "stream", types: ["movie"], idPrefixes: ["tt"] }] } }
    urls = Stream_Urls(any, "movie", ids)
    ok = urls.Count() = 2
    ok = ok and urls[0] = "https://a.test/stream/movie/tt1.json" and Instr(1, urls[1], "/stream/movie/tmdb") > 0
    ok = ok and Stream_Urls(imdb, "movie", ids).Count() = 1
    ok = ok and Stream_Urls(any, "series", ids).Count() = 0
    if ok then print "ALL PASSED" else print "FAILED "; FormatJson(urls)
end sub
