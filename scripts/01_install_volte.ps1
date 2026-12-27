param(
    [string]$Drive = "F:"
)
$ErrorActionPreference = "Stop"

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { throw "Please run PowerShell as Administrator (required for offline reg load/unload)." }

$Drive   = $Drive.TrimEnd('\')
$kitRoot = Split-Path -Parent $PSScriptRoot
$sys32Dst = "$Drive\Windows\System32"
$catDst   = "$Drive\Windows\System32\CatRoot\{F750E6C3-38EE-11D1-85E5-00C04FC295EE}"
$cfgDst   = "$Drive\Windows\System32\Config"
$adcDst   = "$Drive\PROGRAMS\CommonFiles\ADC\Microsoft"
$mvRoot   = "$Drive\PROGRAMS\CommonFiles\OEM\Public\Nokia\MultiVariant"
$mvDef    = "$mvRoot\default\NVI"

if (-not (Test-Path $mvRoot)) {
    throw "Mass Storage path not found: $mvRoot`nMake sure Lumia 1520 is in Mass Storage mode (pass -Drive X: if not F:)."
}
$mvNums = @(Get-ChildItem $mvRoot -Directory | Where-Object { $_.Name -match '^\d+$' })
if ($mvNums.Count -eq 0) {
    throw "No numeric variant directory found under $mvRoot (expected e.g. 10952 for 000-GB or 10951 for 000-HK)."
}
$mvVarDir = $mvNums[0].Name
$mvVarNvi = "$mvRoot\$mvVarDir\NVI"
Write-Host "Detected MultiVariant folder: $mvVarDir (plus default)" -ForegroundColor Cyan

foreach ($p in @($sys32Dst, $catDst, $cfgDst, $adcDst, $mvVarNvi, $mvDef)) {
    if (-not (Test-Path $p)) {
        throw "Mass Storage path not found: $p`nMake sure Lumia 1520 is in Mass Storage mode (pass -Drive X: if not F:)."
    }
}

# 1. Automatic full backup of user's phone files
$ts = Get-Date -Format "yyyyMMdd_HHmmss"
$bkDir = Join-Path $kitRoot "my_phone_backup_$ts"
New-Item -ItemType Directory -Force -Path "$bkDir\Config", "$bkDir\ADC_Microsoft", "$bkDir\NVI_$mvVarDir", "$bkDir\NVI_default" | Out-Null

Write-Host "=== [1/6] Backing up your phone's original files to $bkDir ==="
Copy-Item "$cfgDst\SYSTEM"   "$bkDir\Config\SYSTEM"   -Force
Copy-Item "$cfgDst\SOFTWARE" "$bkDir\Config\SOFTWARE" -Force
Copy-Item "$adcDst\ProvisionDataCriticalSettings.cab" "$bkDir\ADC_Microsoft\ProvisionDataCriticalSettings.cab" -Force
Copy-Item "$adcDst\Uicc_Connectivity.xml"             "$bkDir\ADC_Microsoft\Uicc_Connectivity.xml"             -Force
Copy-Item "$mvVarNvi\*.nvi" "$bkDir\NVI_$mvVarDir\" -Force -ErrorAction SilentlyContinue
Copy-Item "$mvDef\*.nvi"    "$bkDir\NVI_default\"   -Force -ErrorAction SilentlyContinue
Write-Host "  Backup complete! Keep this folder safe for 99_rollback.ps1."

# 2. Copy 3 Mi 4 core voice DLLs + 3 Microsoft-signed .cat files
Write-Host "=== [2/6] Copying 3 core voice DLLs and 3 Microsoft-signed .cat files ==="
foreach ($f in @("qcImsDataDaemon8974.dll", "qcImsQMIDaemon8974.dll", "qcimsRTPSvc8974.dll")) {
    Copy-Item (Join-Path "$kitRoot\System32" $f) (Join-Path $sys32Dst $f) -Force
    Write-Host "  DLL OK: $f"
}
foreach ($c in @(
    "Qualcomm.QC8974.WMIms~628844477771337a~arm~~3063.0.0.0.cat",
    "Qualcomm.QC8974.DataDaemon~628844477771337a~arm~~3063.0.0.0.cat",
    "Qualcomm.QC8974.QmiDaemon~628844477771337a~arm~~3063.0.0.0.cat"
)) {
    Copy-Item (Join-Path "$kitRoot\CatRoot" $c) (Join-Path $catDst $c) -Force
    Write-Host "  CAT OK: $c"
}

# 3. Register 3 services in offline SYSTEM hive
Write-Host "=== [3/6] Registering IMSDATAsvc, IMSQMIsvc, RTPSvc in SYSTEM ==="
reg load HKLM\WP1520_SYS "$cfgDst\SYSTEM" | Out-Null
try {
    $svcs = @(
        @{ Name="IMSDATAsvc"; Desc="QC Data Daemon Service"; Disp="IMSDATAsvc"; Dll="%SystemRoot%\System32\qcImsDataDaemon8974.dll"; Start=2; Dep=@() },
        @{ Name="IMSQMIsvc";  Desc="QC QMI Daemon Service";  Disp="IMSQMIsvc";  Dll="%SystemRoot%\System32\qcImsQMIDaemon8974.dll";  Start=2; Dep=@() },
        @{ Name="RTPSvc";     Desc="RTP Service";            Disp="RTPSvc";     Dll="%SystemRoot%\System32\qcimsRTPSvc8974.dll";     Start=2; Dep=@("IMSDATAsvc") }
    )
    $priv = "SeChangeNotifyPrivilege\0SeIncreaseWorkingSetPrivilege\0SeCreateGlobalPrivilege"
    foreach ($s in $svcs) {
        $k = "HKLM\WP1520_SYS\ControlSet001\Services\$($s.Name)"
        reg add $k /v Description        /t REG_SZ        /d $s.Desc /f | Out-Null
        reg add $k /v DisplayName        /t REG_SZ        /d $s.Disp /f | Out-Null
        reg add $k /v ErrorControl       /t REG_DWORD     /d 0 /f | Out-Null
        reg add $k /v ImagePath          /t REG_EXPAND_SZ /d "%SystemRoot%\System32\svchost.exe -k IhvSvcGrp" /f | Out-Null
        reg add $k /v ObjectName         /t REG_SZ        /d "LocalSystem" /f | Out-Null
        reg add $k /v PreshutdownTimeout /t REG_DWORD     /d 20000 /f | Out-Null
        reg add $k /v RequiredPrivileges /t REG_MULTI_SZ  /d $priv /f | Out-Null
        reg add $k /v ServiceSidType     /t REG_DWORD     /d 1 /f | Out-Null
        reg add $k /v Start              /t REG_DWORD     /d $s.Start /f | Out-Null
        reg add $k /v Type               /t REG_DWORD     /d 32 /f | Out-Null
        if ($s.Dep.Count -gt 0) {
            reg add $k /v DependOnService /t REG_MULTI_SZ /d ($s.Dep -join "\0") /f | Out-Null
        }
        $pk = "$k\Parameters"
        reg add $pk /v ServiceDll             /t REG_EXPAND_SZ /d $s.Dll /f | Out-Null
        reg add $pk /v ServiceDllUnloadOnStop /t REG_DWORD     /d 1 /f | Out-Null
        reg add $pk /v ServiceMain            /t REG_SZ        /d "ServiceMain" /f | Out-Null
    }
    Write-Host "  Services registered."
} finally {
    [GC]::Collect(); Start-Sleep -Seconds 1
    reg unload HKLM\WP1520_SYS | Out-Null
}

# 4. Update offline SOFTWARE hive (IhvSvcGrp + CellUX VoLTE switches)
Write-Host "=== [4/6] Updating SOFTWARE hive (IhvSvcGrp + CellUX switches) ==="
reg load HKLM\WP1520_SW "$cfgDst\SOFTWARE" | Out-Null
try {
    $svchPath = "Registry::HKEY_LOCAL_MACHINE\WP1520_SW\Microsoft\Windows NT\CurrentVersion\Svchost"
    $cur = @()
    try { $cur = (Get-ItemProperty -Path $svchPath -Name IhvSvcGrp -ErrorAction Stop).IhvSvcGrp } catch {}
    $merged = [System.Collections.Generic.List[string]]::new()
    foreach ($x in $cur) { if (-not $merged.Contains($x)) { $merged.Add($x) } }
    foreach ($x in @("IMSDATAsvc", "IMSQMIsvc", "RTPSvc")) { if (-not $merged.Contains($x)) { $merged.Add($x) } }
    Set-ItemProperty -Path $svchPath -Name IhvSvcGrp -Type MultiString -Value $merged.ToArray()

    $cellux = "HKLM\WP1520_SW\Microsoft\Cellular\MVSettings\IMSISpecific\Default\CellUX"
    reg add $cellux /v ShowVoLTEToggle    /t REG_DWORD /d 1 /f | Out-Null
    reg add $cellux /v SwitchIMS          /t REG_DWORD /d 1 /f | Out-Null
    reg add $cellux /v SwitchSMSOverIMS   /t REG_DWORD /d 1 /f | Out-Null
    reg add $cellux /v SwitchVoiceOverIMS /t REG_DWORD /d 1 /f | Out-Null
    Write-Host "  SOFTWARE updated."
} finally {
    [GC]::Collect(); Start-Sleep -Seconds 1
    reg unload HKLM\WP1520_SW | Out-Null
}

# 5. Deploy dual-carrier (CU + CT) CAB v3 & XML v4 (10586 + 14393 compatible)
Write-Host "=== [5/6] Deploying dual-carrier (CU + CT) ADC CAB v3 & XML v4 ==="
$srcCab = "$kitRoot\ADC_Microsoft\ProvisionDataCriticalSettings_v3_CU_CT.cab"
$srcXml = "$kitRoot\ADC_Microsoft\Uicc_Connectivity_v4_CU_CT_10586_14393.xml"
Copy-Item $srcCab "$adcDst\ProvisionDataCriticalSettings.cab" -Force
Copy-Item $srcXml "$adcDst\Uicc_Connectivity.xml"             -Force
if ((Get-FileHash $srcCab -Algorithm SHA256).Hash -ne (Get-FileHash "$adcDst\ProvisionDataCriticalSettings.cab" -Algorithm SHA256).Hash) { throw "CAB SHA256 mismatch!" }
if ((Get-FileHash $srcXml -Algorithm SHA256).Hash -ne (Get-FileHash "$adcDst\Uicc_Connectivity.xml" -Algorithm SHA256).Hash) { throw "XML SHA256 mismatch!" }
Write-Host "  ADC v3/v4 verified OK."

# 6. Deploy combined NVI_121 (all 34 IMS/domain switches + profile2=ims in one shot!)
Write-Host "=== [6/6] Deploying NVI_121_COMBINED (369 items: 34 IMS switches + profile2=ims) to $mvVarDir + default ==="
$srcVar = "$kitRoot\NVI_121_COMBINED\var\NVI"
$srcDef = "$kitRoot\NVI_121_COMBINED\default\NVI"
Copy-Item "$srcVar\*.nvi" "$mvVarNvi\" -Force
Copy-Item "$srcDef\*.nvi" "$mvDef\"    -Force
$hExp = (Get-FileHash "$srcVar\modem_configuration_update.nvi" -Algorithm SHA256).Hash
foreach ($chk in @(
    "$mvVarNvi\modem_configuration_update.nvi",
    "$mvVarNvi\modem_configuration_full.nvi",
    "$mvDef\modem_configuration_update_0.nvi",
    "$mvDef\modem_configuration_full_0.nvi"
)) {
    if ((Get-FileHash $chk -Algorithm SHA256).Hash -ne $hExp) { throw "NVI SHA256 mismatch on $chk!" }
}
Write-Host "  NVI_121_COMBINED verified OK (SHA256: $hExp)."

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Yellow
Write-Host "  INSTALL COMPLETE! (v1.3 Single-Step — 10586 & 14393 Ready)"      -ForegroundColor Yellow
Write-Host "  Next steps:"                                                      -ForegroundColor Yellow
Write-Host "  1. Safely eject $Drive in Windows tray, then unplug & boot."      -ForegroundColor Yellow
Write-Host "  2. Wait 30s after first boot (modem applies NVI_121)."            -ForegroundColor Yellow
Write-Host "  3. REBOOT ONCE MORE (required for IMS + RTPSvc clean handshake)." -ForegroundColor Yellow
Write-Host "  4. On 14393: in SIM Settings, switch profile once to"             -ForegroundColor Yellow
Write-Host "     'China Unicom NET' or 'China Telecom Internet' if needed,"      -ForegroundColor Yellow
Write-Host "     then reboot once -> IMS Registered + 4G VoLTE!"                 -ForegroundColor Yellow
Write-Host "=================================================================" -ForegroundColor Yellow
