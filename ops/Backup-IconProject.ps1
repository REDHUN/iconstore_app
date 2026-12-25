<#
.SYNOPSIS
    Creates a complete, verifiable backup of the iCON Store project.

.DESCRIPTION
    Backs up, into one timestamped directory outside the project tree:
      * the PostgreSQL database (pg_dump custom format)
      * the Odoo filestore for that database
      * the custom Odoo addons
      * the Flutter source (build caches excluded)
      * project files, configuration and startup scripts
      * a manifest with SHA-256 checksums and environment details

    The script reads the live configuration from the Odoo configuration file
    instead of assuming names, ports or credentials.

    It never writes to the live database and never deletes anything.

.EXAMPLE
    .\ops\Backup-IconProject.ps1
    .\ops\Backup-IconProject.ps1 -Label pre_deployment -BackupRoot 'E:\iCON_Backups'
#>
[CmdletBinding()]
param(
    [string]$ProjectRoot = '',
    [string]$BackupRoot  = 'D:\iCON_Backups',
    [string]$Label       = 'pre_admin_upgrade',
    [string]$PgBin       = 'C:\Program Files\PostgreSQL\18\bin',
    [string]$ConfigFile  = ''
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

function Write-Step { param([string]$Text) Write-Host "==> $Text" -ForegroundColor Cyan }
function Write-Ok   { param([string]$Text) Write-Host "    OK  $Text" -ForegroundColor Green }
function Write-Warn { param([string]$Text) Write-Host "    !   $Text" -ForegroundColor Yellow }

# ---------------------------------------------------------------- discovery --
if (-not $ConfigFile) { $ConfigFile = Join-Path $ProjectRoot '.local-native\odoo.conf' }
if (-not (Test-Path $ConfigFile)) { throw "Odoo configuration file not found: $ConfigFile" }

Write-Step "Reading the live configuration from $ConfigFile"
$conf = @{}
foreach ($line in Get-Content -LiteralPath $ConfigFile) {
    if ($line -match '^\s*([A-Za-z0-9_]+)\s*=\s*(.*?)\s*$') { $conf[$Matches[1]] = $Matches[2] }
}
function Conf { param([string]$Key, $Default = $null) if ($conf.ContainsKey($Key) -and $conf[$Key]) { $conf[$Key] } else { $Default } }

$dbName = Conf 'db_name'
$dbHost = Conf 'db_host' '127.0.0.1'
$dbPort = Conf 'db_port' '5432'
$dbUser = Conf 'db_user'
$dbPass = Conf 'db_password'
$dataDir = Conf 'data_dir' (Join-Path $ProjectRoot '.local-native\odoo-data')
if (-not $dbName) { throw 'db_name is not set in the Odoo configuration file.' }
if (-not $dbUser) { throw 'db_user is not set in the Odoo configuration file.' }

$filestore = Join-Path $dataDir ("filestore\" + $dbName)
$pgDump = Join-Path $PgBin 'pg_dump.exe'
$psql   = Join-Path $PgBin 'psql.exe'
foreach ($exe in @($pgDump, $psql)) { if (-not (Test-Path $exe)) { throw "PostgreSQL client not found: $exe" } }

Write-Ok "database $dbName at ${dbHost}:${dbPort} as $dbUser"
Write-Ok "data directory $dataDir"

# ------------------------------------------------------------- destination --
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$dest  = Join-Path $BackupRoot ("{0}_{1}" -f $Label, $stamp)
if ($dest.StartsWith($ProjectRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "The backup directory must be outside the project directory. Got: $dest"
}
Write-Step "Creating $dest"
foreach ($sub in @('database', 'filestore', 'source', 'configuration', 'documentation')) {
    New-Item -ItemType Directory -Force -Path (Join-Path $dest $sub) | Out-Null
}

$manifest = [ordered]@{
    label             = $Label
    created_utc       = (Get-Date).ToUniversalTime().ToString('o')
    machine           = $env:COMPUTERNAME
    project_root      = $ProjectRoot
    backup_directory  = $dest
    database          = [ordered]@{ name = $dbName; host = $dbHost; port = $dbPort; user = $dbUser }
    artifacts         = @()
    checksums         = [ordered]@{}
    verification      = [ordered]@{}
}

function Add-Checksum {
    param([string]$Path, [string]$Key)
    $hash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    $manifest.checksums[$Key] = $hash
    return $hash
}

# ------------------------------------------------------------- environment --
Write-Step 'Recording environment details'
$savedPassword = $env:PGPASSWORD
$env:PGPASSWORD = $dbPass
try {
    $pgVersion = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d postgres -Atc 'show server_version'
    if ($LASTEXITCODE -ne 0) { throw "Cannot connect to PostgreSQL at ${dbHost}:${dbPort}." }

    $modulesJson = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $dbName -Atc @"
select coalesce(json_agg(json_build_object('name', name, 'state', state, 'version', latest_version) order by name)::text, '[]')
from ir_module_module where state in ('installed','to upgrade','to remove')
"@
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read the installed module list.' }

    $countsJson = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $dbName -Atc @"
select json_build_object(
  'res_users', (select count(*) from res_users),
  'res_partner', (select count(*) from res_partner),
  'ir_attachment', (select count(*) from ir_attachment),
  'ir_model', (select count(*) from ir_model),
  'icon_tables', (select count(*) from information_schema.tables where table_schema='public' and table_name like 'icon%')
)::text
"@
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read the record counts.' }

    $tableCountsJson = & $psql -w -h $dbHost -p $dbPort -U $dbUser -d $dbName -Atc @"
select coalesce(json_object_agg(t, c)::text, '{}') from (
  select c.relname as t, c.reltuples::bigint as c
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind = 'r' and c.relname like 'icon%'
) s
"@

    Set-Content -LiteralPath (Join-Path $dest 'documentation\installed_modules.json') -Value $modulesJson -Encoding utf8
    Write-Ok "PostgreSQL $pgVersion, $((ConvertFrom-Json $modulesJson).Count) modules recorded"

    $odooVersion = 'unknown'
    $odooHome = Get-ChildItem 'C:\Program Files' -Directory -Filter 'Odoo*' -ErrorAction SilentlyContinue |
                Sort-Object Name -Descending | Select-Object -First 1
    if ($odooHome) { $odooVersion = $odooHome.Name }

    $envDetails = @"
# iCON Store - environment details

Captured: $((Get-Date).ToString('u'))
Machine: $env:COMPUTERNAME
Windows: $((Get-CimInstance Win32_OperatingSystem).Caption)

## Odoo
Installation: $(if ($odooHome) { $odooHome.FullName } else { 'not found under C:\Program Files' })
Version directory: $odooVersion
Configuration file: $ConfigFile
HTTP port: $(Conf 'http_port' '8069')
Data directory: $dataDir
Filestore: $filestore
Addons path: $(Conf 'addons_path')

## PostgreSQL
Client: $PgBin
Server version: $pgVersion
Host: $dbHost
Port: $dbPort
Database: $dbName
User: $dbUser
Cluster data directory: $(Join-Path $ProjectRoot '.local-native\pgdata')

Passwords are NOT recorded here. They live in the project configuration file and in
.local-native\db-password, both of which are copied into the configuration\ directory
of this backup. Protect that directory.

## Project
Project root: $ProjectRoot
Custom addons: $(Join-Path $ProjectRoot 'addons\icon_mobile')
Flutter application: $(Join-Path $ProjectRoot 'mobile\icon_app')
Startup script: $(Join-Path $ProjectRoot 'Start-IconNative.ps1')

## Record counts at backup time
$countsJson

## iCON table row estimates at backup time
$tableCountsJson
"@
    Set-Content -LiteralPath (Join-Path $dest 'documentation\environment_details.md') -Value $envDetails -Encoding utf8
    $manifest.environment = [ordered]@{
        postgresql_server = $pgVersion
        odoo_installation = $(if ($odooHome) { $odooHome.FullName } else { '' })
        http_port         = (Conf 'http_port' '8069')
        data_dir          = $dataDir
        record_counts     = (ConvertFrom-Json $countsJson)
    }

    # ------------------------------------------------------------- database --
    Write-Step "Dumping the database $dbName"
    $dumpFile = Join-Path $dest ("database\{0}.dump" -f $dbName)
    & $pgDump -w -h $dbHost -p $dbPort -U $dbUser -d $dbName -Fc -Z 6 -f $dumpFile
    if ($LASTEXITCODE -ne 0) { throw 'pg_dump failed. The backup is NOT usable.' }
    $dumpSize = (Get-Item $dumpFile).Length
    if ($dumpSize -lt 1024) { throw "The database dump is suspiciously small ($dumpSize bytes)." }
    $hash = Add-Checksum -Path $dumpFile -Key 'database.dump'
    $manifest.artifacts += [ordered]@{ kind = 'database'; path = "database\$dbName.dump"; bytes = $dumpSize }
    Write-Ok ("{0} ({1:N1} MB) sha256 {2}" -f (Split-Path $dumpFile -Leaf), ($dumpSize / 1MB), $hash.Substring(0, 16))

    Write-Step 'Verifying that the dump is readable'
    $listing = & (Join-Path $PgBin 'pg_restore.exe') -l $dumpFile
    if ($LASTEXITCODE -ne 0) { throw 'pg_restore cannot read the dump. The backup is NOT usable.' }
    $entries = ($listing | Where-Object { $_ -notmatch '^;' }).Count
    if ($entries -lt 100) { throw "The dump contains only $entries entries. The backup is NOT usable." }
    $manifest.verification['dump_readable'] = $true
    $manifest.verification['dump_toc_entries'] = $entries
    Write-Ok "$entries table-of-contents entries"
}
finally {
    $env:PGPASSWORD = $savedPassword
}

# -------------------------------------------------------------- filestore --
Write-Step 'Copying the Odoo filestore'
if (Test-Path $filestore) {
    $fsDest = Join-Path $dest ("filestore\" + $dbName)
    robocopy $filestore $fsDest /E /R:2 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Copying the filestore failed (robocopy exit $LASTEXITCODE)." }
    $srcStat = Get-ChildItem $filestore -Recurse -File | Measure-Object -Property Length -Sum
    $dstStat = Get-ChildItem $fsDest    -Recurse -File | Measure-Object -Property Length -Sum
    if ($srcStat.Count -ne $dstStat.Count) {
        throw "Filestore copy incomplete: $($srcStat.Count) source files, $($dstStat.Count) copied."
    }
    $manifest.artifacts += [ordered]@{ kind = 'filestore'; path = "filestore\$dbName"; files = $dstStat.Count; bytes = $dstStat.Sum }
    $manifest.verification['filestore_files'] = $dstStat.Count
    $manifest.verification['filestore_complete'] = $true
    Write-Ok ("{0} files, {1:N1} MB" -f $dstStat.Count, ($dstStat.Sum / 1MB))
}
else {
    Write-Warn "No filestore directory at $filestore"
    $manifest.verification['filestore_complete'] = $false
}

# ----------------------------------------------------------------- source --
function Copy-Source {
    param([string]$From, [string]$To, [string[]]$ExcludeDirs = @())
    if (-not (Test-Path $From)) { Write-Warn "missing: $From"; return $null }
    $args = @($From, $To, '/E', '/R:2', '/W:1', '/NFL', '/NDL', '/NJH', '/NJS', '/NP')
    if ($ExcludeDirs.Count) { $args += '/XD'; $args += $ExcludeDirs }
    robocopy @args | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Copying $From failed (robocopy exit $LASTEXITCODE)." }
    $stat = Get-ChildItem $To -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum
    Write-Ok ("{0} -> {1} files, {2:N1} MB" -f (Split-Path $From -Leaf), $stat.Count, ($stat.Sum / 1MB))
    return $stat
}

Write-Step 'Copying the custom Odoo addons'
$s = Copy-Source -From (Join-Path $ProjectRoot 'addons') `
                 -To   (Join-Path $dest 'source\odoo_custom_addons') `
                 -ExcludeDirs @('__pycache__')
if ($s) { $manifest.artifacts += [ordered]@{ kind = 'addons'; path = 'source\odoo_custom_addons'; files = $s.Count; bytes = $s.Sum } }

Write-Step 'Copying the Flutter source (build caches excluded)'
$s = Copy-Source -From (Join-Path $ProjectRoot 'mobile') `
                 -To   (Join-Path $dest 'source\flutter') `
                 -ExcludeDirs @('build', '.dart_tool', '.gradle', '.cxx', 'ephemeral', 'Pods', '__pycache__')
if ($s) { $manifest.artifacts += [ordered]@{ kind = 'flutter'; path = 'source\flutter'; files = $s.Count; bytes = $s.Sum } }

Write-Step 'Copying the project files'
$projectFiles = Join-Path $dest 'source\project_files'
New-Item -ItemType Directory -Force -Path $projectFiles | Out-Null
foreach ($name in @('Start-IconNative.ps1', '.gitignore', 'iCON_Mobile_Store_Developer_Guide.md')) {
    $src = Join-Path $ProjectRoot $name
    if (Test-Path $src) { Copy-Item -LiteralPath $src -Destination $projectFiles -Force }
}
foreach ($dir in @('ops', 'docs', '.vscode')) {
    $src = Join-Path $ProjectRoot $dir
    if (Test-Path $src) { Copy-Item -LiteralPath $src -Destination $projectFiles -Recurse -Force }
}
Write-Ok 'project files copied'

# ---------------------------------------------------------- configuration --
Write-Step 'Copying the configuration and secrets (protect this directory)'
$cfgDest = Join-Path $dest 'configuration'
Copy-Item -LiteralPath $ConfigFile -Destination (Join-Path $cfgDest 'odoo.conf') -Force
foreach ($name in @('db-password')) {
    $src = Join-Path $ProjectRoot ".local-native\$name"
    if (Test-Path $src) { Copy-Item -LiteralPath $src -Destination $cfgDest -Force }
}
$pgConfDir = Join-Path $ProjectRoot '.local-native\pgdata'
foreach ($name in @('postgresql.conf', 'pg_hba.conf')) {
    $src = Join-Path $pgConfDir $name
    if (Test-Path $src) { Copy-Item -LiteralPath $src -Destination $cfgDest -Force }
}
# Restrict the configuration directory to the current user and administrators.
try {
    icacls $cfgDest /inheritance:r /grant:r "$($env:USERNAME):(OI)(CI)F" "Administrators:(OI)(CI)F" | Out-Null
    Write-Ok 'configuration directory restricted to the current user'
}
catch { Write-Warn "Could not restrict the configuration directory: $($_.Exception.Message)" }

# ------------------------------------------------------------------- git --
Write-Step 'Recording the Git checkpoint'
Push-Location $ProjectRoot
# Git writes warnings (such as line-ending notices) to stderr. Under 'Stop' PowerShell
# treats those as failures and abandons a backup that has already been made.
$savedPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    $gitAvailable = $null -ne (Get-Command git -ErrorAction SilentlyContinue)
    if ($gitAvailable) {
        $branch = (git rev-parse --abbrev-ref HEAD) 2>$null
        $commit = (git rev-parse HEAD) 2>$null
        $dirty  = (git -c core.safecrlf=false status --porcelain) 2>$null
        $manifest.git = [ordered]@{
            branch            = "$branch"
            commit            = "$commit"
            uncommitted_files = @($dirty).Where({ $_ }).Count
        }
        git -c core.safecrlf=false status --porcelain 2>$null | Set-Content -LiteralPath (Join-Path $dest 'documentation\git_status.txt') -Encoding utf8
        git log --oneline -20 | Set-Content -LiteralPath (Join-Path $dest 'documentation\git_log.txt') -Encoding utf8
        # Preserve uncommitted work as a patch, so nothing can be lost.
        git -c core.safecrlf=false diff HEAD 2>$null | Set-Content -LiteralPath (Join-Path $dest 'source\uncommitted_changes.patch') -Encoding utf8
        Write-Ok "branch $branch at $($commit.Substring(0,8)), $(@($dirty).Where({$_}).Count) uncommitted files"
    }
    else { Write-Warn 'git is not available; skipping the Git checkpoint record' }
}
finally { Pop-Location; $ErrorActionPreference = $savedPreference }

# -------------------------------------------------------------- manifest --
Write-Step 'Writing the manifest'
$totalBytes = 0
foreach ($a in $manifest.artifacts) { if ($a.Contains('bytes') -and $a['bytes']) { $totalBytes += [int64]$a['bytes'] } }
$manifest.total_bytes = $totalBytes
$manifestPath = Join-Path $dest 'documentation\backup_manifest.json'
$manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8
Write-Ok ("total {0:N1} MB" -f ($totalBytes / 1MB))

Write-Host ''
Write-Host 'Backup complete.' -ForegroundColor Green
Write-Host "  Directory: $dest"
Write-Host "  Database:  database\$dbName.dump"
Write-Host "  Manifest:  documentation\backup_manifest.json"
Write-Host ''
Write-Host 'Next: verify it by restoring into an isolated test database:' -ForegroundColor Yellow
Write-Host "  .\ops\Verify-IconBackup.ps1 -BackupDirectory '$dest'"
