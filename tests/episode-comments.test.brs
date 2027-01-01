' uses: components/Util.brs components/tasks/MetaTask.brs
sub Main()
    list = Comments_Parse([{ comment: " A review ", user: { username: "viewer" }, spoiler: true, review: true, likes: 5, user_stats: { rating: 8 } }, { comment: " " }, { comment: "[spoiler]Second[/spoiler]" }])
    if list.Count() <> 2 or list[0].text <> "A review" or list[0].rating <> 8 or list[0].likes <> 5 or list[0].spoiler <> true then stop
    if list[0].user <> "viewer" or list[1].user <> "Trakt" or list[1].spoiler <> true then stop
    if Comments_Parse({}).Count() <> 0 then stop
    print "ALL PASSED"
end sub
