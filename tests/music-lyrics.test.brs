' uses: components/Util.brs components/MusicLyrics.brs
sub Main()
    ok = true
    lf = Chr(10)
    cr = Chr(13)
    text = Chr(65279) + "[ar:Test]" + cr + lf + "[00:05.7]Later" + cr + "[00:01.05][00:09.015]<R><00:01.05>First" + lf + "[offset:+100]" + lf + "[00:12.00]"
    result = MuL_Parse(text, true)
    ok = Check("timed", result.status = "ready" and result.timed and result.lines.Count() = 4) and ok
    rows = result.lines
    ok = Check("stamps, order, fraction, offset", rows[0].ms = 950 and rows[1].ms = 5600 and rows[2].ms = 8915 and rows[3].ms = 11900) and ok
    ok = Check("enhanced timestamps stripped without changing text", rows[0].text = "First" and rows[2].text = "First") and ok
    ok = Check("intro", MuL_Line(rows, 949) = -1) and ok
    ok = Check("exact cue", MuL_Line(rows, 950) = 0) and ok
    ok = Check("forward and backward seek", MuL_Line(rows, 9999) = 2 and MuL_Line(rows, 1000) = 0) and ok
    ok = Check("outro", MuL_Line(rows, 20000) = 3 and rows[3].text = "") and ok
    ok = Check("duplicate stamp", MuL_Line([{ ms: 0 }, { ms: 0 }, { ms: 4 }], 0) = 1) and ok
    ok = Check("empty cue list", MuL_Line([], 0) = -1) and ok
    result = MuL_Parse("[00:00]甲" + lf + "[00:01]" + lf + "[00:02]かな" + lf + "[00:03]" + lf + "[00:06]한글", true)
    ok = Check("ignore short gaps, keep instrumental breaks and preserve Unicode", result.lines.Count() = 4 and result.lines[0].text = "甲" and result.lines[1].text = "かな" and result.lines[2].text = "" and result.lines[3].text = "한글") and ok
    result = MuL_Parse(lf + "はじめ" + lf + lf + "다음" + lf, false)
    ok = Check("plain stanza breaks", not result.timed and result.lines.Count() = 3 and result.lines[1].text = "") and ok
    ok = Check("invalid or empty", MuL_Parse("[00:99]Bad", true).status = "empty" and MuL_Parse("[ar:Test]", false).status = "empty") and ok
    ok = Check("safe exact filename", MuL_FileStem("Ab_12-c") = "NuvioLyrics/Ab_12-c" and MuL_FileStem("../other") = "" and MuL_FileStem("abc" + lf) = "") and ok
    if ok then print "PASS music lyrics" else print "FAIL music lyrics"
end sub

function Check(label as string, ok as boolean) as boolean
    if not ok then print "FAIL " + label
    return ok
end function
