sub init()
    m.top.functionName = "readPage"
end sub

sub readPage()
    if m.top.groupsProfile <> ""
        m.vodTaskPid = m.top.groupsProfile
        m.top.result = { pid: m.vodTaskPid, groups: Vod_Catalogs({}) }
        return
    end if
    limit = BrowseVod_Limit()
    if m.top.query = ""
        group = Vod_Group(m.top.gid)
        total = 0
        if group <> invalid then total = ToInt(group.n, 0)
        window = BrowseVod_Window(m.top.offset, total)
        page = Vod_Page(m.top.gid, window.offset, limit)
        m.top.content = BrowseVod_Content(page.items)
        m.top.result = { window: window }
    else
        items = []
        for each row in Vod_Search(m.top.query, limit)
            if row.kind = m.top.kind
                for each meta in row.metas
                    items.Push(Catalog_ItemData(meta, row.kind, ""))
                end for
            end if
        end for
        m.top.content = BrowseVod_Content(items)
        m.top.result = {}
    end if
end sub

function BrowseVod_Content(items as object) as object
    root = CreateObject("roSGNode", "ContentNode")
    for i = 0 to items.Count() - 1
        if i mod 7 = 0 then row = root.createChild("ContentNode")
        Content_Item(row, items[i])
    end for
    return root
end function
