# move-pane-to-tab.sh の PowerShell 版 (Windows の herdr から呼ぶ)。
# Windows の herdr は [[keys.command]] を cmd.exe /d /c で走らせるので bash
# スクリプトは使えない。jq の代わりに ConvertFrom-Json を使い、fzf だけに頼る。
# 呼び出し元: .config/herdr/config.windows.toml の prefix+shift+g
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$PaneId     = $Env:HERDR_ACTIVE_PANE_ID
$CurrentTab = $Env:HERDR_ACTIVE_TAB_ID
$CurrentWs  = $Env:HERDR_ACTIVE_WORKSPACE_ID

# herdr は失敗時も JSON を出して非 0 で終わる。.sh 版と同じく、取れなければ
# 「移動先なし」として扱う。Out-String を挟むと $? がそちらの結果になるので、
# 成否は herdr の直後に取る。
$json = herdr tab list 2>$null
$ok = $?
$json = $json | Out-String
$tabs = @()
if ($ok -and $json.Trim()) {
    $tabs = @(
        (ConvertFrom-Json $json).result.tabs |
            Where-Object { $_.tab_id -ne $CurrentTab -and $_.workspace_id -eq $CurrentWs } |
            ForEach-Object {
                # .sh 版の `.label // (.number | tostring)` に相当。
                $label = if ($_.PSObject.Properties['label'] -and $_.label) { $_.label } else { "$($_.number)" }
                "$($_.tab_id)`t$label"
            }
    )
}

if ($tabs.Count -eq 0) {
    Write-Host '移動先のタブがありません'
    Start-Sleep -Seconds 1
    exit 0
}

# fzf とのパイプは $OutputEncoding で符号化される。Windows PowerShell 5.1 の
# 既定は us-ascii なので、日本語のタブ名が ? に化けないよう UTF-8 に揃える
# (pwsh 7 は既定で UTF-8 だが、どちらで呼ばれても同じ結果になるように)。
$OutputEncoding = [Console]::InputEncoding = [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$selected = $tabs | fzf --prompt='Move to tab> ' --with-nth=2 --delimiter="`t"
if (-not $selected) { exit 0 }
$target = ($selected -split "`t", 2)[0]

herdr pane move $PaneId --tab $target --split right --focus
