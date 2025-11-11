$file1 = Join-Path $PSScriptRoot 'contracts\susceptibility-map.clar'
$content1 = [IO.File]::ReadAllText($file1) -replace 'stacks-stacks-block-height', 'stacks-block-height'
[IO.File]::WriteAllText($file1, $content1)

$file2 = Join-Path $PSScriptRoot 'contracts\trigger-payouts.clar'
$content2 = [IO.File]::ReadAllText($file2) -replace 'stacks-stacks-block-height', 'stacks-block-height'
[IO.File]::WriteAllText($file2, $content2)
