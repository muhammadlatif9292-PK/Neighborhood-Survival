<#
.SYNOPSIS
    Non-destructive morning verification harness for TASK_002A on physical TECNO BG6.
.DESCRIPTION
    Defaults to safe DRY-RUN mode! Pass -Execute explicitly to install APK / capture
    logcat / retrieve user://perf.csv and user://swipe_test.csv from the phone.
    Missing metrics are recorded strictly as NOT_COLLECTED (never PASS).
#>
[CmdletBinding()]
param(
    [switch]$Execute,
    [string]$ApkPath = "",
    [string]$DeviceSerial = "",
    [string]$PackageName = "com.neighborhood.survival.privatedev",
    [string]$AdbExe = "adb",
    [string]$TemplatePath = "E:\NEIGHBORHOOD_SURVIVAL\Studio_Pipeline\04_TESTING\BUILD_REPORT_002A_TEMPLATE.md",
    [string]$OutputRoot = "E:\NEIGHBORHOOD_SURVIVAL\Reports\device_runs"
)

$ErrorActionPreference = "Stop"

function Invoke-Adb {
    param([string[]]$AdbArgs)
    $fullArgs = @()
    if (-not [string]::IsNullOrWhiteSpace($script:SelectedSerial)) {
        $fullArgs += @("-s", $script:SelectedSerial)
    }
    $fullArgs += $AdbArgs
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $out = & $AdbExe @fullArgs 2>&1
    $code = $LASTEXITCODE
    $ErrorActionPreference = $prevEap
    return @{
        ExitCode = $code
        Output   = ($out -join "`n").Trim()
    }
}

$runStamp = (Get-Date).ToUniversalTime().ToString("yyyyMMdd_HHmmssZ")
$modeLabel = if ($Execute) { "EXECUTE_LIVE_DEVICE" } else { "DRY_RUN (pass -Execute to run ADB actions)" }
$rawDir = Join-Path $OutputRoot $runStamp

$gitRev = "NOT_COLLECTED"
try {
    $gitRev = (git -C "E:\NEIGHBORHOOD_SURVIVAL" log -n 1 --oneline --decorate 2>$null | Select-Object -First 1)
    if ([string]::IsNullOrWhiteSpace($gitRev)) { $gitRev = "NOT_COLLECTED" }
} catch {
    $gitRev = "NOT_COLLECTED"
}

Write-Host "=== TASK_002A Morning Device Verification Harness ==="
Write-Host "Mode:      $modeLabel"
Write-Host "Package:   $PackageName"
Write-Host "Git Ref:   $gitRev"

$adbCmd = Get-Command $AdbExe -ErrorAction SilentlyContinue
if (-not $adbCmd) {
    $fallbackAdb = "E:\REVERSE ENGINEERING\platform-tools\adb.exe"
    if (Test-Path $fallbackAdb) {
        $AdbExe = $fallbackAdb
        $adbCmd = Get-Command $AdbExe -ErrorAction SilentlyContinue
    }
}

$script:SelectedSerial = $DeviceSerial
$deviceStatus = "NOT_COLLECTED"
$deviceModel = "NOT_COLLECTED"
$androidVer = "NOT_COLLECTED"
$displayInfo = "NOT_COLLECTED"
$installedVer = "NOT_COLLECTED"
$apkInfo = "NOT_COLLECTED"
$perfCsvStatus = "NOT_COLLECTED"
$perfSummaryText = "NOT_COLLECTED"
$perfTimings = "NOT_COLLECTED"
$memStats = "NOT_COLLECTED"
$swipeCsvStatus = "NOT_COLLECTED"
$logcatTuning = "NOT_COLLECTED"

if ($ApkPath -and (Test-Path $ApkPath)) {
    $fi = Get-Item $ApkPath
    $hash = (Get-FileHash $ApkPath -Algorithm SHA256).Hash.ToLower()
    $mb = [math]::Round($fi.Length / 1MB, 2)
    $apkInfo = "$($fi.Name) ($mb MB) sha256:$hash"
} elseif ($ApkPath) {
    Write-Warning "Specified ApkPath does not exist: $ApkPath"
}

