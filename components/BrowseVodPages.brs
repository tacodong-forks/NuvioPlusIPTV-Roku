function BrowseVod_Limit() as integer
    return 28
end function

function BrowseVod_Window(offset as integer, total as integer) as object
    limit = BrowseVod_Limit()
    last = 0
    if total > 0 then last = Int((total - 1) / limit) * limit
    if offset < 0 then offset = 0
    if offset > last then offset = last
    offset = Int(offset / limit) * limit
    return { offset: offset, page: Int(offset / limit) + 1, pages: Int(last / limit) + 1, prev: offset > 0, more: offset < last }
end function
