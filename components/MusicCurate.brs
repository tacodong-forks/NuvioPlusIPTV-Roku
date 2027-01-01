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
