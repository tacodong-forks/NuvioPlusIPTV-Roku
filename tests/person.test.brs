' uses: components/Util.brs components/PersonData.brs
sub Main()
    movie = { media_type: "movie", id: 8, title: "Movie", poster_path: "/one", release_date: "2020", vote_average: 7 }
    newer = { media_type: "movie", id: 9, title: "Newer", poster_path: "/two", release_date: "2022", vote_average: 4 }
    crew = { media_type: "movie", id: 10, title: "Crew", poster_path: "/three" }
    show = { media_type: "tv", id: 8, name: "Show", poster_path: "/four", first_air_date: "2020" }
    talk = { media_type: "tv", id: 100, name: "Talk", poster_path: "/five", genre_ids: [10767], character: "Self - Guest" }
    data = { cast: [movie, newer, movie, show, talk, { media_type: "movie", id: 90, title: "No poster" }], crew: [crew] }
    rows = Person_Credits(data)
    if rows.Count() <> 3 or rows[0].name <> "Newer" or rows[1].name <> "Movie" or rows[2].name <> "Show" then stop
    rows = Person_Credits(data, "Directing")
    if rows.Count() <> 2 or rows[0].name <> "Show" or rows[1].name <> "Crew" then stop
    print "ALL PASSED"
end sub
