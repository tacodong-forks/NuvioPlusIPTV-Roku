' Bounded curation from the local listening history and public song radio.
function Mu_Curate(recent as object, radio as object, discoveries as boolean) as object
    heard = Mu_SongsOf(recent)
    fresh = Mu_NewSongs(heard, Mu_SongsOf(radio))
    if discoveries then return fresh
    picks = []
    for i = 0 to 5
        if i < fresh.Count() then picks.Push(fresh[i])
        if i < heard.Count() then picks.Push(heard[i])
    end for
    return picks
end function

function Mu_Forgotten(liked as object, recent as object, now as longinteger, skip as integer) as object
    out = []
    for i = skip to liked.Count() - 1
        it = liked[i]
        at = Nu_IndexOf(recent, it.id)
        if at >= 0 and ToInt(recent[at].heardAt, now) >= now - 30 * 86400 then continue for
        out.Push(it)
        if out.Count() >= 12 then exit for
    end for
    return out
end function
