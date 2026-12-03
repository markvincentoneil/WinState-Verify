# Read-only online verification. No service stops or ACL changes.
$ErrorActionPreference = 'Stop'
$run = Join-Path $PSScriptRoot ('Verify-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$report = Join-Path $run 'Verification.txt'
function Log($s) { Write-Host $s; Add-Content -LiteralPath $report -Value $s }
function Profiles {
    @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' | ForEach-Object { $_.PSChildName -replace '\.bak$','' }) + @(Get-ChildItem Registry::HKEY_USERS | ForEach-Object { $_.PSChildName -replace '_Classes$','' }) | Sort-Object -Unique
}
function Sql([string]$query) {
    $r = @(& $sqlite -readonly -batch -bail -noheader $snapshot $query 2>&1)
    if ($LASTEXITCODE -ne 0) { throw ($r -join "`n") }
    $r
}
$code = 1
$snapshot = Join-Path ([IO.Path]::GetTempPath()) ('WinState-Verify-' + [guid]::NewGuid().ToString('N') + '.db')
try {
    $sqlite = Join-Path $PSScriptRoot 'sqlite3.exe'
    if (!(Test-Path -LiteralPath $sqlite)) { throw 'sqlite3.exe must be beside Verify.cmd' }
    $db = Join-Path $env:ProgramData 'Microsoft\Windows\AppRepository\StateRepository-Machine.srd'
    $before = @(Profiles)
    if (!($before | Where-Object { $_ -match '^S-1-(5-21|12-1)-' })) { throw 'No ordinary profiles detected' }
    Log 'Opening live database read-only; obtaining SQLite online backup.'
    $dest = $snapshot.Replace('\','/')
    if ($dest.Contains('"')) { throw 'Unsupported temporary path' }
    $result = @(& $sqlite -readonly -batch -bail -cmd '.timeout 5000' $db ".backup `"$dest`"" 2>&1)
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $snapshot)) { throw ('Snapshot failed: ' + ($result -join ' ')) }
    $after = @(Profiles)
    if (Compare-Object $before $after) { throw 'Profiles changed during snapshot; rerun when logins are idle.' }
    $rows = @(Sql 'SELECT _UserID,typeof(UserSid),hex(UserSid) FROM [User];')
    $users = @(foreach ($row in $rows) {
        $p = $row -split '\|',3
        if ($p.Count -ne 3 -or $p[1] -ne 'blob' -or $p[2].Length % 2) { throw 'Unexpected SID format' }
        [byte[]]$bytes = @(for ($i=0;$i -lt $p[2].Length;$i+=2) { [Convert]::ToByte($p[2].Substring($i,2),16) })
        $sid = [Security.Principal.SecurityIdentifier]::new($bytes,0)
        if ($sid.BinaryLength -ne $bytes.Length) { throw 'Invalid SID length' }
        [pscustomobject]@{ Id=[long]$p[0]; Sid=$sid.Value }
    })
    $candidates = @($users | Where-Object { $_.Sid -match '^S-1-(5-21|12-1)-\d+-\d+-\d+-\d+$' -and $_.Sid -notin $before -and $_.Sid -notmatch '^S-1-5-21-.*-(500|501|502|503|504)$' })
    Log "Protected profile/loaded hive SIDs: $($before.Count)"
    Log "Database users: $($users.Count)"
    Log "Eligible orphaned users: $($candidates.Count)"
    foreach ($u in $candidates) { Log "Candidate: $($u.Sid)" }
    foreach ($table in 'PackageUser','ApplicationUser','PackageFamilyUser','PrimaryTileUser') {
        $n = 0
        if ($candidates.Count) { $ids = ($candidates.Id -join ','); $n = Sql "SELECT count(*) FROM [$table] WHERE [User] IN ($ids);" }
        Log "Orphaned $table rows: $n"
    }
    $integrity = @(Sql 'PRAGMA integrity_check;')
    Log "Integrity: $($integrity -join '; ')"
    if (($integrity -join '') -ne 'ok') { throw 'Integrity check failed' }
    Log "Foreign key violations: $(Sql 'SELECT count(*) FROM pragma_foreign_key_check;')"
    Log 'Verification completed; no cleanup attempted.'
    $code = 0
} catch { Log "ERROR: $_"; Log 'No cleanup attempted. If access is denied or snapshot fails, use offline diagnostics instead.' }
finally { foreach ($suffix in '', '-wal','-shm','-journal') { $p = $snapshot + $suffix; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue } }; Log "Exit code: $code"; Write-Host "Report: $report" }
exit $code
