# Backs up and upgrades the development backend, runs the Flutter test suite,
# then installs the customer app on an Android emulator for a hands-on test.
# Progress: .local-native\flutter-qa\status.txt. Every step has its own log there.
$ErrorActionPreference = 'Continue'
$project = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$app = Join-Path $project 'mobile\icon_app\icon_app\icon_customer'
$out = Join-Path $project '.local-native\flutter-qa'
New-Item -ItemType Directory -Force $out | Out-Null
Get-ChildItem $out -File | Remove-Item -Force
$status = Join-Path $out 'status.txt'
function Say($text) { $line = "$(Get-Date -Format 'HH:mm:ss') $text"; Add-Content $status $line; Write-Host $line }

$odoo = 'C:\Program Files\Odoo 19.0.20261203'
$python = Join-Path $odoo 'python\python.exe'
$odooBin = Join-Path $odoo 'server\odoo-bin'
$pg = 'C:\Program Files\PostgreSQL\18\bin'
$config = Join-Path $project '.local-native\odoo.conf'

# ---------------------------------------------------------------- tools
$flutter = (Get-Command flutter -ErrorAction SilentlyContinue).Source
if (-not $flutter) {
    foreach ($dir in 'C:\flutter', 'C:\src\flutter', "$env:USERPROFILE\flutter", 'D:\flutter', 'D:\development\flutter', "$env:USERPROFILE\development\flutter") {
        if (Test-Path "$dir\bin\flutter.bat") { $flutter = "$dir\bin\flutter.bat"; break }
    }
}
$sdk = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk") | Where-Object { $_ -and (Test-Path "$_\platform-tools\adb.exe") } | Select-Object -First 1
Say "flutter: $flutter"
Say "android sdk: $sdk"
if (-not $flutter -or -not $sdk) { Say 'STOPPED: Flutter or the Android SDK was not found.'; exit 1 }
$adb = "$sdk\platform-tools\adb.exe"
$emulator = "$sdk\emulator\emulator.exe"
& $flutter --version *> "$out\flutter-version.log"
$avds = @(& $emulator -list-avds 2>$null | Where-Object { $_ -and $_ -notmatch '^INFO' })
Say "emulators: $($avds -join ', ')"

# ---------------------------------------------------------------- emulator (boots while the rest runs)
$running = (& $adb devices) -match 'emulator-\d+\s+device'
if (-not $running) {
    if (-not $avds) { Say 'STOPPED: no Android emulator (AVD) exists. Create one in Android Studio > Device Manager.'; exit 1 }
    Start-Process $emulator -ArgumentList @('-avd', $avds[0], '-netdelay', 'none', '-netspeed', 'full') | Out-Null
    Say "starting emulator $($avds[0])"
}

# ---------------------------------------------------------------- backend: backup, then upgrade
& "$pg\pg_ctl.exe" -D "$project\.local-native\pgdata" status *> $null
if ($LASTEXITCODE -ne 0) {
    & "$pg\pg_ctl.exe" -D "$project\.local-native\pgdata" -l "$project\.local-native\postgres.log" -o '-p 55440 -h 127.0.0.1' -w start *> "$out\postgres-start.log"
}
Say 'backing up the database and filestore'
try {
    & (Join-Path $project 'ops\Backup-IconProject.ps1') -ProjectRoot $project -Label 'pre_claude_fixes_upgrade' *> "$out\backup.log"
} catch {
    Say "STOPPED: the backup failed, so nothing was upgraded: $_"; exit 1
}
Say 'backup done'

$listener = Get-NetTCPConnection -LocalPort 8099 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if ($listener) { Stop-Process -Id $listener.OwningProcess -Force; Start-Sleep 3; Say 'stopped the running Odoo' }
Start-Process powershell -ArgumentList @('-NoExit', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $project 'Start-IconNative.ps1'), '-Upgrade') -WorkingDirectory $project | Out-Null
Say 'Odoo is upgrading in its own window, then it keeps serving there'

# ---------------------------------------------------------------- Flutter checks
Push-Location $app
Say 'flutter pub get'
& $flutter pub get *> "$out\pub-get.log"
Say "pub get exit $LASTEXITCODE"
Say 'flutter analyze'
& $flutter analyze --no-fatal-infos *> "$out\analyze.log"
Say "analyze exit $LASTEXITCODE"
Say 'flutter test'
& $flutter test --reporter expanded *> "$out\test.log"
Say "test exit $LASTEXITCODE"

# ---------------------------------------------------------------- wait for the backend
$deadline = (Get-Date).AddMinutes(20)
do {
    Start-Sleep 10
    try { $ok = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 'http://127.0.0.1:8099/api/v1/config').StatusCode -eq 200 } catch { $ok = $false }
} until ($ok -or (Get-Date) -gt $deadline)
if (-not $ok) { Pop-Location; Say 'STOPPED: Odoo did not answer within 20 minutes. Check the Odoo window and .local-native\odoo.log.'; exit 1 }
Say 'Odoo is up'
Get-Content (Join-Path $PSScriptRoot 'flutter_qa_seed.py') | & $python $odooBin shell -c $config -d icon_native_dev --db_port 55440 --no-http --log-level=warn *> "$out\seed.log"
Say "seed exit $LASTEXITCODE"

# ---------------------------------------------------------------- app on the emulator
& $adb wait-for-device
$deadline = (Get-Date).AddMinutes(8)
while (((& $adb shell getprop sys.boot_completed) -join '').Trim() -ne '1' -and (Get-Date) -lt $deadline) { Start-Sleep 5 }
Say 'emulator booted'
Say 'building the debug app'
& $flutter build apk --debug *> "$out\build.log"
Say "build exit $LASTEXITCODE"
& $adb install -r 'build\app\outputs\flutter-apk\app-debug.apk' *> "$out\install.log"
Say "install exit $LASTEXITCODE"
& $adb logcat -c
Start-Process $adb -ArgumentList @('logcat', '-v', 'time', 'flutter:V', 'AndroidRuntime:E', '*:S') -RedirectStandardOutput "$out\app-logcat.log" -WindowStyle Hidden | Out-Null
& $adb shell monkey -p in.iconstore.icon_customer -c android.intent.category.LAUNCHER 1 *> $null
Pop-Location
Say 'DONE: the app is open on the emulator'
