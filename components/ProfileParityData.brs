function Prof_AmbientToggle(picked as object, choice as string) as object
    kept = []
    if choice = "auto" then return kept
    for each key in picked
        if key <> choice then kept.Push(key)
    end for
    if kept.Count() = picked.Count() and kept.Count() < 3 then kept.Push(choice)
    return kept
end function
