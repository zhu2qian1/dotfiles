# builtin exe aliases
Set-Alias el explorer.exe

# my functions
function Add-TodayPrefix ($Str, [switch] $NoSep) {
    if ($NoSep) { return "$(Get-Date -Format 'yyyyMMdd')$Str" }
    else { return "$(Get-Date -Format 'yyyyMMdd')-$Str" }
}

function Add-TodayPostfix($Str, [switch] $NoSep) {
    if ($NoSep) { return "$Str$(Get-Date -Format 'yyyyMMdd')" }
    else { return "$Str-$(Get-Date -Format 'yyyyMMdd')" }
}

function Add-DateAffix($Str, [switch] $Prefix, [switch] $NoSep) {
    if (-not $Prefix) { return "$Str$(('-', '')[$NoSep -eq $True])$(Get-Date -Format 'yyyyMMdd')" }
    return "$(Get-Date -Format 'yyyyMMdd')$(('-', '')[$NoSep -eq $True])$Str"
}
Set-Alias adax Add-DateAffix

function Add-DateTimeAffix($Str, [switch] $Prefix, [switch] $NoSep) {
    $DatetimeFormat = 'yyyyMMdd.hhmmss'
    if (-not $Prefix) { return "$Str$(('.', '')[$NoSep -eq $True])$(Get-Date -Format $DatetimeFormat)" }
    return "$(Get-Date -Format $DatetimeFormat)$(('.', '')[$NoSep -eq $True])$Str"
}
Set-Alias adtax Add-DateTimeAffix

function Add-Extension([Parameter(Mandatory)] $Path, [Parameter(Mandatory)]$Ext) {
    return "$Path.$Ext"
}
Set-Alias aext Add-Extension

function Copy-TimestampedBackup($Path) {
    if (-not (Test-Path $Path)) {
        throw [System.IO.FileNotFoundException]::new("missing: $Path")
    }
    Copy-Item $Path ( Add-Extension ( Add-DateTimeAffix "$Path" ) "bk" )
}
Set-Alias ctsb Copy-TimestampedBackup

function Edit-SshConfig () {
    if (Test-Path "$HOME\.ssh\config" -Type Leaf) {
        & $Env:editor "$HOME\.ssh\config"
    }
}
Set-Alias edssh Edit-SshConfig

# env
function Get-EnvironmentVariable {
    param(
        [Parameter(Mandatory=$true)]
        [string] $Name,
        [string] $Scope
    )
    if ($Scope) {
        return [System.Environment]::GetEnvironmentVariable($Name, $Scope)
    } else {
        return [System.Environment]::GetEnvironmentVariable($Name)
    }
}

function Set-EnvironmentVariable {
    param(
        [Parameter(Mandatory=$true)]
        [string] $Name,
        [string] $Value,
        [string] $Scope
    )
    # validation
    if (($Scope) -and (-not ($Scope -imatch '(process|user|machine)'))) {
        throw "value 'scope' should be one of process, user, or machine."
    }
    if ($Scope) {
        [System.Environment]::SetEnvironmentVariable($Name, $Value, $Scope)
    } else {
        [System.Environment]::SetEnvironmentVariable($Name, $Value) # process
    }
}

# zoxide
# if (-not (Get-Module ZLocation)) { Install-Module -Name PSFzf -Scope CurrentUser }

# eza
if (Get-Command "eza" -ErrorAction SilentlyContinue) {
    function ll   { eza --long       --icons=auto --header --classify=auto --time-style relative              $Args }
    function lli  { eza --long       --icons=auto --header --classify=auto --time-style relative --git-ignore $Args }
    function lla  { eza --long --all --icons=auto --header --classify=auto --time-style relative              $Args }
    function llai { eza --long --all --icons=auto --header --classify=auto --time-style relative --git-ignore $Args }
}

# git
if (Get-Command "git" -ErrorAction SilentlyContinue) {
    Set-Alias g git

    # clone 時はまだリポジトリが無く ~/.gitconfig の includeIf が効かないため、
    # 鍵だけ明示的に指定する。clone 後の設定は includeIf が引き継ぐ。
    function Invoke-GitCloneWork {
        git -c core.sshCommand="ssh -i ~/.ssh/tkmrkmk-key -o IdentitiesOnly=yes" clone @Args
    }
    Set-Alias wclone Invoke-GitCloneWork

    function Invoke-GitClonePrivate {
        git -c core.sshCommand="ssh -i ~/.ssh/github_key_zhu2qian1 -o IdentitiesOnly=yes" clone @Args
    }
    Set-Alias pclone Invoke-GitClonePrivate

    # Pick a worktree with fzf and cd into it (shows branch name + path).
    # Bash/zsh 版 `igwt` (.config/shell/20-aliases.sh) と挙動を揃えてある。
    function Set-GitWorktreeLocation {
        [CmdletBinding()]
        param ()

        if (-not (Get-Command 'fzf' -ErrorAction SilentlyContinue)) {
            Write-Error 'command "fzf" is not found. Aborting.'
            return
        }

        # リポジトリ外では空の fzf を開かず、git 自身のエラーだけを見せて終わる
        git rev-parse --git-dir | Out-Null
        if ($LASTEXITCODE -ne 0) {
            return
        }

        # Windows PowerShell 5.1 は既定の us-ascii でパイプするため、日本語の
        # ブランチ名やパスが `?` に化ける。関数ローカルの代入なので外には
        # 残らない (詳しくは psmux.ps1)。
        $OutputEncoding = [System.Text.UTF8Encoding]::new($false)

        # --porcelain は 1 worktree 1 ブロックで、必ず worktree 行から始まる
        $Worktrees = @()
        foreach ($Line in @(git worktree list --porcelain)) {
            if ($Line -cmatch '^worktree (.+)$') {
                $Worktrees += [pscustomobject]@{ Path = $Matches[1]; Branch = '' }
            } elseif ($Line -cmatch '^branch (?:refs/heads/)?(.+)$') {
                $Worktrees[-1].Branch = $Matches[1]
            } elseif ($Line -ceq 'detached') {
                $Worktrees[-1].Branch = '(detached)'
            }
        }

        $Selected = $Worktrees |
            ForEach-Object { "{0,-24}`t{1}" -f $_.Branch, $_.Path } |
            fzf --prompt='worktree> ' --height=40% --reverse --delimiter='\t' --nth=1
        if (-not $Selected) {
            Write-Verbose 'No worktree selected (escaped or none matched?). Aborting.'
            return
        }

        # ブランチ名にタブは使えないので、最初のタブより後ろが丸ごとパスになる
        Set-Location -LiteralPath ($Selected -split "`t", 2)[1]
    }
    Set-Alias igwt Set-GitWorktreeLocation
}

# lazygit
if (Get-Command "lazygit" -ErrorAction SilentlyContinue) {
    Set-Alias lg lazygit
}

