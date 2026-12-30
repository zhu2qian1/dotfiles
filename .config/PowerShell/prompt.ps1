if (-not (Get-Command starship -ErrorAction SilentlyContinue)) {
    function Prompt() {
        Write-Host ""
        Write-Host -NoNewLine -ForegroundColor Blue "$env:username@$env:computername"
        Write-Host " $(Convert-Path $PWD)"
        return "PS> "
    }
    return;
}
# `starship init powershell` が返すのは、もう一度 starship を --print-full-init 付きで
# 起動するだけの 1 行なので、直接呼んでプロセス起動を 1 回減らす。
starship init powershell --print-full-init | Out-String | Invoke-Expression
