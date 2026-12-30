# vi:se bomb:
if (-not (Test-Executable 'wezterm')) {
    return
}

# onepassword.ps1 と同じく、補完スクリプトは起動時ではなく最初の Tab で生成する。
# 生成物が自分でこの登録を上書きするので、ここを通るのは 1 回だけ (生成に失敗したら
# 次の Tab でやり直す)。
Register-ArgumentCompleter -Native -CommandName 'wezterm' -ScriptBlock {
    param($WordToComplete, $CommandAst, $CursorPosition)

    $WeztermCompletion = wezterm shell-completion --shell power-shell 2>$null | Out-String
    if (-not $WeztermCompletion.Trim()) {
        return
    }

    # op の生成物と違い、wezterm (clap) のものは補完ブロックを変数に残さず
    # Register-ArgumentCompleter へ直接渡す。登録の上書きが効くのは次の Tab からで、
    # 今回の分は自前で呼ぶ必要があるため、モジュール内だけ同名の関数で包んで
    # ブロックを控える。Export-ModuleMember はこの関数を外へ漏らさないためのもの。
    $WeztermModule = New-Module -Name WeztermCompletion -ArgumentList $WeztermCompletion -ScriptBlock {
        param($Source)
        function Register-ArgumentCompleter([switch] $Native, [string[]] $CommandName, [scriptblock] $ScriptBlock) {
            $script:Completer = $ScriptBlock
            Microsoft.PowerShell.Core\Register-ArgumentCompleter @PSBoundParameters
        }
        Invoke-Expression $Source
        Export-ModuleMember
    }

    & $WeztermModule { if ($Completer) { & $Completer @args } } $WordToComplete $CommandAst $CursorPosition
}
