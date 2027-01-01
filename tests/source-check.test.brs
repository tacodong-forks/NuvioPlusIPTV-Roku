' uses: components/Util.brs components/SourceCheck.brs
sub Main()
    ok = true
    for each code in [200, 206, 302, 400, 403, 405, 501]
        if not Source_HeadOk(code) then ok = false: print "should pass "; code
    end for
    for each code in [-6, 0, 401, 404, 500, 503]
        if Source_HeadOk(code) then ok = false: print "should fail "; code
    end for
    if ok then print "ALL PASSED" else print "FAILED"
end sub
