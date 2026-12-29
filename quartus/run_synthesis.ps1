param(
    [string]$QuartusBin = ""
)

$ErrorActionPreference = "Stop"
$workspace = Split-Path -Parent $PSScriptRoot
Set-Location $workspace

if ([string]::IsNullOrWhiteSpace($QuartusBin)) {
    $quartusShCommand = Get-Command quartus_sh -ErrorAction SilentlyContinue
    $quartusMapCommand = Get-Command quartus_map -ErrorAction SilentlyContinue
    $quartusFitCommand = Get-Command quartus_fit -ErrorAction SilentlyContinue
    $quartusStaCommand = Get-Command quartus_sta -ErrorAction SilentlyContinue
    $quartusSh = if ($quartusShCommand) { $quartusShCommand.Source } else { $null }
    $quartusMap = if ($quartusMapCommand) { $quartusMapCommand.Source } else { $null }
    $quartusFit = if ($quartusFitCommand) { $quartusFitCommand.Source } else { $null }
    $quartusSta = if ($quartusStaCommand) { $quartusStaCommand.Source } else { $null }
} else {
    $quartusSh = (Get-Item (Join-Path $QuartusBin "quartus_sh.exe")).FullName
    $quartusMap = (Get-Item (Join-Path $QuartusBin "quartus_map.exe")).FullName
    $quartusFit = (Get-Item (Join-Path $QuartusBin "quartus_fit.exe")).FullName
    $quartusSta = (Get-Item (Join-Path $QuartusBin "quartus_sta.exe")).FullName
}

if (-not $quartusSh) {
    throw "Quartus tidak ditemukan. Instal Intel Quartus Prime, atau berikan -QuartusBin 'C:\\...\\quartus\\bin64'."
}

Set-Location (Join-Path $workspace "quartus")
New-Item -ItemType Directory -Force -Path "output" | Out-Null

& $quartusSh "-t" "build.tcl"
if ($LASTEXITCODE -ne 0) { throw "Gagal membuat project Quartus." }

& $quartusMap "MonopolyLite"
if ($LASTEXITCODE -ne 0) { throw "Quartus Map gagal." }

& $quartusFit "MonopolyLite"
if ($LASTEXITCODE -ne 0) { throw "Quartus Fitter gagal." }

& $quartusSta "MonopolyLite"
if ($LASTEXITCODE -ne 0) { throw "Quartus Timing Analysis gagal." }

Write-Host "Synthesis selesai. Periksa output/report dan output/*.fit.rpt."
