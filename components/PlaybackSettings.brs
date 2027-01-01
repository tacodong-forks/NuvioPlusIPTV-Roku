sub Set_SaveCaptionStyle(key as string, value as dynamic)
    if key <> "subBg"
        St_SetPref(key, value)
        return
    end if
    p = St_Prefs()
    p.subBg = value
    p.subBgOpacity = -1
    St_Touch(key)
    St_Touch("subBgOpacity")
    St_SavePrefs(p)
end sub

sub Set_ResetCaptionStyle()
    p = St_Prefs()
    defaults = Opt_StyleDefaults()
    for each k in defaults
        p[k] = defaults[k]
        St_Touch(k)
    end for
    St_SavePrefs(p)
end sub

sub Set_PlaybackExtraRows(playback as object, prefs as object)
    style = Opt_StyleLocal(prefs)
    playback.rows.Push(Set_Row("subTextOpacity", L("Opacidad del texto"), "", Opt_Opacity(style.textOpacity, 100).ToStr() + "%"))
    playback.rows.Push(Set_Row("subBgOpacity", L("Opacidad del fondo"), "", Opt_BackOpacity(style).ToStr() + "%"))
    playback.rows.Push(Set_Row("subStyleReset", L("Restablecer"), L("Restablecer el estilo de subtítulos"), ""))
end sub
