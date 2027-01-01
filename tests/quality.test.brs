' uses: components/Util.brs components/Streams.brs
sub Main()
    rows = Streams_QualityOrder([{name:"720p first"}, {name:"1080p first"}, {name:"4K"}, {name:"1080p second"}])
    if rows[0].name <> "4K" or rows[1].name <> "1080p first" or rows[2].name <> "1080p second" then stop
    if Stream_Quality("model4kbox") <> 0 then stop
    print "ALL PASSED"
end sub
