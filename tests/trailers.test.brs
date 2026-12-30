' uses: components/TrailerSources.brs
sub Main()
    passed = true
    local = ["ELabcdefgh0", "bad", "ELabcdefgh0"]
    youtube = ["ELabcdefgh0", "elabcdefgh0", "ZLabcdefgh1"]
    sources = Trailer_Sources(local, "tt123", ["bad", "https://example.invalid/trailer.mp4"], youtube)
    order = []
    for each source in sources
        order.Push(source.source)
    end for
    passed = Check("source order", order.Join(","), "youtube,imdb,direct,youtube,youtube") and passed
    passed = Check("case-sensitive IDs", sources[3].value = "elabcdefgh0", true) and passed
    passed = Check("empty sources", Trailer_Sources([], "", [], []).Count(), 0) and passed
    nl = Chr(13) + Chr(10)
    request = "GET /trailer.mp4 HTTP/1.1" + nl + "Host: localhost" + nl
    passed = Check("bounded range", Trailer_RelayRange(request + "Range: bytes=42-99" + nl), "bytes=42-99") and passed
    passed = Check("open range", Trailer_RelayRange(request + "rAnGe: bytes=42-" + nl), "bytes=42-") and passed
    passed = Check("suffix", Trailer_RelayRange(request + "Range: bytes=-42" + nl), "bytes=-42") and passed
    passed = Check("no range", Trailer_RelayRange(request), "") and passed
    passed = Check("ignore multipart", Trailer_RelayRange(request + "Range: bytes=0-5,8-10" + nl), "") and passed
    if passed then print "PASS trailers" else print "FAIL trailers"
end sub

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name
    return false
end function
