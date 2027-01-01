' uses: components/Util.brs components/EpisodeShuffle.brs
function St_WatchedKey(id as string, season as dynamic, episode as dynamic) as string
    return id + ":" + Str_Any(season) + ":" + Str_Any(episode)
end function
sub Main()
    seen = { "tt1:1:1": true }
    recap = { id: "recap", season: 0, episode: 1 }
    first = { id: "first", season: 1, episode: 1, released: "2020-12-31" }
    second = { id: "second", season: 1, episode: 2 }
    future = { id: "future", season: 2, episode: 1, released: "2029-01-01" }
    seasons = [{ episodes: [recap] }, { episodes: [first, second] }, { episodes: [future] }]
    pool = Shuffle_Pool(seasons, "2021-01-01", seen, "tt1", false, "")
    if pool.Count() <> 2 or pool[0].video.id <> "first" then stop
    pool = Shuffle_Pool(seasons, "2021-01-01", seen, "tt1", true, "")
    if pool.Count() <> 1 or pool[0].video.id <> "second" then stop
    pool = Shuffle_Pool(seasons, "2021-01-01", seen, "tt1", false, "first")
    if pool.Count() <> 1 or pool[0].video.id <> "second" then stop
    previous = Episode_PreviousSeasons(seasons, future)
    if previous.Count() <> 2 or previous[1].id <> "second" then stop
    print "ALL PASSED"
end sub
