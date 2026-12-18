param([string]$Serial = 'emulator-5554')
$ErrorActionPreference = 'Stop'
$museumRoot = Split-Path -Parent $PSScriptRoot
$museumSdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA 'Android/Sdk' }
$museumAdb = Join-Path $museumSdk 'platform-tools/adb.exe'
$museumOutput = Join-Path $museumRoot 'artifacts/android'
New-Item -ItemType Directory -Force -Path $museumOutput | Out-Null
$museumChecks = [System.Collections.Generic.List[string]]::new()

function Read-MuseumUi {
    & $museumAdb -s $Serial shell uiautomator dump /data/local/tmp/museum-smoke.xml | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'UI hierarchy dump failed' }
    $museumXml = (& $museumAdb -s $Serial shell cat /data/local/tmp/museum-smoke.xml) -join "`n"
    return [xml]$museumXml
}
function Find-MuseumNode([xml]$Ui, [string]$Label) {
    return $Ui.SelectNodes('//node') | Where-Object {
        $_.package -eq 'org.museumguide.museum_ar' -and (($_.'content-desc' -split "`n")[0] -eq $Label -or $_.text -eq $Label)
    } | Select-Object -First 1
}
function Assert-MuseumLabel([string]$Label) {
    $museumNode = Find-MuseumNode (Read-MuseumUi) $Label
    if (-not $museumNode) { throw "Expected Android UI label: $Label" }
    $museumChecks.Add("UI: $Label")
}
function Tap-MuseumLabel([string]$Label) {
    $museumNode = Find-MuseumNode (Read-MuseumUi) $Label
    if (-not $museumNode) { throw "Cannot tap missing label: $Label" }
    $museumBounds = [regex]::Match($museumNode.bounds, '\[(\d+),(\d+)\]\[(\d+),(\d+)\]')
    if (-not $museumBounds.Success) { throw "Invalid UI bounds: $Label" }
    $museumX = [int](([int]$museumBounds.Groups[1].Value + [int]$museumBounds.Groups[3].Value) / 2)
    $museumY = [int](([int]$museumBounds.Groups[2].Value + [int]$museumBounds.Groups[4].Value) / 2)
    & $museumAdb -s $Serial shell input tap $museumX $museumY
}
function Capture-MuseumScreen([string]$Name) {
    & $museumAdb -s $Serial shell 'screencap -p /data/local/tmp/museum-smoke.png 2>/dev/null'
    & $museumAdb -s $Serial pull /data/local/tmp/museum-smoke.png (Join-Path $museumOutput "$Name.png") 2>$null | Out-Null
}

Assert-MuseumLabel 'Warisan yang hidup'
Capture-MuseumScreen 'beranda'
Tap-MuseumLabel 'Jelajah'
Assert-MuseumLabel 'Kain Sasirangan'
Capture-MuseumScreen 'jelajah'
Tap-MuseumLabel 'Kain Sasirangan'
Assert-MuseumLabel 'Koleksi'
$museumDetail = Read-MuseumUi
if (Find-MuseumNode $museumDetail 'Simpan koleksi') { Tap-MuseumLabel 'Simpan koleksi' }
Assert-MuseumLabel 'Hapus koleksi tersimpan'
Capture-MuseumScreen 'detail-favorit'
& $museumAdb -s $Serial shell input keyevent 4
Tap-MuseumLabel 'Koleksi'
Assert-MuseumLabel 'Kain Sasirangan'
Capture-MuseumScreen 'favorit'
Tap-MuseumLabel 'Profil'
Assert-MuseumLabel 'Pengunjung tamu'
Capture-MuseumScreen 'profil'
Tap-MuseumLabel 'Pengaturan & bantuan'
Assert-MuseumLabel 'Privasi'
Capture-MuseumScreen 'pengaturan'

# Relaunch exercises the real Android shared_preferences plugin persistence.
& $museumAdb -s $Serial shell am force-stop org.museumguide.museum_ar
& $museumAdb -s $Serial shell am start -W -n org.museumguide.museum_ar/.MainActivity | Out-Null
Assert-MuseumLabel 'Warisan yang hidup'
Tap-MuseumLabel 'Koleksi'
Assert-MuseumLabel 'Kain Sasirangan'
$museumChecks.Add('Favorite persists after force-stop and relaunch')
$museumPid = (& $museumAdb -s $Serial shell pidof org.museumguide.museum_ar).Trim()
if (-not $museumPid) { throw 'App process is not running' }
$museumRuntime = (& $museumAdb -s $Serial logcat -d "--pid=$museumPid" -s flutter AndroidRuntime) -join "`n"
$museumRuntime | Set-Content -LiteralPath (Join-Path $museumOutput 'runtime.log') -Encoding utf8
if ($museumRuntime -match 'FATAL EXCEPTION|Unhandled Exception') { throw 'App runtime exception found' }
$museumChecks.Add('No FATAL EXCEPTION or Unhandled Exception in current app process log')
@{ status = 'passed'; serial = $Serial; package = 'org.museumguide.museum_ar'; checks = $museumChecks.ToArray(); camera_tested = $false; ar_tested = $false; scope = 'Installed debug APK native guest navigation and persistence smoke' } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $museumOutput 'smoke-report.json') -Encoding utf8
Write-Output ("Android installed-APK smoke passed: {0} checks." -f $museumChecks.Count)
