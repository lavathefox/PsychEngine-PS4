param(
    [string]$Native = "S:\KSOFCC\FridayNative"
)

$ErrorActionPreference = "Stop"

$Source = Join-Path $PSScriptRoot "patches\ps4gl.cpp"
if (-not (Test-Path -LiteralPath $Source)) { throw "Missing $Source" }

$Targets = @(
    "$Native\overlay\third_party\graphics\PS4GL_GNM\src\ps4gl.cpp",
    "$Native\third_party\graphics\PS4GL_GNM\src\ps4gl.cpp"
)

foreach ($target in $Targets) {
    $dir = Split-Path -Parent $target
    if (-not (Test-Path -LiteralPath $dir)) { Write-Host "skipped (folder not found): $target" -ForegroundColor Yellow; continue }
    Copy-Item -LiteralPath $Source -Destination $target -Force
    Write-Host "updated: $target" -ForegroundColor Green
}

Write-Host ""
Write-Host "Next: run $Native\scripts\build_lime_native.ps1 -Gnm, then ps4\build_psych.ps1 -Release" -ForegroundColor Cyan
