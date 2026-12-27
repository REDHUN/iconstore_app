# Runs the on-device app tour (integration_test/) on the running Android emulator,
# and runs it again whenever a file in integration_test/ changes. Close the window to stop.
# Logs: .local-native\flutter-qa\e2e-*.log, screenshots: .local-native\flutter-qa\shots
$ErrorActionPreference = 'Continue'
$project = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$app = Join-Path $project 'mobile\icon_app\icon_app\icon_customer'
$out = Join-Path $project '.local-native\flutter-qa'
$flutter = (Get-Command flutter -ErrorAction SilentlyContinue).Source
if (-not $flutter) { $flutter = "$env:USERPROFILE\development\flutter\bin\flutter.bat" }
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
$status = Join-Path $out 'e2e-status.txt'
function Say($text) { $line = "$(Get-Date -Format 'HH:mm:ss') $text"; Add-Content $status $line; Write-Host $line }

Set-Location $app
& $flutter pub get *> "$out\e2e-pub-get.log"
Say "pub get exit $LASTEXITCODE"
$last = ''
$run = 0
while ($true) {
    $sig = (Get-ChildItem integration_test -File | Get-FileHash | ForEach-Object Hash) -join ''
    if ($sig -ne $last) {
        $last = $sig
        $run++
        $device = ((& $adb devices) -match '^emulator-\d+\s+device' | Select-Object -First 1) -replace '\s.*$', ''
        if (-not $device) { Say "run $run skipped: no emulator is running"; Start-Sleep 10; continue }
        Remove-Item (Join-Path $out 'shots') -Recurse -Force -ErrorAction SilentlyContinue
        Say "run $run started on $device"
        & $flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_tour_test.dart -d $device *> "$out\e2e-$run.log"
        Say "run $run finished, exit $LASTEXITCODE"
    }
    Start-Sleep 5
}
