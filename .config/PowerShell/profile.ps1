# vi:se et:

# 起動時のツール有無の判定用。Get-Command は見つからないコマンドに対して
# PATH × PATHEXT を総当たりし、1 回で 50-80ms かかる (未導入のツールがあるほど
# 起動が遅くなる) ので、PATH 上の .exe / .cmd だけを直接確かめる。
# 名前は拡張子なしで渡す。エイリアスや関数、.ps1 は見つけない。
# 専用ファイルに分けないのは、dot-source 1 回ごとに数 ms かかるため。
function Test-Executable([string] $Name) {
    foreach ($Dir in $env:PATH.Split(';')) {
        if (-not $Dir) { continue }
        foreach ($Ext in '.exe', '.cmd') {
            if ([System.IO.File]::Exists("$Dir\$Name$Ext")) { return $true }
        }
    }
    return $false
}

. "$HOME\.config\PowerShell\encoding.ps1"
. "$HOME\.config\PowerShell\prompt.ps1"
. "$HOME\.config\PowerShell\aliases.ps1"

. "$HOME\.config\PowerShell\fzf.ps1"
. "$HOME\.config\PowerShell\nvim.ps1"
. "$HOME\.config\PowerShell\yazi.ps1"
. "$HOME\.config\PowerShell\ripgrep.ps1"
. "$HOME\.config\PowerShell\ssh.ps1"
. "$HOME\.config\PowerShell\onepassword.ps1"
. "$HOME\.config\PowerShell\psmux.ps1"
. "$HOME\.config\PowerShell\komorebi.ps1"
. "$HOME\.config\PowerShell\wezterm.ps1"
