$files = @('contracts\rainfall-id-oracle.clar', 'contracts\susceptibility-map.clar', 'contracts\trigger-payouts.clar')
foreach ($file in $files) {
    $content = [IO.File]::ReadAllText($file) -replace "`r`n", "`n"
    [IO.File]::WriteAllText($file, $content)
}
