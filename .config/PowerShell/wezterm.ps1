# vi:se bomb:
if (-not (Test-Executable 'wezterm')) {
    return
}

wezterm.exe shell-completion --shell power-shell | Out-String | Invoke-Expression
