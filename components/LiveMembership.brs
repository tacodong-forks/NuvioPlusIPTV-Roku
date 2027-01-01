function LiveMembership_Append(list as object, additions as object) as object
    seen = {}
    out = []
    for each key in list
        if not seen.DoesExist(key)
            seen[key] = true
            out.Push(key)
        end if
    end for
    for each key in additions
        if not seen.DoesExist(key)
            seen[key] = true
            out.Push(key)
        end if
    end for
    return out
end function

function LiveMembership_Checked(list as object, edits as object) as object
    out = []
    for each key in list
        if not edits.DoesExist(key) or edits[key] = true
            out.Push(key)
            edits.Delete(key)
        end if
    end for
    for each key in edits
        if edits[key] = true then out.Push(key)
    end for
    return out
end function