if (-not $adbCmd) {
    Write-Warning "adb executable not found on PATH. Reporting all device fields as NOT_COLLECTED."
} else {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $devList = & $AdbExe devices 2>&1 | ForEach-Object { "$_" }
    $ErrorActionPreference = $prevEap
    $online = @($devList | Where-Object { $_ -match "^\S+\s+device$" })
    Write-Host "Connected ADB devices ($($online.Count)):"
    $devList | ForEach-Object { Write-Host "  $_" }

    if ($online.Count -gt 0) {
        if ([string]::IsNullOrWhiteSpace($script:SelectedSerial)) {
            $script:SelectedSerial = ($online[0] -split "\s+")[0]
        }
        $deviceStatus = "$($script:SelectedSerial) (authorized)"
        $deviceModel = (Invoke-Adb @("shell", "getprop", "ro.product.model")).Output + " / " + (Invoke-Adb @("shell", "getprop", "ro.product.cpu.abi")).Output
        $androidVer = "Android " + (Invoke-Adb @("shell", "getprop", "ro.build.version.release")).Output + " (low_ram=" + (Invoke-Adb @("shell", "getprop", "ro.config.low_ram")).Output + ")"
        $wmSize = (Invoke-Adb @("shell", "wm", "size")).Output
        $wmDens = (Invoke-Adb @("shell", "wm", "density")).Output
        $displayInfo = "$wmSize | $wmDens"

        $pkgCheck = Invoke-Adb @("shell", "dumpsys", "package", $PackageName)
        if ($pkgCheck.ExitCode -eq 0 -and $pkgCheck.Output -match "versionName=([^\s]+)") {
            $installedVer = "versionName=$($Matches[1])"
        } elseif ($pkgCheck.Output -match "Package \[") {
            $installedVer = "INSTALLED (version unknown)"
        } else {
            $installedVer = "NOT_INSTALLED"
        }
    }
}

