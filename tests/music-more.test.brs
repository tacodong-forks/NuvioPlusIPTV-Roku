' uses: components/Util.brs components/I18n.brs components/NuTube.brs components/Music.brs components/MusicLibrary.brs components/MusicCurate.brs components/MusicLocal.brs
sub Main()
    a = { id: "a", kind: "song", t: "Zulu", a: "Beta", plays: 4 }
    b = { id: "b", kind: "song", t: "Alpha", a: "Gamma", plays: 1 }
    c = { id: "c", kind: "song", t: "Charlie", a: "Alpha" }
    recent = [a, b]
    ok = Mu_LibraryView(recent, 1, "", recent)[0].id = "b"
    ok = ok and Mu_LibraryView(recent, 2, "", recent)[0].id = "a"
    ok = ok and Mu_LibraryView([b, a, c], 3, "", recent)[0].id = "a"
    ok = ok and Mu_LibraryView(recent, 0, " GAMMA ", recent)[0].id = "b"
    ok = ok and Mu_LibraryView(recent, 0, "no match", recent).Count() = 0
    ok = ok and recent[0].id = "a"
    fresh = Mu_Curate(recent, [a, c, c], true)
    ok = ok and fresh.Count() = 1 and fresh[0].id = "c"
    picks = Mu_Curate(recent, [c], false)
    ok = ok and picks.Count() = 3 and picks[0].id = "c" and picks[1].id = "a"
    packed = Mu_HistoryPack([a, b])
    unpacked = Mu_HistoryUnpack(packed)
    ok = ok and unpacked.Count() = 2 and unpacked[0].plays = 4 and unpacked[1].t = "Alpha"
    fixture = []
    for i = 1 to 180
        fixture.Push({ id: i.ToStr(), t: String(80, "A"), a: String(48, "B"), kind: "song" })
    end for
    packed = Mu_HistoryPack(fixture, 180, 10000)
    ok = ok and Mu_LocalBytes(packed) <= 10000 and Mu_HistoryUnpack(packed).Count() > 24
    backup = Mu_HistoryPack(fixture)
    ok = ok and Mu_LocalBytes(backup) <= 2500 and Mu_HistoryUnpack(backup).Count() <= 25
    ok = ok and Mu_MediaReserve(10002, "k", "[]", "[1]") and not Mu_MediaReserve(10000, "k", "[]", "[1]")
    ok = ok and Mu_MediaReserve(9999, "k", "[1]", "[]")
    playlists = [{ id: "list", t: "Name", songs: [a, b] }]
    legacy = Mu_PlaylistsUnpack(FormatJson(playlists))
    compact = Mu_PlaylistsPack(legacy)
    ok = ok and Len(compact) < Len(FormatJson(playlists)) and Mu_PlaylistsUnpack(compact)[0].songs[1].id = "b"
    fixtureState = { value: packed, fail: true }
    sec = { fixture: fixtureState, Exists: MockMediaExists, Read: MockMediaRead, Write: MockMediaWrite, Flush: MockMediaFlush }
    reg = { GetSpaceAvailable: MockMediaSpace }
    ok = ok and not Mu_MediaWrite(reg, sec, "history", backup) and fixtureState.value = packed
    ok = ok and Mu_MediaWrite(reg, sec, "history", backup) and fixtureState.value = backup
    order = [a, b, c]
    ok = ok and Mu_LocalMove(order, 1, -1) and order[0].id = "b" and not Mu_LocalMove(order, 0, -1)
    ok = ok and Mu_Forgotten([a, b], [{ id: "b", heardAt: 9999999 }], 10000000&, 0).Count() = 1
    if ok then print "ALL PASSED" else print "FAIL: Library or curation"
end sub

function MockMediaExists(key as string) as boolean
    return true
end function

function MockMediaRead(key as string) as string
    return m.fixture.value
end function

function MockMediaWrite(key as string, value as string) as boolean
    m.fixture.value = value
    return true
end function

function MockMediaFlush() as boolean
    if not m.fixture.fail then return true
    m.fixture.fail = false
    return false
end function

function MockMediaSpace() as integer
    return 10000
end function
