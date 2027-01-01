function Person_Credits(data as object, department = "" as string) as object
    out = []
    department = LCase(department.Trim())
    preferCrew = department <> "" and department <> "acting" and department <> "actors"
    for each media in ["movie", "tv"]
        primary = Person_CreditGroup(data.cast, media, true)
        secondary = Person_CreditGroup(data.crew, media, false)
        if primary.Count() = 0 or (preferCrew and secondary.Count() > 0) then primary = secondary
        out.Append(primary)
    end for
    ' Stable year ordering, preserving Android's rating order within each media type.
    for i = 0 to out.Count() - 1
        out[i].order = (9999 - out[i].year) * 100000 + i
    end for
    out.SortBy("order")
    return out
end function

function Person_CreditGroup(raw as dynamic, media as string, acting as boolean) as object
    out = []
    if type(raw) <> "roArray" then return out
    kind = "movie"
    if media = "tv" then kind = "series"
    host = CreateObject("roRegex", "\b(co-?)?host(s|ess)?\b", "i")
    for each credit in raw
        if Str_Of(credit.media_type) <> media then continue for
        if acting and media = "tv" and type(credit.genre_ids) = "roArray"
            guest = false
            for each genre in credit.genre_ids
                if genre = 10767 and not host.IsMatch(Str_Of(credit.character)) then guest = true
            end for
            if guest then continue for
        end if
        id = Str_Any(credit.id)
        poster = Str_Of(credit.poster_path)
        if id.ToInt() <= 0 or poster = "" then continue for
        name = Str_Of(credit.title)
        date = Str_Of(credit.release_date)
        if name = "" then name = Str_Of(credit.original_title)
        if media = "tv"
            name = Str_Of(credit.name)
            if name = "" then name = Str_Of(credit.original_name)
            date = Str_Of(credit.first_air_date)
        end if
        if name <> ""
            out.Push({ year: Left(date, 4).ToInt(), id: "tmdb:" + id, kind: kind, name: name, poster: "https://image.tmdb.org/t/p/w342" + poster, vote: Val(Str_Any(credit.vote_average)) })
        end if
    end for
    out.SortBy("vote", "r")
    unique = []
    seen = {}
    for each row in out
        if not seen.DoesExist(row.id) then unique.Push(row)
        seen[row.id] = true
    end for
    return unique
end function

function Person_BioPages(bio as string) as object
    text = Str_OneLine(bio)
    pages = []
    while Len(text) > 0
        n = Len(text)
        if n > 560
            n = 560
            while n > 410 and Mid(text, n, 1) <> " "
                n--
            end while
        end if
        pages.Push(Left(text, n).Trim())
        text = Mid(text, n + 1).Trim()
    end while
    return pages
end function
