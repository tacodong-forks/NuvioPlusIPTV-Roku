sub init()
    m.top.functionName = "readPage"
end sub

sub readPage()
    p = m.top.params
    if p = invalid then p = {}
    if m.top.groupsProfile <> ""
        m.vodTaskPid = m.top.groupsProfile
        locked = false
        info = Vod_Info()
        if info <> invalid and Vod_Access().locked
            for each g in info.groups
                if LiveAccess_Adult(Str_Of(g.name)) or g.adult = true then locked = true
            end for
        end if
        m.top.result = { pid: m.vodTaskPid, groups: Vod_Catalogs({}), locked: locked, cached: info <> invalid }
        return
    end if
    root = CreateObject("roSGNode", "ContentNode")
    count = 0
    if p.mode = "rows"
        for each cat in p.cats
            data = Vod_Row(cat, 20)
            count = count + BrowseVod_Row(root, BrowseVod_Title(cat, p.names), cat.key, data.items)
        end for
    else if p.mode = "search"
        for each found in Vod_Search(p.query, 40, p.only)
            items = []
            for each meta in found.metas
                items.Push(Catalog_ItemData(meta, found.kind, ""))
            end for
            count = count + BrowseVod_Row(root, TypePlural(found.kind), "search:" + found.kind, items)
        end for
    else
        page = Vod_Page(ToInt(p.gid, -1), ToInt(p.offset, 0), BrowseVod_Limit(), Str_Of(p.sort))
        count = page.items.Count()
        for i = 0 to count - 1
            if i mod BrowseVod_Cols() = 0 then row = root.createChild("ContentNode")
            Content_Item(row, page.items[i])
        end for
    end if
    m.top.content = root
    m.top.result = { count: count }
end sub

' The playlist's name only where two of them have a category called the same.
function BrowseVod_Title(cat as object, names as dynamic) as string
    title = Str_Glyphs(BrowseVod_Name(cat)).Trim()
    if Bool_Of(cat.same, false) and type(names) = "roAssociativeArray" and Str_Of(names[Str_Of(cat.lst)]) <> "" then title = title + "  ·  " + Str_Of(names[cat.lst])
    return title
end function

function BrowseVod_Row(root as object, title as string, key as string, items as object) as integer
    if items.Count() = 0 then return 0
    row = root.createChild("ContentNode")
    row.title = title
    row.addFields({ key: key, shape: "poster" })
    for each it in items
        Content_Item(row, it)
    end for
    return items.Count()
end function
