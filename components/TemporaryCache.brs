' Never sweep a volume: Store also keeps durable data in cachefs:/ and tmp:/.
function TempCache_Path(dir as string, name as string, pid as string) as string
    if dir = "cachefs:/p/" or dir = "tmp:/p/"
        if CreateObject("roRegex", "^[0-9a-f]{32}\.img$", "i").IsMatch(name) then return dir + name
    else if dir = "cachefs:/" or dir = "tmp:/"
        if CreateObject("roRegex", "^[A-Za-z0-9_-]+$", "").IsMatch(pid)
            if name = "cal_" + pid + ".json" then return dir + name
            if dir = "cachefs:/" and name = "home_" + pid + ".json" then return dir + name
        end if
    end if
    return ""
end function
