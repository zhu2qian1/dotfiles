# fzf
if (-not(Test-Executable "fzf")) {
    return;
}
function Invoke-MyFzf { fzf -e $args }
Set-Alias f  Invoke-MyFzf
Set-Alias ff fzf
