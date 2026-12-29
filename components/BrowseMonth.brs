function BrowseMonth_Start(day as integer, offset as integer) as integer
    p = Cal_DayParts(day)
    n = p.y * 12 + p.m - 1 + offset
    return Cal_DayNum(Int(n / 12), n mod 12 + 1, 1)
end function

' Weekday numbers are Sunday=0 through Saturday=6.
function BrowseMonth_Grid(month as integer, weekday as integer) as object
    nextMonth = BrowseMonth_Start(month, 1)
    lead = (month + 4 - weekday + 7) mod 7
    start = month - lead
    count = Int((nextMonth - start + 6) / 7) * 7
    return { start: start, count: count, ending: nextMonth }
end function

function BrowseMonth_Bounds(today as integer, entries as object) as object
    last = BrowseMonth_Start(today, 1)
    for each e in entries
        if e.day > last then last = BrowseMonth_Start(e.day, 0)
    end for
    return { first: BrowseMonth_Start(today, -1), last: last }
end function
