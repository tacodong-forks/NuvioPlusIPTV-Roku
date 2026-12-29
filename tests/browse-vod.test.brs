' uses: components/BrowseVodPages.brs
sub Main()
    empty = BrowseVod_Window(999, 0)
    if empty.offset <> 0 or empty.more or empty.prev then stop
    first = BrowseVod_Window(-1, 10000)
    if first.offset <> 0 or not first.more or first.prev or first.pages <> 358 then stop
    exact = BrowseVod_Window(28, 56)
    if exact.page <> 2 or exact.more or not exact.prev then stop
    last = BrowseVod_Window(99999, 10000)
    if last.offset <> 9996 or last.page <> 358 or last.more then stop
    middle = BrowseVod_Window(57, 10000)
    if middle.offset <> 56 or not middle.more or not middle.prev then stop
    print "Browse VOD paging: 5 checks passed"
end sub
