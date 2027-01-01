' uses: components/Util.brs components/PersonData.brs
sub Main()
    movie = { media_type: "movie", id: 8, title: "Movie", poster_path: "/one" }
    rows = Person_Credits({ cast: [movie], crew: [movie, { media_type: "tv", id: 8, name: "Show" }] })
    if rows.Count() <> 2 or rows[0].poster = "" or rows[1].kind <> "series" then stop
    print "ALL PASSED"
end sub
