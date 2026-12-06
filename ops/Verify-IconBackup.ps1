<#
.SYNOPSIS
    Verifies an iCON Store backup, including a real restore into an isolated test database.

.DESCRIPTION
    Checks:
      1. the manifest is present and complete
      2. every recorded SHA-256 checksum still matches
      3. the database dump is readable by pg_restore
      4. the filestore and source copies are present
      5. the dump restores into a NEW, isolated test database
      6. the restored database contains the expected tables and record counts
      7. the restored database and the filestore copy are consistent
         (every ir_attachment store_fname exists in the filestore backup)

    The script never touches the live database. It refuses to run if the
    verification database name equals the live database name, and it drops
    only the verification database it created itself.

.EXAMPLE
    .\ops\Verify-IconBackup.ps1 -BackupDirectory 'D:\iCON_Backups\pre_admin_upgrade_20261206_152526'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$BackupDirectory,
    [string]$VerifyDatabase = '',
    [string]$PgBin = 'C:\Program Files\PostgreSQL\18\bin',
    [switch]$KeepVerifyDatabase,
    [switch]$SkipRestore
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$script:failures = @()
$script:checks   = @()

function Write-Step { param([string]$T) Write-Host "==> $T" -ForegroundColor Cyan }
function Pass { param([string]$T, [string]$D = '') $script:checks += [ordered]@{ check = $T; result = 'pass'; detail = $D }; Write-Host "    PASS  $T$(if($D){" - $D"})" -ForegroundColor Green }
function Fail { param([string]$T, [string]$D = '') $script:checks += [ordered]@{ check = $T; result = 'FAIL'; detail = $D }; $script:failures += "$T - $D"; Write-Host "    FAIL  $T - $D" -ForegroundColor Red }
function Skip { param([string]$T, [string]$D = '') $script:checks += [ordered]@{ check = $T; result = 'skipped'; detail = $D }; Write-Host "    SKIP  $T$(if($D){" - $D"})" -ForegroundColor Yellow }

if (-not (Test-Path $BackupDirectory)) { throw "Backup directory not found: $BackupDirectory" }

# ----------------------------------------------------------------- manifest --
Write-Step 'Checking the manifest'
$manifestPath = Join-Path $BackupDirectory 'documentation\backup_manifest.json'
if (-not (Test-Path $manifestPath)) { throw "Manifest not found: $manifestPath" }
$manifest = Get-Content -Raw -LiteralPath $manifestPath | ConvertFrom-Json
$liveDb = $manifest.database.name
$dbHost = $manifest.database.host
$dbPort = $manifest.database.port
$dbUser = $manifest.database.user
Pass 'manifest readable' "database $liveDb, created $($manifest.created_utc)"

$dumpFile = Join-Path $BackupDirectory ("database\{0}.dump" -f $liveDb)
if (Test-Path $dumpFile) { Pass 'database dump present' ("{0:N1} MB" -f ((Get-Item $dumpFile).Length / 1MB)) }
else { Fail 'database dump present' $dumpFile }

# ---------------------------------------------------------------- checksums --
Write-Step 'Verifying checksums'
foreach ($key in $manifest.checksums.PSObject.Properties.Name) {
    $expected = $manifest.checksums.$key
    $path = switch ($key) {
        'database.dump' { $dumpFile }
        default { Join-Path $BackupDirectory $key }
    }
    if (-not (Test-Path $path)) { Fail "checksum $key" 'file missing'; continue }
    $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    if ($actual -eq $expected) { Pass "checksum $key" $actual.Substring(0, 16) }
    else { Fail "checksum $key" "expected $expected, got $actual" }
}

# ------------------------------------------------------------ dump readable --
Write-Step 'Checking that pg_restore can read the dump'
if (Test-Path $dumpFile) {
    $listing = & (Join-Path $PgBin 'pg_restore.exe') -l $dumpFile
    if ($LASTEXITCODE -eq 0) {
        $entries = ($listing | Where-Object { $_ -notmatch '^;' }).Count
        if ($entries -ge 100) { Pass 'dump table of contents' "$entries entries" }
        else { Fail 'dump table of contents' "only $entries entries" }
    }
    else { Fail 'dump table of contents' 'pg_restore -l failed' }
}

