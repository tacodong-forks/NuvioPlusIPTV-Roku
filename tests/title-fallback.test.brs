' uses: components/Util.brs components/I18n.brs
sub Main()
    m.i18n = { "Sin título": "Untitled" }
    if Cjk_Title("中文", "The Story") <> "The Story" then stop
    if Cjk_Title("中文 | The Story") <> "The Story" then stop
    if Cjk_Title("中文") <> "Untitled" then stop
    if Cjk_Title("", "中文") <> "Untitled" then stop
    if Cjk_Title("Original", "Alternative") <> "Original" then stop
    print "ALL PASSED"
end sub
