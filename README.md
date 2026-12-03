# WinState Verify

A standalone, read-only diagnostic utility for identifying orphaned AppX user registrations in the Windows StateRepository database.

## Background

This utility was developed with AI assistance while investigating Windows laptops that experienced delays of up to three minutes after startup before attempting to connect to wireless networks.

Investigation identified significant accumulations of orphaned AppX user registrations on affected devices, particularly in environments where inactive Windows user profiles are regularly removed.

Testing demonstrated that several Windows profile removal methods can leave AppX registrations behind.

Significant improvements in wireless connection times were observed following corrective cleanup. However, a direct causal relationship has not been conclusively established.

## What Does This Utility Do?

WinState Verify examines the Windows StateRepository database and compares registered user SIDs against existing Windows profiles and loaded registry hives.

It reports:

- Protected profile and loaded registry hive SIDs
- Total StateRepository database users
- Eligible orphaned users
- Orphaned user SIDs
- Orphaned PackageUser records
- Orphaned ApplicationUser records
- Orphaned PackageFamilyUser records
- Orphaned PrimaryTileUser records
- Database integrity
- Foreign key violations

## Safety

This is a diagnostic utility only.

- Does not remove user profiles.
- Does not remove AppX registrations.
- Does not modify the live StateRepository database.
- Does not stop Windows services.
- Does not change file permissions.
- Does not require a reboot.
- Does not require BitLocker recovery keys.

The utility opens the live database in read-only mode, creates a temporary SQLite snapshot and performs its analysis against that snapshot.

The temporary snapshot is removed when verification finishes.

## Requirements

- Windows with a compatible StateRepository database
- Windows PowerShell
- Local administrator privileges
- All three utility files located in the same folder

## Included Files

| File | Purpose |
| --- | --- |
| Verify.cmd | Launches the verification utility |
| WinState-Verify.ps1 | PowerShell diagnostic script |
| sqlite3.exe | SQLite command-line utility |

## How to Run

1. Click the green Code button on this repository.
2. Select Download ZIP.
3. Extract the ZIP to a local folder.
4. Right-click Verify.cmd.
5. Select Run as administrator.
6. Wait for verification to complete.

Results will be displayed in the command window.

A uniquely named Verify folder will also be created alongside the scripts, containing a Verification.txt report.

## Example Output

The following is illustrative output:

```text
Opening live database read-only; obtaining SQLite online backup.
Protected profile/loaded hive SIDs: 12
Database users: 13
Eligible orphaned users: 2
Orphaned PackageUser rows: 5
Orphaned ApplicationUser rows: 0
Orphaned PackageFamilyUser rows: 279
Orphaned PrimaryTileUser rows: 15
Integrity: ok
Foreign key violations: 1300
Verification completed; no cleanup attempted.
Exit code: 0
```

Actual results will vary between devices.

## Understanding the Results

Eligible orphaned users are ordinary local, domain or Entra user SIDs registered in the StateRepository database that are not associated with an existing ProfileList entry or loaded registry hive.

Certain built-in account identities are excluded.

A successful verification does not necessarily mean that no orphaned registrations exist.

An exit code of 0 indicates that the verification completed successfully. An exit code of 1 indicates that verification failed.

Foreign key violations are reported for diagnostic purposes and should not, by themselves, be interpreted as proof of database corruption.

## Limitations

- This is not an official Microsoft utility.
- This utility does not repair or clean the database.
- Compatibility with every Windows version has not been established.
- Database access or snapshot creation may fail on some devices.
- The four reported AppX tables do not represent every possible dependent database record.
- Orphaned registrations alone do not establish the cause of a performance problem.

## Privacy

Verification reports may contain user security identifiers (SIDs).

Remove or redact identifying information before sharing reports publicly.

The utility does not transmit diagnostic results over the internet.

## Feedback

Feedback from other IT administrators is welcome, particularly those managing:

- Microsoft Intune environments
- Shared Windows devices
- Educational environments
- Automated user profile removal
- Large Windows device fleets

Please use the GitHub Issues section to report findings, compatibility issues or suggestions.

Do not include sensitive organizational information or unredacted user SIDs.

## SQLite

The included SQLite command-line utility is provided by the SQLite project.

Official website: https://www.sqlite.org/

## Disclaimer

This utility is provided as-is for diagnostic and investigative purposes. Administrators should review the source code and validate compatibility within their own environments before use.
