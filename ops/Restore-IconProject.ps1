<#
.SYNOPSIS
    Restores the iCON Store project from a verified backup.

.DESCRIPTION
    Restores, from a backup directory produced by Backup-IconProject.ps1:
      * the PostgreSQL database
      * the Odoo filestore
      * the custom Odoo addons
      * the Flutter source
      * the configuration files

    SAFETY

    By default the script restores the database into a NEW database and does not
    touch the live one. Restoring over the live database is destructive and
    requires BOTH -OverwriteLiveDatabase AND typing the database name when asked.

    Before overwriting, the script takes a safety dump of the current live
    database, so even a mistaken rollback is reversible.

    Nothing is deleted unless you ask for it explicitly.

.EXAMPLE
    # Safe: restore into a scratch database to inspect it
    .\ops\Restore-IconProject.ps1 -BackupDirectory 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526'

.EXAMPLE
    # Full rollback of the live environment (asks for confirmation)
    .\ops\Restore-IconProject.ps1 -BackupDirectory 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526' `
        -OverwriteLiveDatabase -RestoreFilestore -RestoreSource
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$BackupDirectory,
    [string]$ProjectRoot = '',
    [string]$PgBin = 'C:\Program Files\PostgreSQL\18\bin',
    [string]$TargetDatabase = '',
    [switch]$OverwriteLiveDatabase,
    [switch]$RestoreFilestore,
    [switch]$RestoreSource,
    [switch]$RestoreConfiguration,
    [switch]$SkipDatabase
)

# $PSScriptRoot is not populated in a param block default on every host (it is
# empty when the script is launched with `powershell -File` from some wrappers),
# which used to make this script die before it did anything. Work the project
# root out here instead, where both sources are available.
if (-not $ProjectRoot) {
    $scriptDir = $PSScriptRoot
    if (-not $scriptDir) { $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
    if (-not $scriptDir) { $scriptDir = (Get-Location).Path }
    $ProjectRoot = Split-Path -Parent $scriptDir
}

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Write-Step { param([string]$T) Write-Host "==> $T" -ForegroundColor Cyan }
function Write-Ok { param([string]$T) Write-Host "    OK  $T" -ForegroundColor Green }
function Write-Danger { param([string]$T) Write-Host "    !!  $T" -ForegroundColor Red }

if (-not (Test-Path $BackupDirectory)) { throw "Backup directory not found: $BackupDirectory" }
$manifestPath = Join-Path $BackupDirectory 'documentation\backup_manifest.json'
if (-not (Test-Path $manifestPath)) { throw "Manifest not found: $manifestPath" }
$manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json

$liveDb = $manifest.database.name
$dbHost = $manifest.database.host
$dbPort = $manifest.database.port
$dbUser = $manifest.database.user
$dumpFile = Join-Path $BackupDirectory ("database\{0}.dump" -f $liveDb)

Write-Host ''
Write-Host "Backup:    $BackupDirectory"
Write-Host "Created:   $($manifest.created_utc)"
Write-Host "Database:  $liveDb at ${dbHost}:${dbPort}"
Write-Host "Git:       $($manifest.git.branch) at $($manifest.git.commit)"
Write-Host ''

# -------------------------------------------------------- integrity first --
Write-Step 'Checking the backup integrity before restoring'
foreach ($key in $manifest.checksums.PSObject.Properties.Name) {
    $path = if ($key -eq 'database.dump') { $dumpFile } else { Join-Path $BackupDirectory $key }
    if (-not (Test-Path $path)) { throw "Backup file missing: $path" }
    $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    if ($actual -ne $manifest.checksums.$key) { throw "Checksum mismatch for $key. The backup is damaged; do not restore from it." }
    Write-Ok "$key checksum matches"
}

# --------------------------------------------------------- Odoo must be off --
$touchesLive = $OverwriteLiveDatabase -or $RestoreSource -or $RestoreConfiguration
$odooRunning = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue |
                 Where-Object { $_.CommandLine -and $_.CommandLine -match 'odoo-bin' })
if ($odooRunning.Count -gt 0) {
    if ($touchesLive) {
        Write-Danger "Odoo appears to be running (PID $($odooRunning[0].ProcessId))."
        Write-Host '    This restore would replace files or the database Odoo is using.' -ForegroundColor Yellow
        Write-Host '    Stop it first, then run this script again:' -ForegroundColor Yellow
        Write-Host '      press Ctrl+C in the window running Start-IconNative.ps1, or' -ForegroundColor Yellow
        Write-Host "      Stop-Process -Id $($odooRunning[0].ProcessId)" -ForegroundColor Yellow
        throw 'Odoo is running. Restoring over the live environment while it is connected would corrupt the result.'
    }
    Write-Host "    !   Odoo is running (PID $($odooRunning[0].ProcessId)). That is fine: this restore only writes to a separate database and filestore." -ForegroundColor Yellow
}
else { Write-Ok 'Odoo is not running' }

