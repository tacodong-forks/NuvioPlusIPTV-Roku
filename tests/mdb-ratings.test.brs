' uses: components/Util.brs components/I18n.brs components/Mdb.brs
sub Main()
    ok = true
    all = { imdb: true, tomatoes: true, audience: true, metacritic: true, letterboxd: true, tmdb: true, trakt: true }
    list = [{ source: "letterboxd", value: 3.8, score: 76 }, { source: "metacritic", value: 85 }, { source: "popcorn", value: 55 }, { source: "tomatoes", value: 97 }, { source: "tmdb", value: 81 }, { source: "trakt", value: 75 }, { source: "imdb", value: 7.2 }, { source: "imdb", value: 1.0 }, { source: "mystery", value: 5 }]
    ok = Check("order and numbers", Told(Mdb_Row(list, all)), "imdb 7.2,trakt 75,tmdb 81,tomatoes 97%,audience 55%,letterboxd 3.8,metacritic 85") and ok
    row = Mdb_Row(list, all)
    ok = Check("colors", row[0].color + row[6].color, "0xF5C518FF0xFFCC33FF") and ok
    ok = Check("a poor audience score has its own icon", row[4].icon, "pkg:/images/s/mdb_audience_stale.png") and ok
    ok = Check("only the ones turned on", Told(Mdb_Row(list, { imdb: true, tmdb: false })), "imdb 7.2") and ok
    ok = Check("no value, too high or nothing", Told(Mdb_Row([{ source: "imdb", value: invalid }, { source: "tomatoes", value: 0 }, { source: "trakt", value: 400 }], all)) + Told(Mdb_Row(invalid, all)), "") and ok
    if ok then print "ALL PASSED"
end sub

function Told(row as object) as string
    out = []
    for each r in row
        out.Push(r.source + " " + r.value)
    end for
    return out.Join(",")
end function

function Check(name as string, got as dynamic, want as dynamic) as boolean
    if got = want then return true
    print "FAILED "; name; ": "; got; " instead of "; want
    return false
end function
