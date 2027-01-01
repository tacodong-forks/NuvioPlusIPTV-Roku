function ColSearch_Run(result as object, req as object) as object
    mode = Str_Of(req.sourceType)
    query = Str_Of(req.query).EncodeUriComponent()
    integ = St_Integrations()
    r = { code: 0, json: invalid }
    if mode = "TRAKT" and Key_TraktId(integ) <> ""
        headers = { "trakt-api-key": Key_TraktId(integ), "trakt-api-version": "2", "Content-Type": "application/json" }
        r = Http_Request("GET", "https://api.trakt.tv/search/list?query=" + query + "&limit=24", headers, invalid, 12000)
    else if mode = "MDBLIST" and Mdb_Ready(integ)
        r = Mdb_Get("/lists/search?query=" + query, integ, 12000)
    else if ColSearch_TmdbPath(mode) <> "" and Key_Tmdb(integ) <> ""
        url = "https://api.themoviedb.org/3/search/" + ColSearch_TmdbPath(mode) + "?api_key=" + Key_Tmdb(integ) + "&language=" + Tmdb_Lang() + "&query=" + query
        r = Http_Request("GET", url, {}, invalid, 12000)
    end if
    result.lookup = req
    result.matches = ColSearch_Results(r.json, mode)
    if r.code < 200 or r.code >= 300 or r.json = invalid then result.error = L("No se pudo conectar")
    return result
end function
