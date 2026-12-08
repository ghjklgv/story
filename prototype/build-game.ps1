$ErrorActionPreference = 'Stop'
$runtimePath = Join-Path $env:LOCALAPPDATA 'story-godot\Godot_v4.7.2-stable_win64.exe'
if ($env:GODOT_BIN) { $runtimePath = $env:GODOT_BIN }
$runtimePath = (Resolve-Path -LiteralPath $runtimePath).Path
if ($runtimePath -match '_console\.exe$') {
    $runtimePath = $runtimePath -replace '_console\.exe$', '.exe'
    if (-not (Test-Path -LiteralPath $runtimePath)) { throw 'Godot runtime executable is missing.' }
}
$consolePath = Join-Path (Split-Path -Parent $runtimePath) (([IO.Path]::GetFileNameWithoutExtension($runtimePath)) + '_console.exe')
if (-not (Test-Path -LiteralPath $consolePath)) { $consolePath = $runtimePath }
$outputDirectory = Join-Path $PSScriptRoot 'build\HuaiLi'
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
$packPath = Join-Path $outputDirectory 'HuaiLi.pck'
$arguments = @('--headless', '--path', ('"' + $PSScriptRoot + '"'), '--export-pack', '"Windows Desktop"', ('"' + $packPath + '"'))
$process = Start-Process -FilePath $consolePath -ArgumentList $arguments -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput (Join-Path $outputDirectory 'export.log') -RedirectStandardError (Join-Path $outputDirectory 'export-errors.log')
if ($process.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $packPath)) {
    Get-Content -LiteralPath (Join-Path $outputDirectory 'export-errors.log')
    throw 'Game resource export failed.'
}
Copy-Item -LiteralPath $runtimePath -Destination (Join-Path $outputDirectory 'HuaiLi.exe') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'PLAY.md') -Destination (Join-Path $outputDirectory 'PLAY.md') -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'RUNTIME-LICENSE.txt') -Destination (Join-Path $outputDirectory 'RUNTIME-LICENSE.txt') -Force
Write-Output ('Ready: ' + (Join-Path $outputDirectory 'HuaiLi.exe'))