$psql      = Join-Path $PgBin 'psql.exe'
$createdb  = Join-Path $PgBin 'createdb.exe'
$dropdb    = Join-Path $PgBin 'dropdb.exe'
$pgDump    = Join-Path $PgBin 'pg_dump.exe'
$pgRestore = Join-Path $PgBin 'pg_restore.exe'

$dbPass = $null
$pwFile = Join-Path $BackupDirectory 'configuration\db-password'
if (Test-Path $pwFile) { $dbPass = (Get-Content -Raw -LiteralPath $pwFile).Trim() }
if (-not $dbPass) {
    $cfg = Join-Path $BackupDirectory 'configuration\odoo.conf'
    foreach ($line in Get-Content -LiteralPath $cfg) {
        if ($line -match '^\s*db_password\s*=\s*(.+?)\s*$') { $dbPass = $Matches[1] }
    }
}

# ---------------------------------------------------------------- database --
if ($SkipDatabase) {
    Write-Step 'Skipping the database (as requested)'
}
else {
    if ($OverwriteLiveDatabase) {
        if ($TargetDatabase -and $TargetDatabase -ne $liveDb) {
            throw '-OverwriteLiveDatabase restores onto the live database; do not also pass -TargetDatabase.'
        }
        $TargetDatabase = $liveDb
        Write-Host ''
        Write-Danger "This will REPLACE the live database '$liveDb'."
        Write-Danger 'All data created after the backup was taken will be lost.'
        Write-Host ''
        $typed = Read-Host "Type the database name '$liveDb' to confirm, or anything else to abort"
        if ($typed -ne $liveDb) { Write-Host 'Aborted. Nothing was changed.' -ForegroundColor Yellow; exit 2 }
    }
    elseif (-not $TargetDatabase) {
        $TargetDatabase = "{0}_restored_{1}" -f $liveDb, (Get-Date -Format 'yyyyMMddHHmmss')
        Write-Step "No target given; restoring into the new database $TargetDatabase (the live database is untouched)"
    }

    $savedPassword = $env:PGPASSWORD
    $env:PGPASSWORD = $dbPass
    try {
        $exists = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d postgres -Atc "select 1 from pg_database where datname='$TargetDatabase'"
        if ($LASTEXITCODE -ne 0) { throw "Cannot connect to PostgreSQL at ${dbHost}:${dbPort}." }

        if ($exists -eq '1') {
            if (-not $OverwriteLiveDatabase) {
                throw "The database $TargetDatabase already exists. Choose a different -TargetDatabase."
            }
            # Safety dump of what we are about to destroy.
            $safetyDir = Join-Path (Split-Path $BackupDirectory -Parent) ('pre_rollback_safety_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
            New-Item -ItemType Directory -Force -Path $safetyDir | Out-Null
            $safetyDump = Join-Path $safetyDir "$liveDb.before_rollback.dump"
            Write-Step "Taking a safety dump of the current $liveDb first"
            & $pgDump -w -h $dbHost -p $dbPort -U $dbUser -d $TargetDatabase -Fc -Z 6 -f $safetyDump
            if ($LASTEXITCODE -ne 0) { throw 'The safety dump failed. Aborting the rollback: nothing was changed.' }
            Write-Ok "safety dump: $safetyDump"

            Write-Step "Disconnecting sessions and dropping $TargetDatabase"
            & $psql -w -h $dbHost -p $dbPort -U $dbUser -d postgres -Atc @"
select pg_terminate_backend(pid) from pg_stat_activity where datname='$TargetDatabase' and pid <> pg_backend_pid()
"@ | Out-Null
            & $dropdb -w -h $dbHost -p $dbPort -U $dbUser --if-exists $TargetDatabase
            if ($LASTEXITCODE -ne 0) { throw "Could not drop $TargetDatabase. The safety dump is at $safetyDump." }
        }

        Write-Step "Creating and restoring $TargetDatabase"
        & $createdb -w -h $dbHost -p $dbPort -U $dbUser -T template0 -E UTF8 $TargetDatabase
        if ($LASTEXITCODE -ne 0) { throw "Could not create $TargetDatabase." }

        $log = Join-Path $BackupDirectory 'documentation\restore_run.log'
        & $pgRestore -w -h $dbHost -p $dbPort -U $dbUser -d $TargetDatabase --no-owner --no-privileges $dumpFile 2>&1 |
            Tee-Object -FilePath $log | Out-Null
        $errors = @(Get-Content -LiteralPath $log -ErrorAction SilentlyContinue | Where-Object { $_ -match 'error:' })
        if ($errors.Count -gt 0) { throw "pg_restore reported $($errors.Count) errors; see $log" }

        $counts = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $TargetDatabase -Atc @"
select 'res_users='||(select count(*) from res_users)||
       ' res_partner='||(select count(*) from res_partner)||
       ' ir_attachment='||(select count(*) from ir_attachment)||
       ' modules='||(select count(*) from ir_module_module where state='installed')
"@
        Write-Ok "restored: $counts"
        Write-Ok "expected: res_users=$($manifest.environment.record_counts.res_users) res_partner=$($manifest.environment.record_counts.res_partner) ir_attachment=$($manifest.environment.record_counts.ir_attachment)"
    }
    finally { $env:PGPASSWORD = $savedPassword }
}

# --------------------------------------------------------------- filestore --
if ($RestoreFilestore) {
    $fsBackup = Join-Path $BackupDirectory ("filestore\" + $liveDb)
    if (-not (Test-Path $fsBackup)) { throw "No filestore backup at $fsBackup" }
    $dataDir = $manifest.environment.data_dir
    $fsTargetName = if ($TargetDatabase) { $TargetDatabase } else { $liveDb }
    $fsTarget = Join-Path $dataDir ("filestore\" + $fsTargetName)

    if (Test-Path $fsTarget) {
        $aside = "$fsTarget.replaced_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
        Write-Step "Moving the existing filestore aside to $aside"
        Move-Item -LiteralPath $fsTarget -Destination $aside
        Write-Ok 'existing filestore preserved, not deleted'
    }
    Write-Step "Restoring the filestore to $fsTarget"
    robocopy $fsBackup $fsTarget /E /R:2 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Restoring the filestore failed (robocopy exit $LASTEXITCODE)." }
    $n = (Get-ChildItem $fsTarget -Recurse -File | Measure-Object).Count
    Write-Ok "$n files restored (backup recorded $($manifest.verification.filestore_files))"
}
else { Write-Step 'Skipping the filestore (pass -RestoreFilestore to restore it)' }

# ------------------------------------------------------------------ source --
if ($RestoreSource) {
    foreach ($pair in @(
        @{ from = 'source\odoo_custom_addons'; to = 'addons' },
        @{ from = 'source\flutter';            to = 'mobile' }
    )) {
        $src = Join-Path $BackupDirectory $pair.from
        if (-not (Test-Path $src)) { continue }
        $dst = Join-Path $ProjectRoot $pair.to
        if (Test-Path $dst) {
            $aside = Join-Path $ProjectRoot ("{0}.replaced_{1}" -f $pair.to, (Get-Date -Format 'yyyyMMdd_HHmmss'))
            Write-Step "Moving $dst aside to $aside"
            Move-Item -LiteralPath $dst -Destination $aside
        }
        Write-Step "Restoring $($pair.to) from the backup"
        robocopy $src $dst /E /R:2 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "Restoring $($pair.to) failed." }
        Write-Ok "$($pair.to) restored"
    }
    Write-Host '    Note: Flutter build caches were not in the backup. Run "flutter pub get" afterwards.' -ForegroundColor Yellow
}
else { Write-Step 'Skipping the source code (pass -RestoreSource to restore it)' }

# ----------------------------------------------------------- configuration --
if ($RestoreConfiguration) {
    $cfgSrc = Join-Path $BackupDirectory 'configuration\odoo.conf'
    $cfgDst = Join-Path $ProjectRoot '.local-native\odoo.conf'
    if (Test-Path $cfgDst) { Copy-Item -LiteralPath $cfgDst -Destination "$cfgDst.replaced_$(Get-Date -Format 'yyyyMMdd_HHmmss')" }
    Copy-Item -LiteralPath $cfgSrc -Destination $cfgDst -Force
    Write-Ok 'odoo.conf restored (the previous one was kept alongside it)'
    $pwSrc = Join-Path $BackupDirectory 'configuration\db-password'
    if (Test-Path $pwSrc) {
        Copy-Item -LiteralPath $pwSrc -Destination (Join-Path $ProjectRoot '.local-native\db-password') -Force
        Write-Ok 'db-password restored'
    }
}
else { Write-Step 'Skipping the configuration (pass -RestoreConfiguration to restore it)' }

Write-Host ''
Write-Host 'Restore finished.' -ForegroundColor Green
if ($TargetDatabase -and $TargetDatabase -ne $liveDb) {
    Write-Host "  The data was restored into '$TargetDatabase'. The live database '$liveDb' was not changed." -ForegroundColor Yellow
    Write-Host "  To start Odoo against it:" -ForegroundColor Yellow
    Write-Host "    & 'C:\Program Files\Odoo 19.0.20261203\python\python.exe' 'C:\Program Files\Odoo 19.0.20261203\server\odoo-bin' -c .local-native\odoo.conf -d $TargetDatabase --db_port $dbPort"
    Write-Host "  (the configuration file sets dbfilter to the live database only; pass --db-filter= to reach a restored copy)" -ForegroundColor DarkGray
}
else {
    Write-Host '  Start the application with:  .\Start-IconNative.ps1' -ForegroundColor Yellow
    Write-Host '  Then check:                  http://localhost:8099/web/login' -ForegroundColor Yellow
}
Write-Host "  Git rollback, if needed:     git checkout $($manifest.git.commit)"

# robocopy sets a non-zero exit code even on success; report the script result cleanly.
exit 0