if (-not $Execute) {
    Write-Host ""
    Write-Host "[DRY-RUN] Planned actions if run with -Execute:"
    Write-Host "  1. Verify connected device '$($script:SelectedSerial)' and package '$PackageName'"
    if ($ApkPath) { Write-Host "  2. Install APK: `"$AdbExe`" -s $($script:SelectedSerial) install -r `"$ApkPath`"" }
    Write-Host "  3. Save raw logcat to: $rawDir\logcat_raw.txt"
    Write-Host "  4. Check & pull user://perf.csv, user://perf_summary.txt, user://swipe_test.csv via run-as / external app files"
    Write-Host "  5. Render non-mutated report to Reports\BUILD_REPORT_002A_DEVICE.md (never overwrites existing PASS/PENDING blindly without template)"
    Write-Host "DRY-RUN complete. No files were installed or modified on phone."
    exit 0
}

if ($deviceStatus -eq "NOT_COLLECTED") {
    throw "Cannot run -Execute: no authorized ADB device connected."
}

New-Item -ItemType Directory -Force -Path $rawDir | Out-Null

# Optional APK install
if ($ApkPath) {
    if (-not (Test-Path $ApkPath)) { throw "APK file missing: $ApkPath" }
    Write-Host "Installing APK onto $($script:SelectedSerial)..."
    $inst = Invoke-Adb @("install", "-r", $ApkPath)
    if ($inst.ExitCode -ne 0) { throw "adb install failed: $($inst.Output)" }
    $pkgCheck2 = Invoke-Adb @("shell", "dumpsys", "package", $PackageName)
    if ($pkgCheck2.Output -match "versionName=([^\s]+)") {
        $installedVer = "versionName=$($Matches[1])"
    }
}

# Verify package installed before attempting user:// extraction
$pkgVerify = Invoke-Adb @("shell", "pm", "path", $PackageName)
if ($pkgVerify.ExitCode -ne 0 -or [string]::IsNullOrWhiteSpace($pkgVerify.Output)) {
    throw "Package $PackageName is not installed on device $($script:SelectedSerial)."
}

# Capture raw logcat
$logcatOut = Invoke-Adb @("logcat", "-d", "-v", "time", "godot:V", "*:S")
$logFile = Join-Path $rawDir "logcat_raw.txt"
Set-Content -Path $logFile -Value $logcatOut.Output -Encoding UTF8

$tuningLine = ($logcatOut.Output -split "`n" | Where-Object { $_ -match "TUNING_OK|TUNING_INVALID" } | Select-Object -Last 1)
if ($tuningLine) { $logcatTuning = $tuningLine.Trim() }

function Pull-GodotUserFile {
    param([string]$FileName, [string]$DestPath)
    $candidates = @(
        "files/$FileName",
        "files/app_userdata/Neighborhood Survival/$FileName"
    )
    foreach ($rel in $candidates) {
        $check = Invoke-Adb @("shell", "run-as", $PackageName, "ls", $rel)
        if ($check.ExitCode -eq 0) {
            $content = Invoke-Adb @("exec-out", "run-as", $PackageName, "cat", $rel)
            if ($content.ExitCode -eq 0) {
                Set-Content -Path $DestPath -Value $content.Output -Encoding UTF8
                return $true
            }
        }
    }
    return $false
}

$perfCsvLocal = Join-Path $rawDir "perf.csv"
if (Pull-GodotUserFile -FileName "perf.csv" -DestPath $perfCsvLocal) {
    $rows = @(Get-Content $perfCsvLocal | Where-Object { $_.Trim() -ne "" })
    $perfCsvStatus = "COLLECTED ($($rows.Count - 1) samples -> $perfCsvLocal)"
    if ($rows.Count -gt 1) {
        $lastCols = $rows[-1] -split ","
        if ($lastCols.Count -ge 12) {
            $perfTimings = "avg=$($lastCols[3]) ms, p95=$($lastCols[4]) ms, p99=$($lastCols[5]) ms, max=$($lastCols[6]) ms"
            $memStats = "static_mem=$($lastCols[7]) MB, sys_avail=$($lastCols[11]) MB"
        }
    }
}

$perfSumLocal = Join-Path $rawDir "perf_summary.txt"
if (Pull-GodotUserFile -FileName "perf_summary.txt" -DestPath $perfSumLocal) {
    $perfSummaryText = (Get-Content $perfSumLocal -Raw).Trim() -replace "`r?`n", " | "
}

$swipeCsvLocal = Join-Path $rawDir "swipe_test.csv"
if (Pull-GodotUserFile -FileName "swipe_test.csv" -DestPath $swipeCsvLocal) {
    $sRows = @(Get-Content $swipeCsvLocal | Where-Object { $_.Trim() -ne "" })
    $swipeCsvStatus = "COLLECTED ($($sRows.Count - 1) trials -> $swipeCsvLocal)"
}

# Populate report from template cleanly
$tpl = Get-Content $TemplatePath -Raw -Encoding UTF8
$replacements = @{
    "{{RUN_TIMESTAMP_UTC}}"    = $runStamp
    "{{GIT_COMMIT_AND_TAG}}"   = $gitRev
    "{{EXECUTION_MODE}}"       = $modeLabel
    "{{RAW_EVIDENCE_DIR}}"     = $rawDir
    "{{DEVICE_SERIAL}}"        = $deviceStatus
    "{{DEVICE_MODEL}}"         = $deviceModel
    "{{ANDROID_VERSION}}"      = $androidVer
    "{{DISPLAY_INFO}}"         = $displayInfo
    "{{PACKAGE_ID}}"           = $PackageName
    "{{INSTALLED_VERSION}}"    = $installedVer
    "{{APK_INFO}}"             = $apkInfo
    "{{PERF_CSV_STATUS}}"      = $perfCsvStatus
    "{{PERF_SUMMARY_TEXT}}"    = $perfSummaryText
    "{{PERF_TIMINGS}}"         = $perfTimings
    "{{MEM_STATS}}"            = $memStats
    "{{SWIPE_CSV_STATUS}}"     = $swipeCsvStatus
    "{{LOGCAT_TUNING_MARKER}}" = $logcatTuning
    "{{PHYSICAL_SWIPE_SCORE}}" = "NOT_COLLECTED (manual Owner inspection required)"
}
foreach ($k in $replacements.Keys) {
    $tpl = $tpl.Replace($k, $replacements[$k])
}
$reportOut = Join-Path $rawDir "BUILD_REPORT_002A_DEVICE.md"
Set-Content -Path $reportOut -Value $tpl -Encoding UTF8

Write-Host "Device verification collection finished."
Write-Host "Report saved: $reportOut"
