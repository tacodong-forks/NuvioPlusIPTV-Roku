' uses: components/Util.brs components/PersonalListsData.brs
sub Main()
    rows = Personal_Parse("mdblist", [{ id: 1, type: "static", name: "Personal", private: false }, { id: 2, type: "dynamic" }, { id: 3, type: "static", dynamic: true }])
    if rows.Count() <> 1 or rows[0].privacy <> "public" then stop
    edit = Personal_Request("mdblist", { action: "save", name: " Title ", privacy: "private", id: 3 })
    if edit.path <> "/lists/3" or edit.method <> "PUT" or edit.body.name <> "Title" or not edit.body.private then stop
    create = Personal_Request("trakt", { action: "save", name: "Name", privacy: "friends" })
    if create.path <> "/users/me/lists" or create.body.privacy <> "friends" then stop
    rank = Personal_Request("trakt", { action: "rank", rank: [2, 1] })
    if rank.path <> "/users/me/lists/reorder" or rank.body.rank[1] <> 1 then stop
    if Personal_Request("mdblist", { action: "rank", rank: [1] }) <> invalid then stop
    if Personal_MdbQuery("", 100) <> "&offset=100" then stop
    if Personal_MdbQuery("token", 100) <> "&cursor=token" then stop
    if Personal_Header({ headers: { "x-pagination-page-count": "4" } }, "X-Pagination-Page-Count") <> "4" then stop
    print "ALL PASSED"
end sub
