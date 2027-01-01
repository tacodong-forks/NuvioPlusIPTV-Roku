' One pass over the displayed channels in a Task. The final TSV column has
' original tvg-id and name, not the display/EPG fallbacks. Backed-up feeds
' with a collision in this playlist are not eligible for an exact match.
function SCF_Candidates(rows as object, wanted as object, aliases as object) as object
    matches = SSync_Map()
    for each line in rows
        f = line.Split(Chr(9))
        if f.Count() < 7 then continue for
        ' Without the last columns, the shown name and guide ID are the original ones.
        tvg = f[5]
        name = f[1]
        if f.Count() >= 10
            tvg = f[8]
            name = f[9]
        end if
        if name = "" then continue for
        cut = Instr(1, f[0], ":")
        if cut <= 1 then continue for
        src = aliases[Left(f[0], cut - 1)]
        if src = invalid then continue for
        key = src + "|" + tvg + "|" + name
        if not wanted.DoesExist(key) then continue for
        if matches.DoesExist(key) then matches[key] = "" else matches[key] = f[0]
    end for
    return matches
end function

function SCF_Project(rows as object, cloud as object, aliases as object) as object
    wanted = SSync_Map()
    if cloud.favs <> invalid
        for each key in cloud.favs
            wanted[key] = true
        end for
    end if
    if cloud.groups <> invalid
        for each g in cloud.groups
            for each key in g.keys
                wanted[key] = true
            end for
        end for
    end if
    matches = SSync_Map()
    if wanted.Count() > 0 then matches = SCF_Candidates(rows, wanted, aliases)
    out = { favs: invalid, groups: invalid }
    if cloud.favs <> invalid
        out.favs = SSync_Map()
        for each key in cloud.favs
            out.favs[key] = Str_Of(matches[key])
        end for
    end if
    if cloud.groups <> invalid
        out.groups = SSync_Map()
        for each g in cloud.groups
            keys = []
            seen = SSync_Map()
            for each key in g.keys
                k = Str_Of(matches[key])
                if k <> "" and not seen.DoesExist(k)
                    seen[k] = true
                    keys.Push(k)
                end if
            end for
            out.groups[g.id] = { name: g.name, keys: keys, complete: keys.Count() = SSL_Set(g.keys).Count() }
        end for
    end if
    return out
end function

' A record is owned only if we actually added it. Empty match means still
' present remotely but unavailable here: never mistake that for a removal.
function SCF_Favs(local as object, base as object, remote as object) as object
    keep = SSL_Set(local)
    old = SSync_Map()
    old.Append(base)
    for each id in old
        k = Str_Of(old[id])
        if k <> "" and not keep.DoesExist(k) then old[id] = ""
        if not remote.DoesExist(id) and k <> "" then keep.Delete(k)
    end for
    out = []
    for each k in local
        if keep.DoesExist(k) then out.Push(k)
    end for
    for each id in remote
        k = remote[id]
        if old.DoesExist(id) or k = "" then continue for
        old[id] = ""
        if not keep.DoesExist(k)
            old[id] = k
            keep[k] = true
            out.Push(k)
        end if
    end for
    ' Forget an upstream deletion only while we still owned the entry. A
    ' local removal or edit remains a veto even after a remote re-add.
    for each id in old.Keys()
        if not remote.DoesExist(id) and old[id] <> "" then old.Delete(id)
    end for
    return { local: out, base: old }
end function

function SCF_Groups(local as object, base as object, remote as object) as object
    out = {}
    out.Append(local)
    nextBase = SSync_Map()
    nextBase.Append(base)
    for each id in nextBase.Keys()
        prior = nextBase[id]
        if IsBool(prior) then continue for
        if out[id] = invalid or FormatJson(out[id]) <> FormatJson(prior)
            nextBase[id] = false
        else if not remote.DoesExist(id)
            out.Delete(id)
            nextBase.Delete(id)
        end if
    end for
    for each id in remote
        if IsBool(nextBase[id]) then continue for
        g = remote[id]
        prior = nextBase[id]
        if prior = invalid and out[id] <> invalid
            nextBase[id] = false
        else if prior <> invalid and not g.complete
            ' Don't remove members just because a source is unavailable.
            continue for
        else if prior <> invalid or g.complete or g.keys.Count() > 0
            item = { name: g.name, keys: g.keys }
            out[id] = item
            nextBase[id] = item
        end if
    end for
    return { local: out, base: nextBase }
end function
