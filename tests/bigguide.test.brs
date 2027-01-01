' uses: components/Util.brs components/I18n.brs components/Iptv.brs components/IptvPrefs.brs components/IptvLists.brs
sub Main()
    ok = true
    now = CreateObject("roDateTime").AsSeconds()
    Iptv_SaveBigGuides({ "http://a/x": now - 3600 })
    b = Iptv_BigGuides()
    if not Iptv_TooBig(b, "http://a/x", now) or Iptv_TooBig(b, "http://a/y", now) or Iptv_TooBig(b, "http://a/x", now + 90000) then print "FAILED too big" : ok = false
    if not Iptv_AsksGuide() then print "FAILED asks" : ok = false
    Iptv_SaveBigGuides({})
    if Iptv_BigGuides().Count() <> 0 then print "FAILED forget" : ok = false
    if not Iptv_Ended(invalid, now) or not Iptv_Ended([{ a: 1, b: 2 }], now) or Iptv_Ended([{ a: 1, b: now + 9 }], now) then print "FAILED ended" : ok = false
    body = FormatJson({ epg_listings: [{ start_timestamp: now - 60, stop_timestamp: now + 600, title: "SportsCenter", description: "" }, { start_timestamp: (now + 600).ToStr(), stop_timestamp: (now + 900).ToStr(), title: "TmV3cw==" }] })
    l = Iptv_ShortParse(body, 0, now - 10800)
    if l.Count() <> 2 then
        print "FAILED parse"; l.Count() : ok = false
    else if l[0].t <> "SportsCenter" or l[1].t <> "News"
        print "FAILED titles "; l[0].t; l[1].t : ok = false
    end if
    if ok then print "ALL PASSED"
end sub