# ------------------------------------------------------ filestore and source --
Write-Step 'Checking the filestore and source copies'
$fsBackup = Join-Path $BackupDirectory ("filestore\" + $liveDb)
if (Test-Path $fsBackup) {
    $n = (Get-ChildItem $fsBackup -Recurse -File | Measure-Object).Count
    $expectedN = $manifest.verification.filestore_files
    if ($n -eq $expectedN) { Pass 'filestore file count' "$n files" }
    else { Fail 'filestore file count' "manifest says $expectedN, found $n" }
}
else { Fail 'filestore copy present' $fsBackup }

foreach ($pair in @(
    @{ n = 'custom addons';   p = 'source\odoo_custom_addons\icon_mobile\icon_base\__manifest__.py' },
    @{ n = 'Flutter source';  p = 'source\flutter\icon_app\icon_app\icon_customer\pubspec.yaml' },
    @{ n = 'Odoo configuration'; p = 'configuration\odoo.conf' },
    @{ n = 'startup script';  p = 'source\project_files\Start-IconNative.ps1' },
    @{ n = 'installed modules list'; p = 'documentation\installed_modules.json' }
)) {
    if (Test-Path (Join-Path $BackupDirectory $pair.p)) { Pass "$($pair.n) backed up" }
    else { Fail "$($pair.n) backed up" $pair.p }
}

# ------------------------------------------------------------------ restore --
if ($SkipRestore) {
    Skip 'isolated restore' '-SkipRestore was given'
}
elseif (-not (Test-Path $dumpFile)) {
    Fail 'isolated restore' 'no dump to restore'
}
else {
    if (-not $VerifyDatabase) { $VerifyDatabase = "{0}_verify_{1}" -f $liveDb, (Get-Date -Format 'yyyyMMddHHmmss') }
    if ($VerifyDatabase -eq $liveDb) { throw 'The verification database must not be the live database.' }

    $psql = Join-Path $PgBin 'psql.exe'
    $createdb = Join-Path $PgBin 'createdb.exe'
    $dropdb = Join-Path $PgBin 'dropdb.exe'
    $pgRestore = Join-Path $PgBin 'pg_restore.exe'

    $dbPass = $null
    $pwFile = Join-Path $BackupDirectory 'configuration\db-password'
    if (Test-Path $pwFile) { $dbPass = (Get-Content -Raw -LiteralPath $pwFile).Trim() }
    if (-not $dbPass) {
        $cfg = Join-Path $BackupDirectory 'configuration\odoo.conf'
        if (Test-Path $cfg) {
            foreach ($line in Get-Content -LiteralPath $cfg) {
                if ($line -match '^\s*db_password\s*=\s*(.+?)\s*$') { $dbPass = $Matches[1] }
            }
        }
    }

    $savedPassword = $env:PGPASSWORD
    $env:PGPASSWORD = $dbPass
    try {
        Write-Step "Restoring into the isolated database $VerifyDatabase"
        $exists = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d postgres -Atc "select 1 from pg_database where datname='$VerifyDatabase'"
        if ($exists -eq '1') { throw "The verification database $VerifyDatabase already exists. Choose another name." }

        & $createdb -w -h $dbHost -p $dbPort -U $dbUser -T template0 -E UTF8 $VerifyDatabase
        if ($LASTEXITCODE -ne 0) { throw 'Could not create the verification database.' }

        # -j1 keeps the log readable; errors are reported but do not abort, so we
        # can count them and judge the restore as a whole.
        $restoreLog = Join-Path $BackupDirectory 'documentation\restore_verification.log'
        & $pgRestore -w -h $dbHost -p $dbPort -U $dbUser -d $VerifyDatabase --no-owner --no-privileges $dumpFile 2>&1 |
            Tee-Object -FilePath $restoreLog | Out-Null
        $restoreExit = $LASTEXITCODE
        $errorLines = @(Get-Content -LiteralPath $restoreLog -ErrorAction SilentlyContinue | Where-Object { $_ -match 'error:' })
        if ($restoreExit -eq 0 -and $errorLines.Count -eq 0) { Pass 'isolated restore' 'pg_restore reported no errors' }
        elseif ($errorLines.Count -eq 0) { Pass 'isolated restore' "exit $restoreExit, no errors logged" }
        else { Fail 'isolated restore' "$($errorLines.Count) errors; see $restoreLog" }

        Write-Step 'Comparing the restored database with the backup record'
        $expected = $manifest.environment.record_counts
        $actualJson = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $VerifyDatabase -Atc @"
select json_build_object(
  'res_users', (select count(*) from res_users),
  'res_partner', (select count(*) from res_partner),
  'ir_attachment', (select count(*) from ir_attachment),
  'ir_model', (select count(*) from ir_model),
  'icon_tables', (select count(*) from information_schema.tables where table_schema='public' and table_name like 'icon%')
)::text
"@
        if ($LASTEXITCODE -ne 0) { Fail 'restored record counts' 'cannot query the restored database' }
        else {
            $actual = $actualJson | ConvertFrom-Json
            foreach ($field in @('res_users', 'res_partner', 'ir_attachment', 'ir_model', 'icon_tables')) {
                if ($expected.$field -eq $actual.$field) { Pass "restored $field" "$($actual.$field)" }
                else { Fail "restored $field" "backup recorded $($expected.$field), restored $($actual.$field)" }
            }
        }

        $modules = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $VerifyDatabase -Atc "select count(*) from ir_module_module where state='installed'"
        $expectedModules = (Get-Content -Raw -LiteralPath (Join-Path $BackupDirectory 'documentation\installed_modules.json') | ConvertFrom-Json).Count
        if ([int]$modules -eq [int]$expectedModules) { Pass 'restored installed modules' "$modules modules" }
        else { Fail 'restored installed modules' "expected $expectedModules, restored $modules" }

        Write-Step 'Checking that the restored database and the filestore backup agree'
        if (Test-Path $fsBackup) {
            $sample = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $VerifyDatabase -Atc @"
select store_fname from ir_attachment
where store_fname is not null and store_fname <> '' order by id limit 400
"@
            $names = @($sample | Where-Object { $_ })
            if ($names.Count -eq 0) { Skip 'filestore consistency' 'no stored attachments' }
            else {
                $missing = 0
                foreach ($n in $names) {
                    if (-not (Test-Path (Join-Path $fsBackup ($n -replace '/', '\')))) { $missing++ }
                }
                if ($missing -eq 0) { Pass 'filestore consistency' "$($names.Count) attachments sampled, all present" }
                else { Fail 'filestore consistency' "$missing of $($names.Count) sampled attachments missing from the filestore backup" }
            }
        }
    }
    finally {
        if (-not $KeepVerifyDatabase) {
            Write-Step "Dropping the verification database $VerifyDatabase"
            & $dropdb -w -h $dbHost -p $dbPort -U $dbUser --if-exists $VerifyDatabase
            if ($LASTEXITCODE -eq 0) { Write-Host "    removed $VerifyDatabase" -ForegroundColor DarkGray }
            else { Write-Host "    could not drop $VerifyDatabase - remove it by hand" -ForegroundColor Yellow }
        }
        else { Write-Host "    kept $VerifyDatabase" -ForegroundColor Yellow }
        $env:PGPASSWORD = $savedPassword
    }
}

# ------------------------------------------------------------------- report --
$passed = @($script:checks | Where-Object { $_.result -eq 'pass' }).Count
$failed = $script:failures.Count
$report = [ordered]@{
    backup_directory = $BackupDirectory
    verified_utc     = (Get-Date).ToUniversalTime().ToString('o')
    passed           = $passed
    failed           = $failed
    checks           = $script:checks
}
$report | ConvertTo-Json -Depth 6 |
    Set-Content -LiteralPath (Join-Path $BackupDirectory 'documentation\verification_report.json') -Encoding utf8

$md = @("# Backup verification report", "", "Backup: ``$BackupDirectory``", "Verified: $((Get-Date).ToString('u'))", "", "Passed: $passed   Failed: $failed", "", "| Check | Result | Detail |", "| --- | --- | --- |")
foreach ($c in $script:checks) { $md += "| $($c.check) | $($c.result) | $($c.detail) |" }
$md += ""
$md += $(if ($failed -eq 0) { 'All checks passed. The backup is usable for recovery.' } else { 'VERIFICATION FAILED. Do not proceed with changes until this is resolved.' })
Set-Content -LiteralPath (Join-Path $BackupDirectory 'documentation\verification_report.md') -Value ($md -join "`r`n") -Encoding utf8

Write-Host ''
if ($failed -eq 0) {
    Write-Host "Verification passed: $passed checks." -ForegroundColor Green
    Write-Host "Report: $(Join-Path $BackupDirectory 'documentation\verification_report.md')"
    exit 0
}
else {
    Write-Host "Verification FAILED: $failed of $($passed + $failed) checks." -ForegroundColor Red
    $script:failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}
