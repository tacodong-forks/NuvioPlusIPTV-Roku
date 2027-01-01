function Person_Credits(data as object) as object
    out = []
    seen = {}
    for each group in [data.cast, data.crew]
        if type(group) = "roArray"
            for each credit in group
                media = Str_Of(credit.media_type)
                id = Str_Any(credit.id)
                name = Str_Of(credit.title)
                if media = "tv" then name = Str_Of(credit.name)
                key = media + ":" + id
                if (media = "tv" or media = "movie") and id.ToInt() > 0 and name <> "" and not seen.DoesExist(key)
                    seen[key] = true
                    kind = "movie"
                    if media = "tv" then kind = "series"
                    poster = Str_Of(credit.poster_path)
                    if poster <> "" then poster = "https://image.tmdb.org/t/p/w342" + poster
                    out.Push({ id: "tmdb:" + id, kind: kind, name: name, poster: poster })
                end if
            end for
        end if
    end for
    return out
end function
