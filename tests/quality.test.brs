' uses: components/Util.brs components/Streams.brs components/DirectRank.brs
sub Main()
    Test_Rank()

    rows = Streams_QualityOrder([{name:"720p first"}, {name:"1080p first"}, {name:"4K"}, {name:"1080p second"}])
    if rows[0].name <> "4K" or rows[1].name <> "1080p first" or rows[2].name <> "1080p second" then stop
    if Stream_Quality("model4kbox") <> 0 then stop
    print "ALL PASSED"
end sub

sub Test_Rank()
    streams = [
        {name:"2160p CAM", addon:"Fixture", sourceType:"addon"},
        {name:"1080p WEBRip", addon:"Fixture", sourceType:"addon"},
        {name:"1080p WEB-DL", addon:"Server"},
        {name:"1080p WEB-DL", addon:"Fixture", sourceType:"addon", filename:"Movie.1080p.WEB-DL-FLUX.mkv", videoSize:"3000000000"},
        {name:"1080p WEB-DL", addon:"Fixture", sourceType:"addon", filename:"Movie.1080p.WEB-DL-FLUX.mp4", videoSize:"2500000000"}
    ]
    ranked = Rank_Indices(streams, [0, 1, 2, 3, 4], false)
    if ranked.Count() <> 4 or ranked[0] <> 3 or ranked[1] <> 4 or ranked[2] <> 2 then stop
    if Rank_Indices(streams, [0], false)[0] <> 0 then stop
    if Autoplay_Pick(streams, {mode:"manual", scope:"all", addons:[]}) <> -1 then stop
    if Autoplay_Pick(streams, {mode:"first", scope:"all", addons:[]}) <> 0 then stop
    if Autoplay_Pick(streams, {mode:"quality", scope:"all", addons:[]}) <> 0 then stop
    if Autoplay_Pick(streams, {mode:"first", scope:"addons", addons:["Server"]}) <> 2 then stop
    if Autoplay_Pick(streams, {mode:"first", scope:"addons", addons:["Server"], explicitScope:true}) <> -1 then stop
    if Autoplay_Pick(streams, {mode:"first", scope:"all", addons:["Server"], explicitScope:true}) <> 0 then stop
    if Autoplay_Pick(streams, {mode:"regex", regex:"WEBRip", scope:"all"}) <> 1 then stop
    if Autoplay_Pick(streams, {mode:"ranked", scope:"all"}) <> 3 then stop
end sub

function St_Pref(key as string) as dynamic
    return false ' Disable device-specific safety checks in this fixture.
end function
