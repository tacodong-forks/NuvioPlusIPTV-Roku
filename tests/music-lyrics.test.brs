' uses: components/Util.brs components/NuTube.brs components/MusicLyrics.brs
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
    ok = Check("credits go, other recordings stay", MuL_Name("Song (feat. X) [Official Video]") = "Song" and MuL_Name("Song (Live)") = "Song (Live)" and MuL_Name("Song ft. X") = "Song") and ok
    ok = Check("first artist", MuL_Artist("A, B & C") = "A" and MuL_Artist("Band - Topic") = "Band") and ok
    ok = Check("seconds", MuL_Seconds("3:45") = 225 and MuL_Seconds("1:00:08") = 3608 and MuL_Seconds("") = 0) and ok
    hits = [{ trackName: "Song (Live)", duration: 200.0, syncedLyrics: "live", plainLyrics: "live" }, { trackName: "Song", duration: 209.0, syncedLyrics: "far", plainLyrics: "plain" }, { trackName: "song", duration: 201.4, syncedLyrics: "near", plainLyrics: "x" }]
    pick = MuL_Pick(hits, "Song", 200)
    ok = Check("same recording", pick.timed and pick.text = "near") and ok
    pick = MuL_Pick(hits, "Song", 214)
    ok = Check("another length isn't timed", not pick.timed and pick.text = "plain") and ok
    ok = Check("another song", MuL_Pick(hits, "Other", 200) = invalid and MuL_Pick(hits, "Song", 400) = invalid and MuL_Pick(invalid, "Song", 1) = invalid) and ok
    named = [{ trackName: "Song", artistName: "Someone Else", duration: 200.0, syncedLyrics: "wrong" }, { trackName: "Song", artistName: "The Band", duration: 202.0, syncedLyrics: "right" }, { trackName: "Song", artistName: "The Band", duration: "?", syncedLyrics: "odd" }]
    ok = Check("another artist's song", MuL_Pick(named, "Song", 200, "Band").text = "right" and MuL_SameArtist("周杰倫", "Jay Chou") and not MuL_SameArtist("Adele", "Sia")) and ok
    korean = [{ text: "(안녕하세요)" }, { text: "그대" }, { text: "Hey" }]
    mixed = [{ ms: 0, text: "Hello you" }, { ms: 5, text: "그대" }, { ms: 9, text: "Goodbye" }]
    ok = Check("no empty brackets", MuL_Shown([{ text: "Hello again (그대)" }], false)[0].text = "Hello again") and ok
    ok = Check("unreadable lyrics", MuL_Shown(korean, false).Count() = 0 and MuL_Shown(mixed, true).Count() = 3 and MuL_Shown(mixed, true)[1].text = "" and MuL_Shown(mixed, false).Count() = 2 and MuL_Shown(mixed, true)[2].text = "Goodbye") and ok
    page = { tabs: [{ tabRenderer: { title: "Up next" } }, { tabRenderer: { endpoint: { browseEndpoint: { browseId: "MPLYt_x" } } } }] }
    ok = Check("lyrics page", MuL_PageId(page) = "MPLYt_x" and MuL_PageId(invalid) = "") and ok
    if ok then print "ALL PASSED" else print "FAIL music lyrics"
end sub

function Check(label as string, ok as boolean) as boolean
    if not ok then print "FAIL " + label
    return ok
end function
