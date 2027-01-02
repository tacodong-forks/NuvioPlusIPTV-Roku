' uses: components/Util.brs components/Rich.brs components/Streams.brs components/PlaybackOptions.brs
sub Main()
    nl = Chr(10)
    bolt = Chr(9889)
    ok = Rich_Mark("Plain 4K") = ""
    ok = Rich_Mark("Año") = "" and ok
    ok = Rich_Mark(Chr(9635) + " HEVC") = "<s>" + Chr(9635) + " </s>HEVC" and ok
    ok = Rich_Mark("4K" + Chr(8205) + bolt) = "4K<y>" + bolt + "</y>" and ok
    ok = Rich_Plain(Rich_Mark("a" + bolt + "b")) = "a" + bolt + "b" and ok
    ok = Instr(1, Rich_Mark("<s>" + bolt), "<s>") = 0 and ok
    if not ok then print "marks "; Rich_Mark(Chr(9635) + " HEVC"); "|"; Rich_Mark("4K" + Chr(8205) + bolt)
    hints = { videoSize: 11059632538, filename: "x.mkv" }
    about = Chr(9635) + " HEVC" + nl + "[TB] Torrentio"
    s = Stream_Build({ name: " 4K " + bolt, title: "T", description: about, behaviorHints: hints }, "u", { name: "A", logo: "", order: 0 }, [], true)
    good = s.shownName = " 4K " + bolt and s.shownDesc = about and s.size = "10.3 GB" and s.chips.Count() = 0
    if not good then print "built "; FormatJson(s)
    s = Stream_Build({ title: "Only 2.1 GB" }, "u", { name: "A", logo: "", order: 0 }, [], true)
    good = good and s.shownName = "Only 2.1 GB" and s.size = ""
    rules = Badge_Compile(Badge_Compact({ filters: [{ name: "4K", pattern: "(?i)4k", imageURL: "i.png", tagStyle: "filled", borderColor: "#112233" }] }))
    s = Stream_Build({ name: "4K" }, "u", { name: "A", logo: "", order: 0 }, rules, true)
    good = good and s.badges.Count() = 1 and s.badges[0].s = "filled" and s.badges[0].b = "0x112233FF"
    pat = Badge_Pattern("(?i)web[\u200b\u2010-]?dl\\u0041\u002e\d")
    good = good and pat = "(?i)web[" + Chr(8203) + Chr(8208) + "-]?dl\\u0041\x2e\d"
    good = good and Badge_Pattern("a\d") = "a\d"
    if not good then print "pattern "; pat
    steps = Opt_RokuOpacity(0) = "Off" and Opt_RokuOpacity(53) = "75%" and Opt_RokuOpacity(90) = "100%"
    if ok and good and steps then print "ALL PASSED" else print "FAILED "; ok; good; steps
end sub
