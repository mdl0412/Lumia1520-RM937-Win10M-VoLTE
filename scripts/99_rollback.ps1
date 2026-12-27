param(
    [string]$Drive = "F:",
    [string]$BackupDir = ""
)
$ErrorActionPreference = "Stop"

$Drive    = $Drive.TrimEnd('\')
$kitRoot  = Split-Path -Parent $PSScriptRoot
$sys32Dst = "$Drive\Windows\System32"
$catDst   = "$Drive\Windows\System32\CatRoot\{F750E6C3-38EE-11D1-85E5-00C04FC295EE}"
$cfgDst   = "$Drive\Windows\System32\Config"
$adcDst   = "$Drive\PROGRAMS\CommonFiles\ADC\Microsoft"

foreach ($p in @($sys32Dst, $catDst, $cfgDst, $adcDst)) {
    if (-not (Test-Path $p)) { throw "Mass Storage path not found: $p" }
}

if (-not $BackupDir) {
    $latest = Get-ChildItem $kitRoot -Directory -Filter "my_phone_backup_*" | Sort-Object Name -Descending | Select-Object -First 1
    if (-not $latest) { throw "No my_phone_backup_* folder found in $kitRoot. Specify -BackupDir explicitly." }
    $BackupDir = $latest.FullName
}
Write-Host "=== Rolling back OS files using backup: $BackupDir ===" -ForegroundColor Cyan

foreach ($f in @("qcImsDataDaemon8974.dll", "qcImsQMIDaemon8974.dll", "qcimsRTPSvc8974.dll")) {
    $p = Join-Path $sys32Dst $f
    if (Test-Path $p) { Remove-Item $p -Force; Write-Host "  Removed DLL: $f" }
}
foreach ($c in @(
    "Qualcomm.QC8974.WMIms~628844477771337a~arm~~3063.0.0.0.cat",
    "Qualcomm.QC8974.DataDaemon~628844477771337a~arm~~3063.0.0.0.cat",
    "Qualcomm.QC8974.QmiDaemon~628844477771337a~arm~~3063.0.0.0.cat"
)) {
    $p = Join-Path $catDst $c
    if (Test-Path $p) { Remove-Item $p -Force; Write-Host "  Removed CAT: $c" }
}

Copy-Item "$BackupDir\Config\SYSTEM"   "$cfgDst\SYSTEM"   -Force
Copy-Item "$BackupDir\Config\SOFTWARE" "$cfgDst\SOFTWARE" -Force
Copy-Item "$BackupDir\ADC_Microsoft\ProvisionDataCriticalSettings.cab" "$adcDst\ProvisionDataCriticalSettings.cab" -Force
Copy-Item "$BackupDir\ADC_Microsoft\Uicc_Connectivity.xml"             "$adcDst\Uicc_Connectivity.xml"             -Force

Write-Host ""
Write-Host "=== OS ROLLBACK COMPLETE! Safely eject $Drive and reboot Lumia 1520 ===" -ForegroundColor Green
Write-Host "(Note: Modem EFS NVI_121 / profile2 are harmless once OS IMS services are removed.)"
