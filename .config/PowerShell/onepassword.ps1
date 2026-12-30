# 1Password CLI (op)
if (-not (Test-Executable 'op')) {
    return
}

# `op completion powershell` は 200ms ほどかかるので、起動時ではなく最初の Tab で
# 生成する。生成物は自分で Register-ArgumentCompleter を呼んでこの登録を上書きする
# ため、ここを通るのは 1 回だけ (生成に失敗したら次の Tab でやり直す)。
Register-ArgumentCompleter -CommandName 'op' -ScriptBlock {
    param($WordToComplete, $CommandAst, $CursorPosition)

    $OpCompletion = op completion powershell 2>$null | Out-String
    if (-not $OpCompletion.Trim()) {
        return
    }

    # 生成される補完スクリプトは `op __completeNoDesc` の stderr (cobra のデバッグ出力
    # "Completion ended with directive: ...") を外側の `2>&1 | Out-Null` で捨てるつもり
    # だが、Invoke-Expression 経由で起動したネイティブコマンドの stderr はそこで捕まらず、
    # Tab を押すたびにコンソールへ漏れる (pwsh 7 / Windows PowerShell 5.1 とも)。
    # リダイレクトを Invoke-Expression に渡す文字列の内側へ移して捨てる。op の更新で
    # 生成物が変わって置換が当たらなくなっても、漏れる状態に戻るだけで補完は壊れない。
    $OpCompletion = $OpCompletion.Replace(
        'Invoke-Expression -OutVariable out "$RequestComp" 2>&1 | Out-Null',
        'Invoke-Expression -OutVariable out "$RequestComp 2>`$null" | Out-Null')

    # 生成物は補助関数 (__op_debug など) も定義する。ここで直接 Invoke-Expression すると
    # この補完ブロックのローカルになって 2 回目の Tab から見えなくなるため、動的
    # モジュールの中で評価して補完ブロックと一緒に残す。
    $OpModule = New-Module -Name OpCompletion -ArgumentList $OpCompletion -ScriptBlock {
        param($Source)
        Invoke-Expression $Source
    }

    # 登録の上書きが効くのは次の Tab からなので、今回の分は直接呼んで返す
    & $OpModule { & ${__opCompleterBlock} @args } $WordToComplete $CommandAst $CursorPosition
}
