' uses: components/Calendar.brs components/BrowseMonth.brs
sub Main()
    feb = Cal_DayNum(2024, 2, 1)
    grid = BrowseMonth_Grid(feb, 1)
    if grid.start <> Cal_DayNum(2024, 1, 29) or grid.ending <> Cal_DayNum(2024, 3, 1) or grid.count <> 35 then stop
    aug = Cal_DayNum(2020, 8, 1)
    grid = BrowseMonth_Grid(aug, 0)
    if grid.start <> Cal_DayNum(2020, 7, 26) or grid.count <> 42 then stop
    if BrowseMonth_Start(Cal_DayNum(2026, 12, 31), 1) <> Cal_DayNum(2027, 1, 1) then stop
    bounds = BrowseMonth_Bounds(feb + 2, [{ day: Cal_DayNum(2024, 6, 28) }])
    if bounds.first <> Cal_DayNum(2024, 1, 1) or bounds.last <> Cal_DayNum(2024, 6, 1) then stop
    if BrowseMonth_Bounds(feb, []).last <> Cal_DayNum(2024, 3, 1) then stop
    print "Browse month: 5 checks passed"
end sub
