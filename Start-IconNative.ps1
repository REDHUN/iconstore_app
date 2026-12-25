param(
    [switch]$SeedDemo,
    [switch]$StopDatabase,
    [switch]$Upgrade,
    [ValidateRange(1024, 65535)][int]$DatabasePort = 55440
)

$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$local = Join-Path $project '.local-native'
$pg = 'C:\Program Files\PostgreSQL\18\bin'
$odoo = 'C:\Program Files\Odoo 19.0.20261203'
$python = Join-Path $odoo 'python\python.exe'
$odooBin = Join-Path $odoo 'server\odoo-bin'
$pgdata = Join-Path $local 'pgdata'
$config = Join-Path $local 'odoo.conf'
$passwordFile = Join-Path $local 'db-password'

if ($StopDatabase) {
    & "$pg\pg_ctl.exe" -D $pgdata -w stop
    exit $LASTEXITCODE
}

if (!(Test-Path $config) -or !(Test-Path "$pgdata\PG_VERSION")) {
    throw 'The project-local Odoo configuration or PostgreSQL cluster is missing.'
}

& "$pg\pg_ctl.exe" -D $pgdata status
if ($LASTEXITCODE -ne 0) {
    & "$pg\pg_ctl.exe" -D $pgdata -l "$local\postgres.log" -o "-p $DatabasePort -h 127.0.0.1" -w start
    if ($LASTEXITCODE -ne 0) { throw "PostgreSQL did not start. Check $local\postgres.log." }
}

$baseArgs = @('-c', $config, '-d', 'icon_native_dev', '--db_port', $DatabasePort)
$savedPassword = $env:PGPASSWORD
try {
    $env:PGPASSWORD = Get-Content -Raw -LiteralPath $passwordFile
    $databaseExists = & "$pg\psql.exe" -w -h 127.0.0.1 -p $DatabasePort -U icon_local -d postgres -Atc "select 1 from pg_database where datname='icon_native_dev'"
    if ($LASTEXITCODE -ne 0) { throw "Cannot connect to the project PostgreSQL at 127.0.0.1:${DatabasePort}. Check that the running cluster uses this port." }
    $installed = 0
    if ($databaseExists -eq '1') {
        $hasModulesTable = & "$pg\psql.exe" -w -h 127.0.0.1 -p $DatabasePort -U icon_local -d icon_native_dev -Atc "select to_regclass('public.ir_module_module') is not null"
        if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect the development database.' }
        if ($hasModulesTable -eq 't') {
            $installed = & "$pg\psql.exe" -w -h 127.0.0.1 -p $DatabasePort -U icon_local -d icon_native_dev -Atc "select count(*) from ir_module_module where state='installed' and name in ('icon_store','icon_mobile_api')"
            if ($LASTEXITCODE -ne 0) { throw 'Cannot inspect installed Odoo modules.' }
        }
    }
} finally {
    $env:PGPASSWORD = $savedPassword
}

if ($Upgrade -and $installed -eq 2) {
    Write-Host 'Upgrading the iCON modules. Check .local-native\odoo.log for progress.'
    $modules = 'icon_base,icon_buyback,icon_repair,icon_refurb,icon_website,icon_store,icon_mobile_api,icon_admin,icon_home_builder,icon_storage'
    & $python $odooBin @baseArgs -u $modules --stop-after-init --no-http
    if ($LASTEXITCODE -ne 0) { throw "The upgrade failed. Check $local\odoo.log." }
}

if ($installed -ne 2) {
    Write-Host 'Installing iCON Store and Mobile API. Check .local-native\odoo.log for progress.'
    & $python $odooBin @baseArgs -i icon_store,icon_mobile_api --stop-after-init --no-http
    if ($LASTEXITCODE -ne 0) { throw "Odoo initialization failed. Check $local\odoo.log." }
}

if ($SeedDemo -and !(Test-Path "$local\demo-seeded")) {
    $env:ICON_TOOLS_DIR = Join-Path $project 'addons\icon_mobile\tools'
    $env:ICON_SAMPLE_STOCK = '1'
@"
from pathlib import Path
import os
for script in ('load_real_catalog.py', 'load_demo_activity.py'):
    exec(compile((Path(os.environ['ICON_TOOLS_DIR']) / script).read_bytes(), script, 'exec'), globals())
"@ | & $python $odooBin shell @baseArgs --no-http
    if ($LASTEXITCODE -ne 0) { throw "Demo data import failed. Check $local\odoo.log." }
    New-Item "$local\demo-seeded" -ItemType File | Out-Null
}

Write-Host 'Odoo login: http://localhost:8099/web/login'
Write-Host 'API check: http://localhost:8099/api/v1/config'
Write-Host "Logs: $local\odoo.log"
# This script only serves the development database. A public server must not set this:
# it shows login codes in the app instead of sending them.
if (-not $env:ICON_OTP_TEST_MODE) { $env:ICON_OTP_TEST_MODE = '1' }
if (-not $env:ODOO_MAX_HTTP_THREADS) { $env:ODOO_MAX_HTTP_THREADS = '10' }
& $python $odooBin @baseArgs
exit $LASTEXITCODE
