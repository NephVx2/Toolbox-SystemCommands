# ==============================================================================
# Commands.psd1 - command catalog for Toolbox-SystemCommands.ps1 (schema 2)
# ==============================================================================
# PowerShell data file (restricted language: literals only, no code is executed
# when it is loaded). Must sit in the same folder as Toolbox-SystemCommands.ps1.
#
# Each command is a hashtable with these keys:
#   Id        Stable identifier (lowercase letters, digits, hyphens; unique). NEVER
#             change it once published: favorites are stored by Id. Optional for
#             personal catalogs (derived from the Label when missing).
#   Label     Text of the button. May be renamed freely; put the previous text in
#             OldLabels = @('old text') so saved favorites keep working.
#   Risk      ReadOnly    reads or reports only
#             Maintenance standard repair/maintenance action (no setting changed)
#             Modify      changes a setting or system state        -> Confirm required
#             Disruptive  interrupts the network/session, needs a reboot, or is
#                         irreversible                              -> Confirm required
#   Confirm   $true = Yes/No dialog before launching. Missing = $true (fail-safe).
#   Cmd       A native command line, cmd.exe syntax (sfc, dism, ipconfig...).
#             Do not use double quotes; use %SystemDrive% instead of C:.
#   Script    PowerShell source (Windows PowerShell 5.1 syntax: no ternary, no ??,
#             no && or ||). Stored as readable text in a single-quoted here-string;
#             the toolbox encodes it at launch, so no cmd.exe escaping is needed.
#             Exactly one of Cmd / Script per command.
#   Desc      Short description (shown in the bottom panel). Double-quoted: escape
#             a literal $ as `$ and a literal " as `".
#   Help      Optional long explanation (the ? button). Same quoting rules.
#
# Scripts run in a separate console as administrator. $env:TOOLBOX_REPORTS points
# to the Maintenance_Reports folder chosen by the toolbox.
# ==============================================================================
@{
    SchemaVersion  = 2
    CatalogVersion = '2.7.2'
    Categories = @(
        @{
            Name = 'System integrity'
            Commands = @(
                @{ Id      = 'sys-sfc-scannow'
                   Label   = "SFC /scannow"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'sfc /scannow'
                   Desc    = "Checks the integrity of all protected system files and automatically replaces corrupted versions with a clean copy (local cache). Duration: 10-20 min." }

                @{ Id      = 'sys-sfc-verifyonly'
                   Label   = "SFC /verifyonly"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'sfc /verifyonly'
                   Desc    = "Same check as /scannow but without fixing anything: faster, useful just to diagnose before acting." }

                @{ Id      = 'sys-dism-checkhealth'
                   Label   = "DISM CheckHealth"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /CheckHealth'
                   Desc    = "Quick check (a few seconds) that indicates whether the Windows image (the component store) is flagged as corrupted, without a deep scan." }

                @{ Id      = 'sys-dism-scanhealth'
                   Label   = "DISM ScanHealth"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /ScanHealth'
                   Desc    = "Deep scan of the Windows component store (WinSxS) to detect corruption. Longer than CheckHealth (5-10 min), but more reliable." }

                @{ Id      = 'sys-dism-restorehealth'
                   Label   = "DISM RestoreHealth"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /RestoreHealth'
                   Desc    = "Repairs the component store by downloading clean files via Windows Update. Run this if ScanHealth reports corruption. Requires an internet connection." }

                @{ Id      = 'sys-dism-startcomponentcleanup'
                   Label   = "DISM StartComponentCleanup"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /StartComponentCleanup'
                   Desc    = "Purges old component versions (superseded updates, etc.) from WinSxS to free up disk space. Safe, does not touch active components." }

                @{ Id      = 'sys-repair-windowsimage-restorehealth-ps'
                   Label   = "Repair-WindowsImage RestoreHealth (PS)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
Repair-WindowsImage -Online -RestoreHealth
'@
                   Desc    = "Native PowerShell equivalent of DISM RestoreHealth. Same result, just a different command if you'd rather stay in a PowerShell context." }

                @{ Id      = 'sys-full-integrity-pack-chkdsk-dism-sfc'
                   Label   = "Full Integrity Pack (CHKDSK+DISM+SFC)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Write-Host
Write-Host
Write-Host '=== CHKDSK system drive /scan ===' -ForegroundColor Cyan
chkdsk $env:SystemDrive /scan
Write-Host
Write-Host
Write-Host '=== DISM CheckHealth ===' -ForegroundColor Cyan
DISM /Online /Cleanup-Image /CheckHealth
Write-Host
Write-Host
Write-Host '=== DISM ScanHealth ===' -ForegroundColor Cyan
DISM /Online /Cleanup-Image /ScanHealth
Write-Host
Write-Host
Write-Host '=== SFC /verifyonly ===' -ForegroundColor Cyan
sfc /verifyonly
Write-Host
Write-Host
Write-Host 'If CHKDSK, DISM, or SFC reported an anomaly above: run DISM RestoreHealth (separate command in the catalog) if the component store is corrupted, then SFC /scannow to repair system files.' -ForegroundColor Yellow
'@
                   Desc    = "Chains 4 purely diagnostic checks, with no automatic repair: CHKDSK system drive /scan, DISM CheckHealth, DISM ScanHealth, then SFC /verifyonly (checks system file integrity WITHOUT modifying them, unlike /scannow). If an anomaly is reported by any of the 4 steps, a final yellow message reminds you what to do next (DISM RestoreHealth then SFC /scannow, to be run manually via the catalog's separate commands). Each step is announced by a native cyan header (-ForegroundColor Cyan), preceded by 2 blank lines. Duration: 10-20 min depending on the machine."
                   Help    = "This pack is deliberately 100% diagnostic - none of the 4 steps modifies anything on the system, including SFC, which runs here in /verifyonly (verification) rather than /scannow (repair).`n`nWhy /verifyonly instead of /scannow: SFC /scannow draws on the Windows component store (WinSxS) to replace corrupted system files - if that store is itself corrupted (which DISM ScanHealth can detect just before), an automatic repair would risk pulling from an unreliable source, with no visible error. By staying in /verifyonly, this risk structurally no longer exists: nothing is ever automatically repaired by this pack, only diagnosed. The actual repair (DISM RestoreHealth then SFC /scannow) remains a human decision, made by reading the results shown above and running the corresponding commands separately.`n`nCHKDSK, DISM, and SFC are all three native Windows tools here (chkdsk.exe, dism.exe, sfc.exe) invoked directly - PowerShell only serves as a lightweight wrapper for display (native cyan console headers, -ForegroundColor Cyan, and 2 blank separator lines between each step for readability in the long CHKDSK/DISM/SFC scrolling output). Native cyan is enough here: the rendering depends on the Windows Terminal theme in use, and does not need a dedicated ANSI code on machines where that theme already offers good contrast." }

                @{ Id      = 'sys-existing-restore-points'
                   Label   = "Existing restore points"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try {
    $points = @(Get-ComputerRestorePoint -ErrorAction Stop)
    if ($points.Count -eq 0) {
        Write-Host 'No restore point found (System Protection may be disabled on the system drive, or no point has been created yet).' -ForegroundColor Yellow
    } else {
        # CreationTime is a WMI date string (yyyymmddHHMMSS.ffffff+offset): show it as a local date.
        $created = @{ Name = 'CreationTime'; Expression = {
            if ([string]$_.CreationTime -match '^(\d{14})\.\d{6}([+-])(\d{3})$') {
                $minutes = [int]$Matches[3]
                if ($Matches[2] -eq '+') { $minutes = -$minutes }
                $utc = [datetime]::ParseExact($Matches[1], 'yyyyMMddHHmmss', [cultureinfo]::InvariantCulture).AddMinutes($minutes)
                [datetime]::SpecifyKind($utc, 'Utc').ToLocalTime().ToString('yyyy-MM-dd HH:mm')
            } else { $_.CreationTime }
        } }
        $points | Select-Object SequenceNumber,Description,$created,RestorePointType | Format-Table -AutoSize
    }
} catch {
    Write-Host ('Unable to read the restore points: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Lists the available system restore points. Useful to check before running a risky operation (CHKDSK /f, DISM RestoreHealth, Reset Winsock/TCP-IP...) to know whether a rollback is possible. Shows a clear message if System Protection is disabled on the system drive, instead of a blocking error." }

                @{ Id      = 'sys-create-a-restore-point'
                   Label   = "Create a restore point"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
try {
    $before = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Sort-Object SequenceNumber -Descending | Select-Object -First 1)
    $lastBefore = 0
    if ($before.Count -gt 0) { $lastBefore = [int]$before[0].SequenceNumber }
    Checkpoint-Computer -Description 'Toolbox_manual' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue
    $after = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Sort-Object SequenceNumber -Descending | Select-Object -First 1)
    $lastAfter = 0
    if ($after.Count -gt 0) { $lastAfter = [int]$after[0].SequenceNumber }
    if ($lastAfter -gt $lastBefore) {
        Write-Host ('Restore point created (sequence number ' + $lastAfter + ').') -ForegroundColor Green
    } else {
        Write-Host 'No new restore point was created: Windows allows one every 24 hours, or System Protection is disabled. Check with "Existing restore points".' -ForegroundColor Yellow
    }
} catch {
    Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Creates a restore point before a risky operation. Non-destructive, no confirmation needed. Note: Windows natively limits creation to one point every 24h (SystemRestorePointCreationFrequency) - a repeated call within that window is ignored by Windows itself. The command now checks whether a new point really appeared and tells you when Windows skipped it." }

                @{ Id      = 'sys-trustedinstaller-service-state'
                   Label   = "TrustedInstaller service state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$svc = Get-Service TrustedInstaller
Write-Host ('Current status: ' + $svc.Status + ' - Startup type: ' + $svc.StartType) -ForegroundColor Cyan
if ($svc.StartType -eq 'Manual' -and $svc.Status -eq 'Stopped') { Write-Host 'Normal state: this service only starts on demand (SFC, DISM, Windows Update) then stops automatically once the task is finished - staying on Stopped outside of these operations is expected behavior, not an anomaly.' -ForegroundColor Green } elseif ($svc.StartType -eq 'Disabled') { Write-Host 'ANOMALY: this service is disabled - SFC, DISM, and Windows Update will fail as long as this service stays disabled.' -ForegroundColor Red } else { Write-Host 'State to check case by case (see the ? button for details on possible states).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks the state of the TrustedInstaller service (Windows Modules Installer), which SFC, DISM, and Windows Update depend on to modify protected system files. Clearly flags whether the observed state (Stopped/Manual) is normal or an anomaly (disabled service), instead of leaving you to guess - a good first check when the Integrity Pack or an update fails unexpectedly."
                   Help    = "The TrustedInstaller service (displayed name 'Windows Modules Installer') is responsible for installing, modifying, and removing protected Windows components, as well as applying system updates - it actually holds write access to the most sensitive system files, beyond even a classic local Administrator account.`n`nIts normal startup type is 'Manual' (on demand), not 'Automatic': it does not run permanently, only for the duration of an SFC, DISM, or Windows Update operation, then stops on its own once the task is finished. A 'Stopped' status at rest is therefore perfectly normal and does not mean there's a problem - it is, on the contrary, the expected state most of the time.`n`nWhat IS abnormal: a startup type set to 'Disabled'. In that case, SFC /scannow, DISM RestoreHealth, and Windows update installation will systematically fail with unclear errors, with no obvious link to this service on the surface. If an Integrity Pack or an update fails unexpectedly, checking this state first is a useful reflex before digging further." }

                @{ Id      = 'sys-filtered-cbs-log-sfc-repairs'
                   Label   = "Filtered CBS.log (SFC repairs)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$path = Join-Path $env:windir 'Logs\CBS\CBS.log'
if (Test-Path $path) { $lines = Select-String -Path $path -Pattern '\[SR\]' -ErrorAction SilentlyContinue; if ($lines) { $lines | Select-Object -Last 30 | ForEach-Object { Write-Host $_.Line } } else { Write-Host 'No [SR] line found in CBS.log (no recent SFC repair recorded).' -ForegroundColor Green } } else { Write-Host 'CBS.log file not found.' -ForegroundColor Yellow }
'@
                   Desc    = "Filters the CBS.log (Component-Based Servicing) log for lines marked [SR] (Servicing Repair), which detail precisely which files SFC repaired or tried to repair during its last run - finer-grained information than the simple overall result shown by 'SFC /scannow'. Shows the last 30 matching lines."
                   Help    = "CBS.log is the complete log of all Windows component maintenance operations (SFC, DISM, update installation...) - a file that keeps growing and can quickly reach several dozen MB, mixing in thousands of lines unrelated to SFC. The [SR] (Servicing Repair) marker specifically isolates the lines written by the repair subsystem used by SFC, letting you see precisely which file was identified as corrupted and whether its replacement succeeded or failed - information that 'SFC /scannow' only summarizes as an overall count (X corrupted files found/repaired).`n`nRun this right after an 'SFC /scannow' or 'SFC /verifyonly' for the full detail, instead of manually opening the file (often large) in a text editor. If no [SR] line is found, it's either that no SFC has ever been run on this machine, or that no corruption was ever detected during previous runs." }

            )
        }
        @{
            Name = 'Disk'
            Commands = @(
                @{ Id      = 'disk-chkdsk-system-drive-read-only'
                   Label   = "CHKDSK system drive (read-only)"
                   OldLabels = @("CHKDSK C: (read-only)")
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'chkdsk %SystemDrive%'
                   Desc    = "Scans the system drive's file system WITHOUT fixing anything and without dismounting the volume. Safe, runs immediately."
                   Help    = "Uses the historical CHKDSK engine (present since the earliest days of Windows NT): checks the file system's basic structure - file records (MFT), folder indexes, security descriptors - in three classic stages. Without /f or /scan, no correction is ever written, even if an error is detected: it's a pure diagnostic.`n`nDifference from 'CHKDSK system drive /scan' just below: this version does NOT use the newer 'online' verification engine (introduced with Windows 8), and does not integrate with the modern NTFS self-healing system. It's the simpler and faster of the two modes, but also the less thorough - think of it as a surface check, where /scan goes further with better tools." }

                @{ Id      = 'disk-chkdsk-system-drive-scan'
                   Label   = "CHKDSK system drive /scan"
                   OldLabels = @("CHKDSK C: /scan")
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'chkdsk %SystemDrive% /scan'
                   Desc    = "Online scan of the volume (the disk stays usable during the scan) that reports errors found, without fixing them or requiring a restart."
                   Help    = "Uses the 'online' verification engine introduced with Windows 8/Server 2012 - the same engine Windows automatically uses in the background to periodically monitor NTFS volume health. More thorough and more modern than classic CHKDSK, it integrates with the NTFS self-healing system.`n`nDifference from 'CHKDSK system drive (read-only)' just above: /scan is the recommended mode today for a serious diagnostic without fixing - more thorough than basic CHKDSK, without the drawbacks of /f /r (no dismounting, no restart needed).`n`nWhat /scan does extra: if corruptions are detected, they are logged to an internal list to be fixed later, rather than lost or immediately requiring a full CHKDSK. The logical next step if a problem is detected would be 'chkdsk <drive> /spotfix' (not present in this catalog) - a targeted, quick fix of these specific items, which only requires a very brief volume dismount rather than the full, much longer scan+repair of 'CHKDSK system drive /f /r (on reboot)' already present in the catalog." }

                @{ Id      = 'disk-chkdsk-system-drive-f-r-on-reboot'
                   Label   = "CHKDSK system drive /f /r (on reboot)"
                   OldLabels = @("CHKDSK C: /f /r (on reboot)")
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'chkdsk %SystemDrive% /f /r'
                   Desc    = "WARNING: schedules a full check AND repair of the disk (including bad sectors) on the NEXT RESTART. The PC will restart in text mode and the operation can take 30 min to several hours depending on disk size."
                   Help    = "What this command exactly does: /f checks and fixes file system errors (corrupted entries, inconsistent file indexes); /r does everything /f does PLUS a physical scan of every disk sector to locate bad sectors and migrate the affected data. Since the system drive is currently in use by Windows itself, the operation cannot run live: it is scheduled via the registry (BootExecute) and triggers on the next restart, even before Windows loads.`n`nWhat this means in practice: the PC restarts in black-and-white text mode (no graphical interface), the screen shows a percentage progress per stage (4 to 5 stages depending on the file system), and the machine is UNUSABLE for the entire duration - no other use is possible in parallel. Duration varies widely: a few minutes on a small healthy SSD, several hours on a large disk with many sectors to check or errors to fix.`n`nIf you change your mind: right at the start of the restart, Windows shows a countdown of a few seconds with the option to press a key to cancel the scheduled operation - catch this specific window; once the scan has actually started, it's better to let it finish rather than forcing a shutdown (risk of worsening a corruption mid-repair)." }

                @{ Id      = 'disk-fsutil-dirty-query-system-drive'
                   Label   = "fsutil dirty query (system drive)"
                   OldLabels = @("fsutil dirty query C:")
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'fsutil dirty query %SystemDrive%'
                   Desc    = "Shows whether the system volume is marked 'dirty', meaning a CHKDSK is already scheduled for the next startup. Handy to check before re-running /f /r." }

                @{ Id      = 'disk-optimize-volume-retrim-ssd'
                   Label   = "Optimize-Volume ReTrim (SSD)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
$letter = $env:SystemDrive.TrimEnd(':')
Optimize-Volume -DriveLetter $letter -ReTrim -Verbose
'@
                   Desc    = "Sends the TRIM command to the SSD to inform it of free blocks to erase internally (maintains long-term performance). Suited to an SSD, not an HDD." }

                @{ Id      = 'disk-optimize-volume-defrag-hdd'
                   Label   = "Optimize-Volume Defrag (HDD)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
try { $letter = (Read-Host -Prompt 'Drive letter to defragment (e.g. D, without the colon)').Trim().TrimEnd(':'); $mediaType = (Get-Partition -DriveLetter $letter -ErrorAction Stop | Get-Disk | Get-PhysicalDisk).MediaType; if ($mediaType -eq 'HDD') { Write-Host ($letter + ' : detected as HDD, starting defragmentation...') -ForegroundColor Green; Optimize-Volume -DriveLetter $letter -Defrag -Verbose } else { Write-Host ($letter + ' : detected as ' + $mediaType + ' - defragmentation refused for safety. Only a confirmed HDD is accepted; use the ReTrim command instead if this is an SSD.') -ForegroundColor Red } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Asks for the drive letter to defragment, automatically checks its real media type (SSD/HDD/Unspecified) via Get-PhysicalDisk, and refuses to run defragmentation if it's not a confirmed HDD - protection against accidentally defragmenting an SSD, which provides no benefit and needlessly wears its write cycles. Duration varies with disk size and fragmentation level (from a few minutes to over an hour)."
                   Help    = "Media type detection goes through the Get-Partition -> Get-Disk -> Get-PhysicalDisk chain (standard association from Windows' Storage module), which reads the MediaType property of the actual physical disk behind the chosen drive letter.`n`nThree possible outcomes:`n- HDD: defragmentation runs normally.`n- SSD: refused, with a suggestion to use 'Optimize-Volume ReTrim (SSD)' instead.`n- Unspecified: also refused out of caution - this status sometimes appears on certain external/USB disks or configurations where Windows cannot determine the type with certainty; better to check manually (Disk Management, manufacturer specs) before forcing defragmentation in that case.`n`nIf the entered drive letter doesn't exist, a clear error message is shown instead of a crash." }

                @{ Id      = 'disk-smart-status-of-disks'
                   Label   = "SMART status of disks"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_DiskDrive | Select-Object Model,Status,Size | Format-Table -AutoSize
'@
                   Desc    = "Shows each physical disk's model, size, and SMART status ('OK' if healthy). A simple first alert for a drive nearing end of life. (Replaces wmic, removed by default since Windows 11 24H2)." }

                @{ Id      = 'disk-detailed-disk-status'
                   Label   = "Detailed disk status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-PhysicalDisk | Select-Object FriendlyName,MediaType,Size,HealthStatus,OperationalStatus | Format-Table -AutoSize
'@
                   Desc    = "Fuller view than the simple SMART status: media type (SSD/HDD auto-detected), size, and above all HealthStatus + OperationalStatus, which distinguish a degraded-but-functional disk from an outright failed one." }

                @{ Id      = 'disk-real-time-disk-latency'
                   Label   = "Real-time disk latency"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk | Where-Object { $_.Name -eq '_Total' } | Select-Object Name,AvgDisksecPerTransfer,AvgDiskQueueLength,PercentDiskTime | Format-List
'@
                   Desc    = "Instant measurement of disk performance under current load (not SMART health - see 'Detailed disk status' for that): AvgDisksecPerTransfer = average latency per operation (a healthy SSD is generally well under 0.005s), AvgDiskQueueLength = operations waiting (close to 0-1 = healthy), PercentDiskTime = % of time the disk is busy. Uses a WMI class (fixed English property names) instead of Get-Counter, whose counter paths are localized and would have failed on a French-language Windows machine." }

                @{ Id      = 'disk-check-active-trim-support'
                   Label   = "Check active TRIM support"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$output = @(fsutil behavior query DisableDeleteNotify)
$found = $false
foreach ($line in $output) {
    if ($line -match '(\S+) DisableDeleteNotify\s*=\s*(\d)') {
        $found = $true
        $fs = $Matches[1]
        $value = $Matches[2]
        $state = if ($value -eq '0') { 'TRIM active (Windows notifies the SSD of blocks to erase)' } else { 'TRIM DISABLED (not recommended on an SSD)' }
        Write-Host ($fs + ' : ' + $state)
    }
}
if (-not $found) {
    Write-Host 'The fsutil output could not be interpreted. Raw output:' -ForegroundColor Yellow
    $output | ForEach-Object { Write-Host $_ }
}
'@
                   Desc    = "Checks whether TRIM support is active at the system level (NTFS and ReFS separately): does Windows continuously notify the SSD of deleted data blocks to erase internally, an ongoing background behavior rather than a one-off pass like 'Optimize-Volume ReTrim (SSD)' just above. Translates the 0/1 values returned by fsutil, whose meaning is counter-intuitive (0 = active, 1 = disabled)."
                   Help    = "The fsutil parameter's name (DisableDeleteNotify) is misleading if you don't read the value carefully: a value of 0 means the disabling is NOT applied, so deletion notifications (TRIM) ARE sent normally to the SSD - and conversely, 1 means TRIM is actually disabled. This command directly translates the two into 'active'/'DISABLED' to avoid any confusion when reading.`n`nDifference from 'Optimize-Volume ReTrim (SSD)' just above in the catalog: ReTrim triggers a manual, one-off TRIM pass on a specific drive, the moment you run it. This command instead checks the ongoing system behavior: does Windows send these notifications continuously, as the machine is used normally (every file deletion), with no manual action. The two are complementary, not redundant: an active system TRIM makes manual ReTrim less necessary day-to-day, but a one-off ReTrim is still useful after an unusual operation (large deletion, disk image restore) even if system TRIM is active.`n`nOn a standard SSD, whether SATA or NVMe, TRIM should normally be active by default with no action needed - a DISABLED value here would be the sign of a prior manual change (or third-party software having disabled it), not standard Windows behavior needing a different fix." }

                @{ Id      = 'disk-disk-error-history-ids-7-11-51'
                   Label   = "Disk error history (IDs 7/11/51)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='disk'; Id=7,11,51} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,@{N='Type';E={switch($_.Id){7{'ID 7 - Bad sector detected'} 11{'ID 11 - Error reported by the disk controller'} 51{'ID 51 - Read or write error (page file or regular file)'} default{'ID ' + $_.Id}}}},Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No disk error (IDs 7/11/51) found in the System log (good sign).' -ForegroundColor Green } else { Write-Host ('Unable to read the event log: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Lists the last 10 low-level disk errors (IDs 7, 11, 51, source 'disk') logged in the System log: bad sectors, controller-reported errors, read/write failures. An early signal distinct from the overall SMART status ('SMART status of disks'): SMART can still show OK while these individual events are already piling up in the background. Shows a clear message if no error is found, instead of a blocking error."
                   Help    = "These three IDs are among the oldest and most reliable disk errors in Windows, present since the very first NT event logs, long before SMART was natively exposed by modern tools:`n`n- ID 7: the disk driver detected a bad sector during a read or write operation. An isolated event can happen even on a healthy disk (sector automatically reallocated by the disk itself, a transparent mechanism); repeated, closely-spaced occurrences indicate real physical degradation.`n`n- ID 11: the disk driver reported an error from the controller (generic I/O error) - a failing cable/connection, unstable power, or a SATA/NVMe controller issue depending on the case, not necessarily the disk itself at fault.`n`n- ID 51: a read or write error on a paging operation (swap file) or a regular file - can occur on a drive nearing end of life, but also occasionally during an abrupt shutdown mid-write, without systematically being a sign of a failing disk.`n`nNone of these events taken in isolation is automatically alarming - it's the FREQUENCY and RECURRENCE over several days or weeks that make up the real signal to watch, exactly like for 'Unexpected shutdown/restart history' in the Miscellaneous category. If in doubt, cross-reference with 'SMART status of disks' and 'Detailed disk status' (HealthStatus/OperationalStatus) for a fuller picture." }

            )
        }
        @{
            Name = 'Network'
            Commands = @(
                @{ Id      = 'net-flush-dns'
                   Label   = "Flush DNS"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'ipconfig /flushdns'
                   Desc    = "Clears the local DNS cache. Useful after changing DNS server (e.g. a DNS filtering service) or in case of incorrect/stale name resolution." }

                @{ Id      = 'net-show-full-ip-config'
                   Label   = "Show full IP config"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'ipconfig /all'
                   Desc    = "Shows detailed network configuration for every interface: IP addresses, gateway, DNS servers, MAC addresses, DHCP lease." }

                @{ Id      = 'net-reset-winsock'
                   Label   = "Reset Winsock"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'netsh winsock reset'
                   Desc    = "WARNING: resets the Winsock stack (network protocol catalog). Use in case of persistent connectivity issues. REQUIRES A RESTART to take effect."
                   Help    = "The Winsock catalog is the ordered list of 'service providers' (LSP - Layered Service Providers) Windows uses for every network connection: it's the layer just above the network card itself, before applications see the data. Some software (VPNs, some antivirus with a 'network shield', parental control software) inserts itself into this chain - and a badly uninstalled or corrupted LSP can break ALL internet connectivity, even if the network card itself works perfectly.`n`nWhat the command does: rebuilds this catalog to its Windows default state, removing every third-party LSP that had inserted itself into it.`n`nWhat this means in practice: if you use a VPN, an antivirus with active network filtering, or any software that hooks into the network stack, you'll probably need to reinstall or re-enable it afterward - its own LSP will have been wiped along with the rest. Does NOT fix a hardware problem (faulty network card, cable, driver) or a router/modem problem - only issues located in this specific Windows software layer." }

                @{ Id      = 'net-reset-tcp-ip-stack'
                   Label   = "Reset TCP/IP stack"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'netsh int ip reset'
                   Desc    = "WARNING: completely resets the TCP/IP configuration to its default state (equivalent to reinstalling the network stack). Use as a last resort. REQUIRES A RESTART."
                   Help    = "Different from 'Reset Winsock' (which targets the LSP catalog): this one resets the TCP/IP protocol itself - the mechanism that breaks up and routes data on the network. It's a deeper, broader layer than Winsock.`n`nWhat this means in practice: any custom network configuration on your interfaces (static IP address, manual DNS servers, custom gateway, advanced settings like TCP window size) is wiped and reverts to automatic configuration (DHCP). If you had set a fixed IP or custom DNS (a manually configured third-party DNS provider, for instance), you'll need to reconfigure them afterward. No effect on hardware (network card, driver) - only the protocol's software configuration.`n`nOnly use this if 'Reset Winsock' wasn't enough to fix the problem - it's a more drastic tool, not the first thing to try." }

                @{ Id      = 'net-renew-ip-lease'
                   Label   = "Renew IP lease"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'ipconfig /release & ipconfig /renew'
                   Desc    = "Releases then re-requests an IP address from the DHCP server. Useful if the current IP seems to be in conflict or stale. WARNING: the network connection is interrupted for a few seconds; the renewal is always attempted even if the release reports an error." }

                @{ Id      = 'net-active-connections-netstat'
                   Label   = "Active connections (netstat)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'netstat -ano'
                   Desc    = "Lists all active network connections with the associated process PID. Useful for identifying what's currently communicating on the network." }

                @{ Id      = 'net-arp-table'
                   Label   = "ARP table"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'arp -a'
                   Desc    = "Shows the IP <-> MAC address mapping table for devices recently contacted on the local network." }

                @{ Id      = 'net-dns-configured-per-interface'
                   Label   = "DNS configured per interface"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-DnsClientServerAddress | Format-Table -AutoSize
'@
                   Desc    = "Shows the DNS server(s) declared on each network interface. Useful for generic diagnostics; it does not detect transparent interception by a DNS-filtering client application that redirects DNS traffic at a lower level." }

                @{ Id      = 'net-network-adapter-status'
                   Label   = "Network adapter status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetAdapter | Format-Table -AutoSize
'@
                   Desc    = "Lists network interfaces with their status (Up/Down) and link speed." }

                @{ Id      = 'net-current-dns-cache'
                   Label   = "Current DNS cache"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'ipconfig /displaydns'
                   Desc    = "Shows the current contents of the local DNS cache, entry by entry, before deciding to clear it with Flush DNS. Useful for pinpointing a stale or incorrect entry." }

                @{ Id      = 'net-saved-wi-fi-networks'
                   Label   = "Saved Wi-Fi networks"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'netsh wlan show profiles'
                   Desc    = "Lists the Wi-Fi profiles saved on the machine, without showing passwords (the explicit 'key=clear' option is needed for that, absent here for safety). Returns a normal error if the Wi-Fi service (wlansvc) is disabled or no wireless adapter is present." }

                @{ Id      = 'net-current-wi-fi-speed'
                   Label   = "Current Wi-Fi speed"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'netsh wlan show interfaces'
                   Desc    = "Shows the status of the active Wi-Fi connection: signal, band (2.4/5 GHz), current link rate. Complementary to 'Saved Wi-Fi networks' (which lists known profiles, not the current connection). Normal error message if no active wireless interface." }

                @{ Id      = 'net-public-ip-address'
                   Label   = "Public IP address"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$ip = ((curl.exe -s -m 10 https://api.ipify.org) | Out-String).Trim()
if ($LASTEXITCODE -eq 0 -and $ip -match '^[0-9a-fA-F:.]+$') {
    Write-Host ('Public IP address: ' + $ip) -ForegroundColor Cyan
} else {
    Write-Host 'Could not retrieve the public IP address (no internet access, or the service did not answer within 10 seconds).' -ForegroundColor Red
}
'@
                   Desc    = "Shows the machine's current public IP address, via an HTTPS request to the third-party service api.ipify.org (an external request: the service sees your IP address). Useful after a network or VPN config change to confirm which IP you're actually exiting through." }

                @{ Id      = 'net-multi-level-connectivity-diagnostic'
                   Label   = "Multi-level connectivity diagnostic"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$gateway = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1 -ExpandProperty NextHop)
if (-not $gateway) { $gateway = 'not found' }
$targets = @(
    @{ Name = 'Local gateway (ping)';         Address = $gateway;             Port = 0 },
    @{ Name = 'Public DNS 1.1.1.1 (ping)';    Address = '1.1.1.1';            Port = 0 },
    @{ Name = 'Public DNS 1.1.1.1 (TCP 443)'; Address = '1.1.1.1';            Port = 443 },
    @{ Name = 'External site (TCP 443)';      Address = 'www.microsoft.com';  Port = 443 }
)
$results = foreach ($t in $targets) {
    $reachable = $false
    if ($t.Address -ne 'not found') {
        if ($t.Port -gt 0) {
            $reachable = [bool](Test-NetConnection -ComputerName $t.Address -Port $t.Port -InformationLevel Quiet -WarningAction SilentlyContinue)
        } else {
            $reachable = [bool](Test-NetConnection -ComputerName $t.Address -InformationLevel Quiet -WarningAction SilentlyContinue)
        }
    }
    [PSCustomObject]@{ Target = $t.Name; Host = $t.Address; Reachable = $reachable }
}
$dnsOk = $false
try {
    $null = Resolve-DnsName -Name 'www.microsoft.com' -Type A -DnsOnly -ErrorAction Stop
    $dnsOk = $true
} catch { }
$results += [PSCustomObject]@{ Target = 'DNS name resolution'; Host = 'www.microsoft.com'; Reachable = $dnsOk }
$results | Format-Table -AutoSize
'@
                   Desc    = "Tests several levels (local gateway, public DNS 1.1.1.1 by ping and by TCP 443, an external site on TCP 443, and DNS name resolution) to quickly locate the source of a connectivity outage: unreachable gateway = local problem (Wi-Fi/cable/network card), gateway OK but 1.1.1.1 unreachable = problem on the ISP/router side, 1.1.1.1 OK but the external site or DNS resolution failing = a DNS or filtering problem rather than a general outage. Some routers and firewalls block ping: the TCP 443 tests are the more reliable ones."
                   Help    = "The logic of this diagnostic is to test the connectivity chain layer by layer rather than limiting things to a single 'it works / it doesn't' test:`n`n1. Local gateway (retrieved automatically via the routing table): if unreachable, the problem lies before even leaving the local network - network card, cable, Wi-Fi, or the router/modem itself turned off or down.`n`n2. 1.1.1.1 (Cloudflare public DNS, tested by direct IP so with no dependency on DNS resolution): if the gateway responds but not this target, the problem is typically on the ISP side or on the link between the modem and the internet, not on the local network.`n`n3. www.microsoft.com (external target tested by name, so dependent on DNS resolution): if 1.1.1.1 responds but not this last target, the problem is probably isolated to DNS resolution (configured DNS server down, overly aggressive DNS filtering, corrupted cache) rather than network connectivity itself - worth cross-referencing with 'Current DNS cache' and 'Flush DNS' in that case.`n`nA 'not found' result for the gateway means no default route was detected on the machine (network card disabled, no interface connected) - this is not an error in the command itself." }

                @{ Id      = 'net-tcp-connections-with-process'
                   Label   = "TCP connections with process"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetTCPConnection -State Established,Listen -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,State,@{N='Process';E={(Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName}},OwningProcess | Sort-Object State,Process | Format-Table -AutoSize
'@
                   Desc    = "Equivalent of 'Active connections (netstat)' but with the process name already resolved into a dedicated column (Process), rather than a bare PID you have to look up yourself in Task Manager. Limited to established and listening connections (State Established/Listen), to avoid the noise of transient connections (TimeWait, CloseWait) that often clutter netstat's raw output."
                   Help    = "Get-NetTCPConnection is the native PowerShell replacement for netstat, with a key advantage used here: every connection directly exposes the OwningProcess property (the PID), which can be resolved into a readable process name via Get-Process in the same command - whereas netstat -ano only shows the raw PID, forcing you to look it up separately in Task Manager or via a separate command.`n`nThe filter on State Established (active connection, data currently being exchanged) and Listen (port listening, waiting for an incoming connection) deliberately excludes transient states like TimeWait or CloseWait, which represent connections in the process of closing normally and mostly just add visual noise with little diagnostic value in most common use cases.`n`nUseful for quickly identifying which software opened which port, in case of a port conflict, suspicious network behavior to investigate, or simply to concretely check what's communicating on the network at a given moment." }

                @{ Id      = 'net-mtu-of-network-interfaces'
                   Label   = "MTU of network interfaces"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetIPInterface -ErrorAction SilentlyContinue | Where-Object ConnectionState -eq 'Connected' | Select-Object InterfaceAlias,AddressFamily,NlMtu,ConnectionState | Sort-Object InterfaceAlias | Format-Table -AutoSize
'@
                   Desc    = "Shows the MTU (Maximum Transmission Unit) size currently configured on each connected network interface, for IPv4 and IPv6 separately. Useful for diagnosing specific symptoms like web pages loading partially, unstable VPN connections, or transfers failing on large packets while small requests go through normally."
                   Help    = "MTU defines the maximum size (in bytes) a network packet can reach on a given interface before being fragmented into several smaller pieces. The Ethernet standard value is 1500 - a different value is not automatically an anomaly, but can become one depending on context (VPN interfaces, certain virtual adapters, or a past manual configuration).`n`nWhat this means in practice when MTU is poorly matched along the network path (typically more common with a VPN tunnel, which adds its own encapsulation overhead on top of the data): small packets (DNS requests, connection start) go through normally, but large packets (image loading, file transfers, video streams) fail or partially stall - a characteristic symptom that points to this specific setting rather than a general connectivity outage.`n`nWorth cross-referencing with the 'Multi-level connectivity diagnostic' above: if that one shows working connectivity but certain specific uses (often large data volumes) still fail, checking the MTU on the interface involved is a relevant lead to explore before looking further." }

                @{ Id      = 'net-hosts-file-content'
                   Label   = "Hosts file content"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $p = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'; if (Test-Path $p) { $lines = @(Get-Content -Path $p); $active = @($lines | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') }); Write-Host ('File: ' + $p) -ForegroundColor Cyan; Write-Host ('Active lines (excluding comments/blank): ' + $active.Count) -ForegroundColor Cyan; Write-Host '---' -ForegroundColor Gray; $lines | ForEach-Object { Write-Host $_ } } else { Write-Host 'hosts file not found.' -ForegroundColor Red } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Shows the full content of the hosts file (C:\Windows\System32\drivers\etc\hosts) with a count of active lines (excluding comments and blank lines) as a summary. Lets you quickly verify on a given machine that no entry has been added, changed, or removed compared to what's expected."
                   Help    = "The hosts file is a domain-name-to-IP-address mapping table, consulted by Windows before any DNS query - an entry present there (e.g. 'example.domain 0.0.0.0') completely bypasses normal DNS resolution for that domain. This is a commonly used system-level blocking technique (ads, tracking, telemetry): effective because it's independent of the browser or application, but also easily forgotten or out of sync across several machines in the same fleet.`n`nBy default on a clean Windows install, the file only contains comment lines (prefixed with #) and generally no active entry - an unexpectedly high 'active lines' count, or conversely zero (if a block is supposed to be in place), are the two most useful signals to watch for here.`n`nThis command is read-only: no change is made to the file. Any correction (adding/removing entries) still has to be done manually (editing requires administrator rights, the file being write-protected by default)." }

            )
        }
        @{
            Name = 'Windows Update'
            Commands = @(
                @{ Id      = 'wu-reset-wu-components'
                   Label   = "Reset WU components"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$names = 'wuauserv','bits'
$folder = Join-Path $env:windir 'SoftwareDistribution'
$ok = $true
$wasRunning = @{}
Write-Host 'Reading the state of the Windows Update services...' -ForegroundColor Cyan
foreach ($name in $names) {
    try {
        $svc = Get-Service -Name $name -ErrorAction Stop
        $wasRunning[$name] = ($svc.Status -eq 'Running')
        Write-Host ($name + ' : ' + $svc.Status + ' / startup ' + $svc.StartType) -ForegroundColor Gray
    } catch {
        Write-Host ($name + ' : cannot read the service - ' + $_.Exception.Message) -ForegroundColor Red
        $wasRunning[$name] = $false
        $ok = $false
    }
}
if ($ok) {
    foreach ($name in $names) {
        if (-not $wasRunning[$name]) { continue }
        try {
            Stop-Service -Name $name -Force -ErrorAction Stop
        } catch {
            Write-Host ($name + ' : could not be stopped - ' + $_.Exception.Message) -ForegroundColor Red
            $ok = $false
        }
    }
}
try {
    if (-not $ok) {
        Write-Host 'Cache folder left untouched because the services could not be handled safely.' -ForegroundColor Yellow
    } elseif (Test-Path -LiteralPath $folder) {
        $backup = $folder + '.bak'
        if (Test-Path -LiteralPath $backup) { $backup = $folder + '.bak-' + (Get-Date -Format 'yyyyMMdd-HHmmss') }
        $candidate = $backup
        $suffix = 2
        while (Test-Path -LiteralPath $candidate) { $candidate = $backup + '-' + $suffix; $suffix++ }
        $backup = $candidate
        Rename-Item -LiteralPath $folder -NewName (Split-Path -Leaf $backup) -ErrorAction Stop
        Write-Host ('Update cache renamed to ' + (Split-Path -Leaf $backup)) -ForegroundColor Green
    } else {
        Write-Host 'SoftwareDistribution folder not found: nothing to rename.' -ForegroundColor Yellow
    }
} catch {
    Write-Host ('Rename failed: ' + $_.Exception.Message) -ForegroundColor Red
    $ok = $false
} finally {
    foreach ($name in $names) {
        if (-not $wasRunning[$name]) {
            Write-Host ($name + ' : was not running before, left as it was.') -ForegroundColor Gray
            continue
        }
        try {
            Start-Service -Name $name -ErrorAction Stop
            Write-Host ($name + ' : restarted') -ForegroundColor Green
        } catch {
            Write-Host ($name + ' : could not be restarted - ' + $_.Exception.Message) -ForegroundColor Red
            $ok = $false
        }
    }
}
if ($ok) {
    Write-Host 'Windows Update components reset completed.' -ForegroundColor Green
} else {
    Write-Host 'Reset incomplete - see the messages above.' -ForegroundColor Yellow
}
'@
                   Desc    = "WARNING: stops the Windows Update services, renames the update cache folder (it will be regenerated empty) then restarts the services. Fixes most Windows Update blockages but clears the currently downloaded history. If a SoftwareDistribution.bak folder already exists, the old cache is renamed with a timestamp instead; the services that were running are always restarted at the end (those that were stopped stay as they were), and the result of each step is reported."
                   Help    = "The SoftwareDistribution folder is Windows Update's local cache: already downloaded (partially or fully) update files and catalog metadata. It's often the cause of a Windows Update that's stuck or looping on an error: a corrupted file in this cache blocks the rest of the process.`n`nWhat the command does, step by step: stops the two services involved (wuauserv = Windows Update itself, bits = the background transfer service used for downloads), renames the existing folder to .bak (it is NOT deleted, just set aside), then restarts the services - Windows then automatically recreates an empty SoftwareDistribution folder and starts fresh.`n`nWhat this means in practice: any update currently downloading has to start over entirely from scratch (no partial resume). Updates ALREADY installed are not affected. The old .bak folder stays on disk and takes up space - you can delete it manually later once you've confirmed everything works normally again, otherwise it accumulates across repeated uses of this command." }

                @{ Id      = 'wu-analyze-the-component-store'
                   Label   = "Analyze the component store"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /AnalyzeComponentStore'
                   Desc    = "Analyzes the WinSxS folder and indicates whether a cleanup (StartComponentCleanup) is recommended, with the estimated space that can be reclaimed." }

                @{ Id      = 'wu-force-a-windows-update-scan'
                   Label   = "Force a Windows Update scan"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'UsoClient StartScan'
                   Desc    = "Triggers an immediate scan for available updates, without touching services or the cache. Lighter than a full reset." }

                @{ Id      = 'wu-reset-microsoft-store'
                   Label   = "Reset Microsoft Store"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'wsreset.exe'
                   Desc    = "Clears the Microsoft Store cache (no window appears, the app closes then reopens after a few seconds). Fixes Store app download/update blockages." }

                @{ Id      = 'wu-last-installed-updates'
                   Label   = "Last installed updates"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 10 | Format-Table -AutoSize
'@
                   Desc    = "Lists the last 10 installed Windows updates with their date. Handy for checking what changed right before a problem appeared." }

                @{ Id      = 'wu-windows-update-registry-values'
                   Label   = "Windows Update registry values"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$key = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
if (Test-Path $key) { Get-ItemProperty $key | Format-List * } else { Write-Host 'Windows Update policy key absent (no policy applied).' -ForegroundColor Yellow }
'@
                   Desc    = "Shows every registry value under the Windows Update policy key, to verify a change (GPO, script, manual setting) is actually active. Clear message if the key doesn't exist on the machine (no policy applied), instead of a blocking error." }

                @{ Id      = 'wu-windows-update-error-history'
                   Label   = "Windows Update error history"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-WindowsUpdateClient/Operational';Level=2} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Id,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No Windows Update error found in the log.' -ForegroundColor Green } else { Write-Host ('Unable to read the event log: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Lists the last 10 errors (Error level only) from the Windows Update log, with their full message. Complementary to 'Last installed updates': that one says what succeeded, this one says what failed and why. Clear message if no error is found, instead of a blocking error on an empty log." }

                @{ Id      = 'wu-softwaredistribution-cache-size'
                   Label   = "SoftwareDistribution cache size"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$folder = Join-Path $env:windir 'SoftwareDistribution'
if (Test-Path -LiteralPath $folder) {
    $size = (Get-ChildItem -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $sizeMb = [math]::Round($size / 1MB, 1)
    Write-Host ('Current SoftwareDistribution cache: ' + $sizeMb + ' MB') -ForegroundColor Cyan
} else {
    Write-Host 'SoftwareDistribution folder not found.' -ForegroundColor Yellow
}
$backups = @(Get-ChildItem -LiteralPath $env:windir -Directory -Filter 'SoftwareDistribution.bak*' -ErrorAction SilentlyContinue)
foreach ($backup in $backups) {
    $backupSize = (Get-ChildItem -LiteralPath $backup.FullName -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $backupSizeMb = [math]::Round($backupSize / 1MB, 1)
    Write-Host ('Old folder ' + $backup.Name + ' found: ' + $backupSizeMb + ' MB - left by a previous WU component reset, safe to delete manually if everything has worked normally since') -ForegroundColor Yellow
}
'@
                   Desc    = "Calculates the current size of the SoftwareDistribution cache folder (update files already downloaded, partially or fully, plus catalog metadata) and flags along the way if an old .bak folder exists (left by a previous 'Reset WU components'). Useful before running a reset to know how much in-progress download would be lost, and to spot a forgotten .bak folder needlessly taking up disk space."
                   Help    = "SoftwareDistribution can legitimately weigh several GB, especially right after a major feature update (like 24H2) whose files aren't always cleaned up immediately after installation. A large size is therefore not necessarily a sign of a problem to fix - it's mainly context information before deciding to run 'Reset WU components' (which renames this folder and forces Windows to redownload everything from scratch on the next scan).`n`nThe second block of this command specifically checks for the existence of SoftwareDistribution.bak: this exact name is the one 'Reset WU components' creates by renaming the old folder instead of deleting it. Since this .bak folder is never automatically cleaned up afterward (a reminder already present in 'Reset WU components' Help), it can silently accumulate across repeated uses of that reset if you don't delete it manually from time to time once you've confirmed everything works normally." }

                @{ Id      = 'wu-restart-pending-required'
                   Label   = "Restart pending required?"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$patterns = @()
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $patterns += 'Windows components (CBS) pending finalization' }
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $patterns += 'Windows Update reports a restart is required' }
$pfro = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name PendingFileRenameOperations -ErrorAction SilentlyContinue
if ($pfro -and $pfro.PendingFileRenameOperations) { $patterns += 'Pending file rename operations (PendingFileRenameOperations)' }
if ($patterns.Count -gt 0) { Write-Host 'Restart required: YES' -ForegroundColor Red; foreach ($m in $patterns) { Write-Host ('  - ' + $m) -ForegroundColor Yellow } } else { Write-Host 'Restart required: NO (no pending-restart indicator detected)' -ForegroundColor Green }
'@
                   Desc    = "Checks at a glance whether the machine is waiting on a restart to finalize changes already applied, by cross-referencing three distinct indicators: Windows components (CBS) pending, Windows Update reporting a restart required, and pending file rename operations (PendingFileRenameOperations, also used by classic installers). A frequent case after an Integrity Pack, SFC/DISM, or an update installation - answers the question directly instead of restarting blindly just to check."
                   Help    = "Three distinct locations are checked, because none alone is 100% reliable to cover every case:`n`n1. Component Based Servicing\RebootPending (key present or not, its value doesn't matter): signals that the Windows component store (WinSxS) has changes that cannot be finalized without a restart - typically after DISM RestoreHealth or a cumulative update.`n`n2. WindowsUpdate\Auto Update\RebootRequired: indicator set directly by the Windows Update service itself after installing an update that needs a restart to fully activate.`n`n3. PendingFileRenameOperations (Session Manager): list of files an installer couldn't replace directly (file locked while in use) that Windows will rename/replace at the next startup, before anything else loads. Used by many classic installers, not just Windows Update - a value present here can therefore also come from a recent software install, not only a system update.`n`nIf all three indicators are negative, no restart is needed for now - but that doesn't guarantee no process is still running with an old version of a file already replaced on disk (a rarer case, and harder to detect generically)." }

            )
        }
        @{
            Name = 'Performance'
            Commands = @(
                @{ Id      = 'perf-startup-applications'
                   Label   = "Startup applications"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_StartupCommand | Select-Object Name,Command,Location | Format-Table -AutoSize
'@
                   Desc    = "Lists programs configured to launch automatically when Windows starts. Useful for spotting what's slowing down boot." }

                @{ Id      = 'perf-detailed-boot-time'
                   Label   = "Detailed boot time"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Diagnostics-Performance/Operational';Id=100} -MaxEvents 5 -ErrorAction Stop | Select-Object TimeCreated,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No boot time event found in the log.' -ForegroundColor Yellow } else { Write-Host ('Unable to read the event log: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Shows the detailed duration of the last 5 Windows boots via the Diagnostics-Performance log, complementary to 'Startup applications' which instead lists what launches. Clear message if the log has no matching event, instead of a blocking error (same defensive logic as the historical Get-PnpDevice fix)." }

                @{ Id      = 'perf-overall-pc-score-winsat'
                   Label   = "Overall PC score (WinSAT)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_WinSAT | Select-Object CPUScore,D3DScore,DiskScore,GraphicsScore,MemoryScore,WinSPRLevel,@{N='State';E={switch($_.WinSATAssessmentState){0{'Unknown'};1{'Valid'};2{'Invalid (hardware changed)'};3{'Unavailable'};4{'Invalid'};default{'Unknown'}}}} | Format-List
'@
                   Desc    = "WinSAT scores per component (CPU, D3D=3D/gaming, Disk, Graphics=2D desktop rendering, Memory) plus the overall WinSPRLevel score (= the lowest sub-score, the real bottleneck). 'State' field translated in plain terms: 'Valid' means an up-to-date assessment consistent with the current hardware. On a hybrid Intel/NVIDIA setup, a gap between D3DScore and GraphicsScore is normal (two different graphics chips involved). Rarely updates automatically (since Windows 8.1) - rerun 'winsat formal' manually after a major hardware change if the score seems inconsistent or State is not 'Valid'." }

                @{ Id      = 'perf-recent-system-errors'
                   Label   = "Recent system errors"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Id,LevelDisplayName,ProviderName,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No recent error/critical event found in the System log.' -ForegroundColor Green } else { Write-Host ('Unable to read the event log: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Lists the last 10 Critical or Error level events from the System log. A light, quick complement, not a replacement for a dedicated analysis tool (MITRE tagging, spike detection, filtering of known noisy sources) if such a script exists elsewhere. Clear message if no matching event is found." }

                @{ Id      = 'perf-startup-applications-scheduled-tasks'
                   Label   = "Startup applications (scheduled tasks)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-ScheduledTask | Where-Object { $_.State -eq 'Ready' -and $_.Triggers.CimClass.CimClassName -contains 'MSFT_TaskLogonTrigger' } | Select-Object TaskName,TaskPath | Format-Table -AutoSize
'@
                   Desc    = "Lists scheduled tasks configured to launch on logon. Complementary to 'Startup applications' (which only covers the Startup folder and registry Run keys): a lot of software (updaters, various agents) uses a scheduled task instead, a common blind spot if you only look at one or the other." }

                @{ Id      = 'perf-active-scheduled-tasks-excluding-logon'
                   Label   = "Active scheduled tasks (excluding logon)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $tasks = Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.State -eq 'Ready' -and $_.TaskPath -notlike '\Microsoft\Windows\*' -and $_.Triggers.CimClass.CimClassName -notcontains 'MSFT_TaskLogonTrigger' }; if ($tasks) { $tasks | Select-Object TaskName,TaskPath,@{N='NextRunTime';E={(Get-ScheduledTaskInfo -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue).NextRunTime}} | Sort-Object TaskPath | Format-Table -AutoSize -Wrap } else { Write-Host 'No active scheduled task outside logon triggers and outside internal Microsoft tasks.' -ForegroundColor Green } } catch { Write-Host 'Unable to retrieve the scheduled task list.' -ForegroundColor Red }
'@
                   Desc    = "Lists currently active scheduled tasks (Ready state) that do NOT trigger on logon (already covered by 'Startup applications (scheduled tasks)' just above) and that aren't part of Microsoft's internal tasks (Microsoft\Windows folder, several hundred by default on any standard Windows install, excluded to avoid noise). Only third-party tasks on a time-based, daily, or event trigger remain - typically installed by software (auto-updaters, sync agents, third-party telemetry) and potentially forgotten over time."
                   Help    = "A standard Windows install contains several hundred internal scheduled tasks under Microsoft\Windows (maintenance, diagnostics, system telemetry...) which are normal and should not be modified - they are excluded by default from this command to show only what has been added by third-party software or the user.`n`nThis command also excludes tasks triggered on logon (already covered by 'Startup applications (scheduled tasks)'), to focus specifically on tasks that run independently of an open session: on a fixed schedule (daily, weekly...), at the system's own startup (not user logon), on a specific system event, or as a periodic background task. These are often the least visible day-to-day since they generate neither a taskbar icon nor a window when a session starts.`n`nThe NextRunTime column shows when the task is due to run next - an empty or very distant value can indicate a task disabled at the trigger level (different from the task's overall Ready state) or a misconfigured trigger.`n`nWorth cross-referencing with Task Scheduler (taskschd.msc) to disable or delete a task identified as unneeded - this command is read-only and changes nothing." }

                @{ Id      = 'perf-hardware-virtualization-state-hypervisor-vbs'
                   Label   = "Hardware virtualization state (Hypervisor / VBS)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$hv = if ((Get-CimInstance Win32_ComputerSystem).HypervisorPresent) { 'Yes' } else { 'No' }
Write-Host ('Hypervisor present: ' + $hv) -ForegroundColor Green
try { $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop; Write-Host ('VirtualizationBasedSecurityStatus (VBS): ' + $dg.VirtualizationBasedSecurityStatus + ' (0=VBS disabled, 1=configured but not started, 2=active)') -ForegroundColor Green; Write-Host ('SecurityServicesConfigured: ' + ($dg.SecurityServicesConfigured -join ', ') + ' (0=none, 1=Credential Guard, 2=HVCI/memory integrity, 3=System Guard, 4=SMM Firmware Measurement)') -ForegroundColor Green; Write-Host ('SecurityServicesRunning: ' + ($dg.SecurityServicesRunning -join ', ') + ' (0=none, 1=Credential Guard, 2=HVCI/memory integrity, 3=System Guard, 4=SMM Firmware Measurement)') -ForegroundColor Green } catch { Write-Host 'VBS (Device Guard) info not available on this Windows edition/version.' -ForegroundColor Yellow }
'@
                   Desc    = "Shows whether a hypervisor (Hyper-V, VBS...) is currently running (Yes/No), the native VirtualizationBasedSecurityStatus (VBS) state with its legend, and the detail of security services configured and active on top of it (Credential Guard, HVCI, System Guard...). Important: VirtualizationBasedSecurityStatus=2 only confirms the base VBS layer is running, not that HVCI (value 2 in SecurityServicesRunning) is part of it - the two are independent, the first is a level (0/1/2), the other two are lists of distinct service identifiers (not a scale). System Guard Secure Launch (value 3) can be absent on hardware with firmware older than 2019 (a typical PCR 7 binding failure), even if VBS and HVCI themselves can run normally. Clear message if the DeviceGuard class doesn't exist on this Windows edition, instead of a blocking error."
                   Help    = "SecurityServicesConfigured / SecurityServicesRunning are NOT a level scale: each number designates a DIFFERENT service, several can appear at once (e.g. '1, 2' = Credential Guard AND HVCI active together).`n`n1 = Credential Guard`nIsolates the process that manages Windows credentials (cached passwords, Kerberos tickets) in a separate virtualized container. Protects against credential theft (pass-the-hash). Mainly targets machines joined to a corporate domain - not very useful for personal use.`n`n2 = HVCI / Memory Integrity`nChecks that code running in kernel mode is signed and unmodified. Blocks malicious code injection via a compromised driver.`n`n3 = System Guard Secure Launch`nCryptographically verifies, via the TPM and a hardware measurement of boot (DRTM), that the firmware hasn't been tampered with even before VBS starts. Can be absent on hardware with firmware older than 2019 (a typical PCR 7 binding failure), independently of the VBS/HVCI state.`n`n4 = SMM Firmware Measurement`nMonitors SMM (System Management Mode), an ultra-privileged CPU mode used by firmware, historically targeted by very stealthy rootkits. More enterprise/certified-hardware oriented." }

                @{ Id      = 'perf-disable-memory-integrity-hvci'
                   Label   = "Disable Memory Integrity (HVCI)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity /v Enabled /t REG_DWORD /d 0 /f'
                   Desc    = "WARNING: disables Memory Integrity (HVCI), the protection that isolates the Windows kernel against low-level rootkits/malware. Same toggle as Windows Security > Device security > Core isolation > Memory integrity, via the registry. REQUIRES A RESTART to take effect - nothing changes before the next reboot. Purpose: recover the few percent of lost FPS (roughly 8% average measured on recent hardware, varies by game) on a single-player game with no anti-cheat that requires HVCI active. Can be re-enabled with 'Re-enable Memory Integrity (HVCI)' just below. Does not affect VBS as a whole: Credential Guard and other services stay unchanged."
                   Help    = "Precise mechanism: HVCI relies on the hypervisor to prevent the same memory page from being both writable AND executable at the same time - a technique that blocks a wide class of exploits trying to inject malicious code directly into the Windows kernel via a vulnerable or compromised driver.`n`nWhat disabling it means in practice: the kernel goes back to being protected only by older mechanisms (classic driver signing, without the hypervisor-enforced check). The real risk stays measured: it doesn't make the machine vulnerable by itself, it removes one layer of defense-in-depth specifically effective against kernel-level attacks - which stay rare in personal use compared to phishing or classic malware already blocked by Defender.`n`nThe registry key only takes effect on the next restart - running this command alone, without restarting, changes nothing immediately. The catalog has 'Re-enable Memory Integrity (HVCI)' just below to revert, with the same need to restart." }

                @{ Id      = 'perf-re-enable-memory-integrity-hvci'
                   Label   = "Re-enable Memory Integrity (HVCI)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity /v Enabled /t REG_DWORD /d 1 /f'
                   Desc    = "Re-enables Memory Integrity (HVCI) after a gaming performance test, restoring protection against low-level rootkits/malware. REQUIRES A RESTART to take effect. Run this once the FPS test is done, so as not to leave the machine without this protection longer than necessary."
                   Help    = "Sets the same registry key back to its active value (Enabled=1). As with disabling, nothing changes before the next restart - the protection stays absent until then, even after running this command. No side effect or data loss: it's a fully reversible toggle, not a reinstall or repair." }

                @{ Id      = 'perf-disable-vbs-virtualization-based-security'
                   Label   = "Disable VBS (Virtualization-Based Security)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard /v EnableVirtualizationBasedSecurity /t REG_DWORD /d 0 /f'
                   Desc    = "WARNING: disables VBS as a whole (the base hypervisor layer that HVCI and other security services rely on), not just HVCI alone. This amounts to preventing the hypervisor from loading at boot (no extra gain from cutting the hypervisor separately via bcdedit). REQUIRES A RESTART to take effect. Breaks or disables Hyper-V, WSL2, VMware/VirtualBox acceleration, Android emulators, and Docker Desktop if these tools are used on the machine. Potentially bigger gain than HVCI alone (up to 15% measured on some tasks per Tom's Hardware), but a good part of that gap is already captured by disabling HVCI alone - test and compare before concluding there's a real extra gain. Can be re-enabled with 'Re-enable VBS' just below."
                   Help    = "Precise mechanism: this key cuts the hypervisor layer itself (based on the CPU's VT-x extensions), the foundation both VBS and therefore HVCI rest on. Without this foundation, no security service that depends on it can function, regardless of its own individual setting.`n`nWhat this means in practice, beyond HVCI: unlike disabling HVCI alone (which only touches one specific service), this removes the very ability to use Hyper-V, WSL2, VMware/VirtualBox hardware acceleration, Android emulators (like BlueStacks in hardware mode), or Docker Desktop - these tools need the hypervisor to function and would simply refuse to start while VBS is cut. Check whether any of these are in use on the machine before disabling.`n`nA point of caution found in other users' reports (not guaranteed on every machine): on some configurations, this setting re-enables itself after a restart because of a group policy or a manufacturer lock - more common on a machine joined to a corporate domain. If the setting doesn't 'stick' after a restart, that would be the signal to dig into rather than a sign the command failed." }

                @{ Id      = 'perf-re-enable-vbs-virtualization-based-security'
                   Label   = "Re-enable VBS (Virtualization-Based Security)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard /v EnableVirtualizationBasedSecurity /t REG_DWORD /d 1 /f'
                   Desc    = "Re-enables VBS as a whole after a gaming performance test, restoring the foundation HVCI and other protections rely on. REQUIRES A RESTART to take effect. If HVCI was active before disabling VBS, it becomes active again automatically (its own registry key is not touched by this command)."
                   Help    = "Sets the EnableVirtualizationBasedSecurity key back to 1, restoring the hypervisor and therefore the ability for VBS/HVCI to function again. As with HVCI alone, no effect before the next restart. Since the HVCI key itself (Scenarios\\HypervisorEnforcedCodeIntegrity) is not touched by this command, its prior state (active or not) comes back automatically once VBS is available again - no need to rerun 'Re-enable Memory Integrity (HVCI)' separately if you hadn't explicitly disabled it on its own." }

                @{ Id      = 'perf-top-ram-processes'
                   Label   = "Top RAM processes"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 15 Name,Id,@{N='RAM_MB';E={[math]::Round($_.WorkingSet64/1MB,1)}} | Format-Table -AutoSize
'@
                   Desc    = "Lists the 15 processes consuming the most RAM (Working Set, in MB), sorted descending. Quick diagnostic for slowdowns or memory pressure, without going through Task Manager."
                   Help    = "Working Set (WorkingSet64) measures the physical memory actually occupied by the process right now, not allocated virtual memory (often much larger and not very representative of real usage) nor shared memory counted multiple times across several processes. It's the same metric as Task Manager's default 'Memory' column. A process showing an abnormally high Working Set that keeps growing from one run of this command to the next is a candidate worth watching for a memory leak." }

                @{ Id      = 'perf-top-cpu-processes'
                   Label   = "Top CPU processes"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$cores = [Environment]::ProcessorCount
$before = Get-Process | Select-Object Id,ProcessName,CPU
Write-Host 'Measuring (1-second sample)...' -ForegroundColor Cyan
Start-Sleep -Seconds 1
$after = Get-Process | Select-Object Id,ProcessName,CPU
$results = foreach ($p in $after) { $prec = $before | Where-Object { $_.Id -eq $p.Id }; if ($prec -and $p.CPU -and $prec.CPU) { $delta = $p.CPU - $prec.CPU; $pct = [math]::Round(($delta / $cores) * 100, 1); [PSCustomObject]@{ Name = $p.ProcessName; PID = $p.Id; CPU_Percent = $pct } } }
$results | Sort-Object CPU_Percent -Descending | Select-Object -First 15 | Format-Table -AutoSize
'@
                   Desc    = "Lists the 15 processes consuming the most CPU, as an instant percentage measured over a one-second sample (not the cumulative CPU time since the process started, which would be misleading). Quick diagnostic when fans spin up or the machine chugs, without going through Task Manager."
                   Help    = "Get-Process's native .CPU property is NOT an instant percentage: it's the cumulative processor time (in seconds) consumed by the process since it started, a value that only ever increases and becomes less and less representative of current activity as the process ages (a process launched 3 days ago can show a huge cumulative CPU value without being active right now).`n`nThis command works around that by taking two measurements one second apart, then computing the delta of CPU time consumed during that interval, divided by the number of logical cores (via [Environment]::ProcessorCount) to bring the result down to a 0-100% scale comparable to Task Manager's - rather than 0-800% on an 8-core machine if they were all maxed out simultaneously on the same process.`n`nA process present only in the second sample (launched during the one-second wait) or gone between the two (closed in the meantime) is silently excluded from the result rather than crashing the command - matching between the two samples is done by process ID (Id), absent in that specific case." }

                @{ Id      = 'perf-processes-by-handles-threads'
                   Label   = "Processes by handles/threads"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Process | Sort-Object HandleCount -Descending | Select-Object -First 15 Name,Id,HandleCount,@{N='Threads';E={$_.Threads.Count}} | Format-Table -AutoSize
'@
                   Desc    = "Lists the 15 processes with the most open system handles (files, registry keys, events...) and active threads, sorted by descending handle count. A diagnostic angle distinct from Top RAM/CPU processes: a handle or thread count that keeps climbing over time is a classic sign of a resource leak, even when immediate memory consumption still looks normal."
                   Help    = "Every file opened, registry key read, system event created, or synchronization object used by a process consumes a handle - a reference managed by the Windows kernel. A healthy process opens and closes its handles as it runs, keeping a broadly stable count over time. A process whose handle count keeps rising continuously and never drops back down (even after inactivity) typically indicates a resource-leak bug in the application's code - the process never releases what it opens - which eventually degrades overall performance or even causes a crash once a system limit is reached, often well before an RAM issue becomes visible in Top RAM processes.`n`nSame logic for thread count: a high and growing value unrelated to the process's actual workload (at rest, no user activity) is a similar signal.`n`nThis command only gives a snapshot at one point in time - to actually detect a leak, you need to compare the same process's values between two runs spaced several hours or days apart, rather than judging from a single reading." }

                @{ Id      = 'perf-check-the-wsearch-service'
                   Label   = "Check the WSearch service"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Service WSearch | Select-Object Name,Status,StartType | Format-Table -AutoSize
'@
                   Desc    = "Checks the state of the Windows Search service (indexing), which enables fast searching in the Start menu and File Explorer. Neither a security nor a privacy concern - a pure performance trade-off, distinct from the telemetry services grouped in the Privacy / Telemetry category." }

                @{ Id      = 'perf-disable-wsearch-indexing'
                   Label   = "Disable WSearch (indexing)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try { Stop-Service -Name WSearch -Force -ErrorAction Stop; Set-Service -Name WSearch -StartupType Disabled -ErrorAction Stop; Write-Host 'WSearch: disabled' -ForegroundColor Green } catch { Write-Host ('WSearch: failed - ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "WARNING: stops and disables the Windows Search indexing service. Frees up a bit of background CPU/disk (continuous indexing runs perpetually to stay current), at the cost of much slower file search in the Start menu and Explorer (raw search instead of a pre-built index). Best reserved for a machine where search responsiveness doesn't matter much, or for a temporary performance-diagnostic test."
                   Help    = "Windows Search permanently maintains an index of disk content (file names, and for some types, their text content) to make search nearly instant in the Start menu and Explorer - this continuous indexing process consumes some background CPU and disk I/O, particularly noticeable right after adding or modifying a large number of files.`n`nDisabling this service touches no security or privacy aspect: it's a purely performance trade-off, unlike the services grouped in the Privacy / Telemetry category, which reduce data sent to Microsoft with no functional trade-off. Once disabled, search still works but scans files directly on every search (much slower, especially with a large number of files or a mechanical disk).`n`nTo re-enable: Set-Service -Name WSearch -StartupType Automatic then Start-Service -Name WSearch (rebuilding the index then takes time in the background before search becomes fast again).`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

            )
        }
        @{
            Name = 'Drivers / Hardware'
            Commands = @(
                @{ Id      = 'hw-devices-in-error'
                   Label   = "Devices in error"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$err = Get-PnpDevice | Where-Object Status -eq 'Error'
if ($err) { $err | Format-Table -AutoSize } else { Write-Host 'No device in error detected.' -ForegroundColor Green }
'@
                   Desc    = "Lists devices flagged in error in Device Manager (missing or failing driver). Quick diagnostic, without running a full driver audit. Shows a message if none is in error (instead of crashing, a known behavior of -Status Error on an empty result)." }

                @{ Id      = 'hw-nvidia-gpu-status-nvidia-smi'
                   Label   = "NVIDIA GPU status (nvidia-smi)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) { nvidia-smi } else { Write-Host 'nvidia-smi not found: no NVIDIA GPU detected or NVIDIA driver not installed on this machine.' -ForegroundColor Yellow }
'@
                   Desc    = "Shows NVIDIA GPU status: temperature, utilization, VRAM used, driver version. Only applies to machines with an NVIDIA GPU and its driver installed (nvidia-smi in PATH) - clear message otherwise, instead of a raw command-not-found error." }

                @{ Id      = 'hw-detected-gpus'
                   Label   = "Detected GPUs"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,AdapterRAM | Format-Table -AutoSize
'@
                   Desc    = "Lists every GPU detected by Windows, regardless of manufacturer (Intel, AMD, NVIDIA) - useful in particular on a hybrid setup with several graphics chips (iGPU + dedicated card) to see which ones are exposed. Note: AdapterRAM is a WMI field limited to 32 bits, which can show an incorrect or negative value on a card with 4 GB of VRAM or more (a known limitation, not a bug in this command) - for the real VRAM of an NVIDIA card, rely instead on 'NVIDIA GPU status (nvidia-smi)' above." }

                @{ Id      = 'hw-bios-motherboard-info'
                   Label   = "BIOS / motherboard info"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_BIOS | Select-Object Manufacturer,SMBIOSBIOSVersion,ReleaseDate | Format-List
'@
                   Desc    = "Shows the manufacturer, version, and release date of the currently installed BIOS/UEFI. Handy for a quick check before comparing with the latest version available on the manufacturer's site." }

                @{ Id      = 'hw-installed-ram-modules'
                   Label   = "Installed RAM (modules)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_PhysicalMemory | Select-Object Manufacturer,@{N='Capacity(GB)';E={[math]::Round($_.Capacity/1GB,1)}},Speed,DeviceLocator | Format-Table -AutoSize
'@
                   Desc    = "Lists each installed RAM module with its capacity (converted to GB, not raw bytes), its actual frequency (MHz), and its slot (DeviceLocator). Useful for checking how many slots are occupied and whether the actual frequency matches what's expected (sometimes lower than the max XMP/JEDEC without a profile enabled)." }

                @{ Id      = 'hw-recently-installed-drivers'
                   Label   = "Recently installed drivers"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DriverDate } | Sort-Object DriverDate -Descending | Select-Object -First 15 DeviceName,DriverVersion,DriverDate | Format-Table -AutoSize
'@
                   Desc    = "Lists the 15 most recently installed drivers, sorted by date. Complementary to 'Devices in error': that one says what's wrong now, this one helps pin down a recent problem to a driver update that just happened." }

                @{ Id      = 'hw-connected-usb-devices'
                   Label   = "Connected USB devices"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like 'USB\*' } | Select-Object FriendlyName,Status,Class | Sort-Object Class | Format-Table -AutoSize
'@
                   Desc    = "Lists everything currently connected on the USB bus (filtered on InstanceId, not just the 'USB' class), so it includes hubs as well as mice, keyboards, or external drives plugged in via USB - unlike a Class filter, which would miss most real USB devices." }

                @{ Id      = 'hw-audio-devices'
                   Label   = "Audio devices"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_SoundDevice | Select-Object Name,Manufacturer,Status | Format-Table -AutoSize
'@
                   Desc    = "Lists detected audio devices (built-in sound card, USB headset/DAC, etc.) with their status. Nothing else in the catalog covered audio until now, even though sound driver issues are common." }

                @{ Id      = 'hw-current-display-resolution-and-refresh-rate'
                   Label   = "Current display resolution and refresh rate"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentHorizontalResolution } | Select-Object Name,CurrentHorizontalResolution,CurrentVerticalResolution,CurrentRefreshRate | Format-Table -AutoSize
'@
                   Desc    = "Shows the resolution and refresh rate currently in use. The filter only keeps the graphics controller actually active (on a setup with several GPUs, the one not driving the display returns empty values and naturally disappears from the result). Reflects the active mode at the GPU level, not necessarily a distinct detail per monitor on a multi-monitor setup." }

                @{ Id      = 'hw-export-installed-drivers'
                   Label   = "Export installed drivers"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $root = $env:TOOLBOX_REPORTS
    if (-not $root) { $root = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Maintenance_Reports' }
    $dest = Join-Path (Join-Path $root 'Export_Drivers') (Get-Date -Format 'yyyyMMdd_HHmmss')
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Write-Host ('Exporting to ' + $dest + '...') -ForegroundColor Cyan
    Export-WindowsDriver -Online -Destination $dest | Out-Null
    $folders = @(Get-ChildItem -Path $dest -Directory)
    if ($folders.Count -eq 0) {
        Write-Host 'No driver was exported (none installed, or nothing produced).' -ForegroundColor Yellow
    } else {
        $drivers = @(Get-WindowsDriver -Online)
        $manifest = foreach ($f in $folders) {
            $inf = ($f.Name -split '\.inf_')[0] + '.inf'
            $d = $null
            $m = 'NoMatch'
            $x = @($drivers | Where-Object { $_.OriginalFileName -like ('*\' + $f.Name + '\*') })
            if ($x.Count) { $d = $x[0]; $m = 'Exact' } else {
                $x = @($drivers | Where-Object { $_.OriginalFileName -like ('*' + $inf) })
                if ($x.Count -eq 1) { $d = $x[0]; $m = 'ByName' } elseif ($x.Count) { $m = 'Ambiguous' }
            }
            $u = if ($m -eq 'Ambiguous') { 'Ambiguous' } else { 'Unknown' }
            [PSCustomObject]@{ Folder = $f.Name; Manufacturer = if ($d) { $d.ProviderName } else { $u }; Category = if ($d) { $d.ClassName } else { $u }; Version = if ($d) { $d.Version } else { $u }; Date = if ($d.Date) { '{0:yyyy-MM-dd}' -f $d.Date } else { '' }; Match = $m }
        }
        $sorted = @($manifest | Sort-Object Category, Manufacturer)
        $txt = Join-Path $dest 'Drivers_Manifest.txt'
        $csv = Join-Path $dest 'Drivers_Manifest.csv'
        $sorted | Format-Table -AutoSize | Out-String -Width 200 | Set-Content -Path $txt -Encoding UTF8
        $sorted | Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'
        if (-not ((Test-Path -LiteralPath $txt) -and (Test-Path -LiteralPath $csv))) { throw 'Manifest files not created.' }
        $n = { param($k) @($sorted | Where-Object { $_.Match -eq $k }).Count }
        Write-Host ('Export completed: ' + $folders.Count + ' driver folder(s) + manifest (.txt/.csv) in ' + $dest) -ForegroundColor Green
        Write-Host ('Match: ' + (& $n 'Exact') + ' exact, ' + (& $n 'ByName') + ' by name, ' + (& $n 'Ambiguous') + ' ambiguous, ' + (& $n 'NoMatch') + ' unmatched') -ForegroundColor Cyan
        $bad = (& $n 'Ambiguous') + (& $n 'NoMatch')
        if ($bad -gt 0) { Write-Host ($bad.ToString() + ' folder(s) not identified (nothing guessed): still valid and reinstallable.') -ForegroundColor Yellow }
        explorer $dest
    }
} catch {
    Write-Host ('Export failed: ' + $_.Exception.Message + ' (probably requires administrator rights).') -ForegroundColor Red
}
'@
                   Desc    = "Exports all currently installed third-party drivers (excluding native Windows drivers) to a timestamped folder under Desktop\Maintenance_Reports\Export_Drivers\, along with a manifest (Drivers_Manifest.txt/.csv) that maps each folder - named after its technical .inf file, usually not recognizable - to its real manufacturer and category. Useful as a preventive backup before reinstalling Windows or a major hardware change (motherboard, GPU...). Generally requires administrator rights."
                   Help    = "Export-WindowsDriver copies, for every installed and signed third-party driver (excluding drivers natively shipped with Windows), all of its files (.inf, .sys, .cat, associated .dll) into a dedicated subfolder of the destination folder - a complete backup, directly reinstallable via 'pnputil /add-driver *.inf /subdirs /install', with no need to go back to Windows Update or the manufacturer's site to find them.`n`nWhat this does NOT include: drivers built into Windows itself (stored in the driver store but never installed separately as a third-party package), and applications associated with a driver (for example a GPU management application like NVIDIA App, AMD Software, or Intel Graphics Command Center is not exported, only the driver itself is).`n`nWHY THE FOLDER NAMES ARE CRYPTIC: each subfolder is named after the driver package's original .inf file (e.g. 'acer_s271hl.inf_amd64_f829e28ddd19503b'), exactly as it was submitted to Windows Update or by the manufacturer - an internal technical name, not the hardware's commercial name. It is entirely normal to not recognize any of these names at first glance, even on a single-manufacturer machine: many drivers (generic USB, chipset, shared components) are certified under a package whose name matches neither the machine's manufacturer nor the device involved.`n`nThis is why this command additionally generates a manifest (Drivers_Manifest.txt and .csv, in the same folder as the export) that queries Get-WindowsDriver to map each folder to its real manufacturer (ProviderName), category (ClassName, e.g. Monitor/USB/System/MEDIA), and version - enough to identify each folder without having to manually open every .inf to read its content. The 'Match' column says how each folder was identified: Exact (the folder name was found in the original path of one driver record), ByName (only one package has that .inf name), Ambiguous (several packages share the .inf name and none could be tied to this folder - nothing is guessed) or NoMatch ('Unknown'). A folder that is Ambiguous or Unknown is nevertheless still valid and reinstallable, only the identification failed.`n`nA new timestamped subfolder (format YYYYMMDD_HHMMSS) is created on every run rather than overwriting the previous one, to keep several backup points over time if needed - clean up manually in Maintenance_Reports\\Export_Drivers\\ if the accumulation becomes bothersome over time.`n`nIf the command fails with a message related to access/permissions denied, that's the most common case: Export-WindowsDriver requires an elevated (administrator) PowerShell session to fully read the driver store." }

                @{ Id      = 'hw-manually-disabled-devices'
                   Label   = "Manually disabled devices"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$disabled = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -eq 22 }
if ($disabled) { $disabled | Select-Object Name,DeviceID | Format-Table -AutoSize } else { Write-Host 'No manually disabled device detected.' -ForegroundColor Green }
'@
                   Desc    = "Lists devices intentionally disabled in Device Manager (error code 22 = CM_PROB_DISABLED), distinct from devices actually failing or with a missing driver already covered by 'Devices in error'. Avoids confusing an intentional disable (webcam, unused Bluetooth, etc.) with a real hardware problem."
                   Help    = "Get-PnpDevice's Status field (used by 'Devices in error' above) groups several very different situations under the single value 'Error': a driver actually missing or failing, AND a device simply disabled by hand - which can raise a false alarm when everything is perfectly normal.`n`nThis command directly queries the Win32_PnPEntity CIM class and its ConfigManagerErrorCode field, more precise than Get-PnpDevice's simplified Status: code 22 specifically means 'CM_PROB_DISABLED' (intentionally disabled device), to be distinguished from other codes like 28 (driver not installed) or 31 (driver loaded but device refusing to start), which stay covered by 'Devices in error'.`n`nTypically useful after intentionally disabling a webcam, a secondary network card, or an unused Bluetooth adapter via Device Manager: this command confirms it is indeed a recorded intentional disable, without confusing it with an actual failure." }

                @{ Id      = 'hw-devices-on-a-microsoft-driver'
                   Label   = "Devices on a Microsoft driver"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $classes = @('Display','Net','MEDIA','HDC','SCSIAdapter'); $exclusions = 'WAN Miniport|Wi-Fi Direct Virtual Adapter|Kernel Debug Network Adapter|Storage Spaces Controller|Streaming Service Proxy|ISATAP Adapter|Teredo Tunneling|6to4 Adapter|RAS Async Adapter|Hyper-V Virtual|Virtual WiFi Miniport|Bluetooth Device \(Personal Area Network\)'; $drivers = Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop | Where-Object { $_.DriverProviderName -eq 'Microsoft' -and $classes -contains $_.DeviceClass -and $_.DeviceName -notmatch $exclusions }; if ($drivers) { $drivers | Select-Object DeviceName,DeviceClass,DriverVersion | Format-Table -AutoSize -Wrap } else { Write-Host 'No physical device (graphics, network, audio, storage) is running on a generic Microsoft driver - all use a specific vendor driver.' -ForegroundColor Green } } catch { Write-Host 'Unable to query Win32_PnPSignedDriver.' -ForegroundColor Red }
'@
                   Desc    = "Looks for PHYSICAL graphics, network, audio, or storage devices (classes Display/Net/MEDIA/HDC/SCSIAdapter) currently running on a driver provided by Microsoft rather than the hardware's vendor. Virtual system adapters (WAN Miniport for VPN, Wi-Fi Direct, Storage Spaces, etc.) are excluded from the result: they are Microsoft by nature and never have a vendor driver, their presence would just be noise with no diagnostic value. A different signal from 'Devices in error': the hardware works, but potentially in a degraded mode (reduced features, lower performance) for lack of the specific driver installed."
                   Help    = "Every installed driver declares a provider (DriverProviderName) in its metadata - generally the manufacturer's name (NVIDIA, Realtek, Intel...) for a hardware-specific driver, or Microsoft for the generic drivers natively built into Windows (used by default when no specific driver is installed, or temporarily right after a Windows reinstall before manually installing vendor drivers).`n`nThis command deliberately targets hardware classes where a specific vendor driver generally brings a real functional benefit (Display = graphics card, Net = network, MEDIA = audio, HDC/SCSIAdapter = storage controllers) rather than every device - a mouse or keyboard running on a generic Microsoft driver is perfectly normal and comes with no limitation, unlike a graphics card, which would then lose full 3D acceleration, fan control, overclocking, etc.`n`nAn exclusion list further filters out the purely virtual adapters and controllers that Windows creates itself and which, by design, never have a vendor driver to install: WAN Miniports (virtual VPN/dial-up protocol stacks), the Wi-Fi Direct adapter, the kernel debug adapter, the Storage Spaces controller, the streaming service proxy, and IPv6 tunnels (ISATAP, Teredo, 6to4). Without this filter, these normal, ubiquitous system devices would have drowned out any genuinely useful signal under a long list with no diagnostic value.`n`nAn important nuance: Microsoft showing up here is not automatically a problem to fix. Some devices, notably some standard AHCI/NVMe storage controllers, are deliberately handled by the generic Microsoft driver even on a healthy install, that driver being perfectly sufficient and sometimes more stable than certain vendor alternatives. This is mostly worth checking for the GPU (cross-reference with 'NVIDIA GPU status (nvidia-smi)' or 'Detected GPUs' earlier in this catalog) and the physical network card, where the performance and feature gap between generic and vendor driver is generally most visible." }

            )
        }
        @{
            Name = 'Quick security'
            Commands = @(
                @{ Id      = 'sec-windows-defender-status'
                   Label   = "Windows Defender status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-MpComputerStatus | Format-List AntivirusEnabled,RealTimeProtectionEnabled,AntivirusSignatureLastUpdated,QuickScanAge
'@
                   Desc    = "Quick view of Windows Defender's status (protection active, last signature date, last quick scan age), without running a full security audit." }

                @{ Id      = 'sec-is-smbv1-active'
                   Label   = "Is SMBv1 active?"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $smb = Get-SmbServerConfiguration -ErrorAction Stop; $state = if ($smb.EnableSMB1Protocol) { 'ACTIVE - obsolete and vulnerable protocol (EternalBlue/WannaCry), disable unless there is an explicit need with very old hardware' } else { 'Inactive (recommended state)' }; Write-Host ('SMBv1: ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Unable to check SMBv1 state (Get-SmbServerConfiguration unavailable).' -ForegroundColor Red }
'@
                   Desc    = "Checks whether the SMBv1 protocol is active on the machine - an obsolete file-sharing protocol, replaced by SMBv2/v3 long ago, and a major historical attack vector (EternalBlue, exploited by the WannaCry ransomware in 2017). Disabled by default since several Windows versions, but may have been manually re-enabled for compatibility with a very old NAS or network printer."
                   Help    = "SMBv1 dates back to the 1990s and suffers from known design weaknesses (no encryption, weak authentication, vulnerable to attacks like EternalBlue exploited by WannaCry and NotPetya in 2017). Windows 10/11 has disabled it by default for several years precisely for this reason.`n`nIf it shows up ACTIVE here, the most common cause is a prior manual re-enable to allow compatibility with an old network device (NAS, a very old network printer) that only supports this protocol - in that case, the risk is limited to the local network but remains real if other devices on the same network are compromised.`n`nThis command is read-only. To disable, the native command is Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol (requires a restart) - not included directly here as a precaution: a change that could potentially impact a network device currently in use deserves a manual check beforehand of what actually depends on it on the local network." }

                @{ Id      = 'sec-active-network-profile'
                   Label   = "Active network profile"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-NetConnectionProfile -ErrorAction Stop | Select-Object Name,InterfaceAlias,NetworkCategory | Format-Table -AutoSize } catch { Write-Host 'Unable to retrieve the network profile.' -ForegroundColor Red }
'@
                   Desc    = "Shows the network category (Public/Private/Domain) currently applied to each connected network interface. A 'Private' category on a network that should be 'Public' (cafe, hotel, airport Wi-Fi) exposes far more than necessary: active network discovery, simplified sharing, more permissive firewall rules - complementary to 'Active network shares' already present, which shows WHAT is shared without saying ON WHAT kind of network that share is visible."
                   Help    = "Windows applies different firewall and network discovery rules depending on the category assigned to each network the machine connects to:`n`n- Public: the most restrictive profile, meant for untrusted networks (public Wi-Fi, mobile hotspot). Network discovery disabled, file/printer sharing blocked by default, stricter firewall rules.`n`n- Private: meant for a trusted home or work network. Network discovery enabled, simplified sharing between devices on the same network.`n`n- Domain: automatically assigned on a corporate network with Active Directory, rules generally managed via GPO rather than manually.`n`nThe category is normally requested from the user on first connecting to a new network, but can end up incorrect if the answer was given by mistake, or if the network's nature changed without a new prompt (e.g. a personal router replaced by a mobile hotspot under the same remembered Wi-Fi network name).`n`nTo fix an incorrect category: Settings > Network & Internet > the network in question > toggle Public/Private. This command is read-only and changes nothing." }

                @{ Id      = 'sec-firewall-check'
                   Label   = "Firewall check"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetFirewallProfile | Select-Object Name,Enabled,DefaultInboundAction,DefaultOutboundAction | Format-Table -AutoSize
netsh advfirewall show allprofiles state
Get-Service MpsSvc | Select-Object Name,Status | Format-Table -AutoSize
'@
                   Desc    = "Checks the Windows Firewall's state on three levels: active profiles (Domain/Private/Public), the real default policy via netsh (more reliable than Get-NetFirewallProfile's 'NotConfigured', which can be misleading), and the status of the underlying MpsSvc service. All three must be consistent to confirm protection is genuinely active." }

                @{ Id      = 'sec-secure-boot-tpm-state'
                   Label   = "Secure Boot / TPM state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $sb = Confirm-SecureBootUEFI; Write-Host 'Secure Boot:' $sb } catch { Write-Host 'Secure Boot: not applicable (Legacy BIOS mode, not UEFI).' -ForegroundColor Yellow }
Get-Tpm | Select-Object TpmPresent,TpmReady,TpmEnabled | Format-Table -AutoSize
'@
                   Desc    = "Quickly checks Secure Boot and TPM status without running a full security audit. Clear message if the machine is in Legacy BIOS instead of a blocking error (Confirm-SecureBootUEFI fails on a non-UEFI system). TpmPresent = False signals the absence of an active or functional TPM chip on the machine - worth cross-referencing with a possible structural BitLocker FAIL if that's the case, rather than something to fix via this command alone." }

                @{ Id      = 'sec-2023-secure-boot-certificates-db-kek'
                   Label   = "2023 Secure Boot certificates (DB / KEK)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $sbEnabled = Confirm-SecureBootUEFI; Write-Host ('Secure Boot active: ' + $sbEnabled) -ForegroundColor Green; $dbText = [System.Text.Encoding]::ASCII.GetString((Get-SecureBootUEFI db).bytes); $db2023uefi = $dbText -match 'Microsoft UEFI CA 2023'; Write-Host ('DB contains Microsoft UEFI CA 2023 (third-party bootloaders): ' + $db2023uefi) -ForegroundColor Green; $db2023win = $dbText -match 'Windows UEFI CA 2023'; Write-Host ('DB contains Windows UEFI CA 2023 (Windows Boot Manager): ' + $db2023win) -ForegroundColor Green; $kekText = [System.Text.Encoding]::ASCII.GetString((Get-SecureBootUEFI KEK).bytes); $kek2023 = ($kekText -match 'KEK') -and ($kekText -match 'CA 2023'); Write-Host ('KEK contains Microsoft Corporation KEK 2K CA 2023: ' + $kek2023) -ForegroundColor Green } catch { Write-Host 'Secure Boot not active or not supported on this system (Legacy BIOS or Secure Boot disabled).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks in detail whether the THREE 2023 UEFI certificates (replacements for the 2011 certificates expiring between June and October 2026) are properly present in the Secure Boot DB and KEK databases. Complementary to 'Secure Boot / TPM state': that one just confirms whether Secure Boot is active, this one precisely checks which trusted certificates are registered. Clear message if Secure Boot is not active or not supported, instead of a blocking error."
                   Help    = "Context: in 2026 Microsoft is renewing three Secure Boot certificates issued in 2011, which expire on different dates:`n- Microsoft Corporation KEK CA 2011 (June 24, 2026) - authorizes DB/DBX updates`n- Microsoft Corporation UEFI CA 2011 (June 27, 2026) - signs third-party bootloaders/option ROMs`n- Microsoft Windows Production PCA 2011 (October 19, 2026) - signs the Windows Boot Manager itself (the most critical of the three)`n`nWithout updating to the corresponding 2023 certificates, a machine keeps booting normally, but risks no longer being able to receive future boot-related security updates - a state Microsoft itself describes as 'degraded security'.`n`nWhat this command precisely checks, one line per certificate:`n- DB must contain 'Microsoft UEFI CA 2023' (replaces UEFI CA 2011, third-party bootloaders)`n- DB must ALSO contain 'Windows UEFI CA 2023' (replaces Production PCA 2011, Windows Boot Manager - not to be confused with the previous one, very similar names but distinct certificates)`n- KEK must contain 'Microsoft Corporation KEK 2K CA 2023' (replaces KEK CA 2011)`n`nIf any check returns 'False', the corresponding update hasn't happened on this machine yet. Generally applied automatically by Windows Update if the firmware allows it, but some older firmware requires manual action from the manufacturer." }

                @{ Id      = 'sec-bitlocker-status'
                   Label   = "BitLocker status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-BitLockerVolume | Select-Object MountPoint,VolumeStatus,ProtectionStatus,EncryptionPercentage | Format-Table -AutoSize
'@
                   Desc    = "Shows the BitLocker encryption status of each volume (protected/unprotected, encryption percentage). Useful for a quick security audit - the result varies widely from machine to machine depending on the presence of a functional TPM." }

                @{ Id      = 'sec-local-accounts-and-administrators'
                   Label   = "Local accounts and administrators"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-LocalUser | Select-Object Name,Enabled,LastLogon | Format-Table -AutoSize
Get-LocalGroupMember -SID 'S-1-5-32-544' | Select-Object Name,PrincipalSource | Format-Table -AutoSize
'@
                   Desc    = "Lists local accounts (enabled/disabled, last logon) then the members of the Administrators group via its fixed SID (S-1-5-32-544) rather than its localized name - so it works identically on an English- or French-language Windows machine. Checks that no unexpected account has admin rights." }

                @{ Id      = 'sec-failed-logon-attempts'
                   Label   = "Failed logon attempts"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='Security';Id=4625} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No failed logon attempt found in the Security log.' -ForegroundColor Green } else { Write-Host ('Unable to read the event log: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Lists the last 10 failed logon attempts (event 4625 from the Security log). Complementary to 'Local accounts and administrators': that one shows who has access, this one shows who tried and failed - a simple indicator of a local brute-force attempt. Clear message if the log has no matching event, instead of a blocking error." }

                @{ Id      = 'sec-defender-asr-rules-status'
                   Label   = "Defender ASR rules status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$asr = Get-MpPreference
if ($asr.AttackSurfaceReductionRules_Ids) { $actionLegend = @{ '0'='Disabled'; '1'='Block'; '2'='Audit mode (log only, nothing blocked)'; '6'='Warn (blocked with a user bypass option)' }; $ruleNames = @{ '01443614-cd74-433a-b99e-2ecdc07bfc25'='Block executable files from running unless they meet a prevalence, age, or trusted list criterion'; '26190899-1602-49e8-8b27-eb1d0a1ce869'='Block Office communication application from creating child processes'; '33ddedf1-c6e0-47cb-833e-de6133960387'='Block rebooting machine in Safe Mode (preview)'; '3b576869-a4ec-4529-8536-b80a7769e899'='Block Office applications from creating executable content'; '56a863a9-875e-4185-98a7-b882c64b5ce5'='Block abuse of exploited vulnerable signed drivers'; '5beb7efe-fd9a-4556-801d-275e5ffc04cc'='Block execution of potentially obfuscated scripts'; '75668c1f-73b5-4cf0-bb93-3ecf5cb7cc84'='Block Office applications from injecting code into other processes'; '7674ba52-37eb-4a4f-a9a1-f0f9a1619a2c'='Block Adobe Reader from creating child processes'; '92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b'='Block Win32 API calls from Office macros'; '9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2'='Block credential stealing from the Windows local security authority subsystem (lsass.exe)'; 'b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4'='Block untrusted and unsigned processes that run from USB'; 'be9ba2d9-53ea-4cdc-84e5-9b1eeee46550'='Block executable content from email client and webmail'; 'c0033c00-d16d-4114-a5a0-dc9b3a7d2ceb'='Block use of copied or impersonated system tools (preview)'; 'c1db55ab-c21a-4637-bb3f-a12568109d35'='Use advanced protection against ransomware'; 'd1e49aac-8f56-4280-b9ba-993a6d77406c'='Block process creations originating from PSExec and WMI commands'; 'd3e037e1-3eb8-44c8-a917-57927947596d'='Block JavaScript or VBScript from launching downloaded executable content'; 'd4f940ab-401b-4efc-aadc-ad5f3c50688a'='Block all Office applications from creating child processes'; 'e6db77e5-3df2-4cf1-b95a-636979351e5b'='Block persistence through WMI event subscription' }; for ($i = 0; $i -lt $asr.AttackSurfaceReductionRules_Ids.Count; $i++) { $id = $asr.AttackSurfaceReductionRules_Ids[$i]; $idKey = $id.ToLower(); $action = [string]$asr.AttackSurfaceReductionRules_Actions[$i]; $actionLabel = if ($actionLegend.ContainsKey($action)) { $actionLegend[$action] } else { 'Unknown' }; $ruleName = if ($ruleNames.ContainsKey($idKey)) { $ruleNames[$idKey] } else { 'Unlisted rule (GUID: ' + $id + ')' }; Write-Host ($ruleName + ' : ' + $actionLabel + ' (code ' + $action + ')') } } else { Write-Host 'No ASR (Attack Surface Reduction) rule configured on this machine.' -ForegroundColor Yellow }
'@
                   Desc    = "Shows the status of Windows Defender's ASR (Attack Surface Reduction) rules: for each configured rule, its name and current action (Disabled/Block/Audit mode/Warn). Complementary to 'Windows Defender status' and 'Firewall check': ASR rules block precise behaviors (Office macros launching code, credential theft from LSASS, etc.), a layer nothing else in the catalog covered until now. Clear message if no rule is configured, instead of an empty table."
                   Help    = "ASR (Attack Surface Reduction) rules are a set of 19 rules predefined by Microsoft (18 listed here, the 19th - Block Webshell creation for Servers - only applies to Exchange servers), each identified on the system side by a fixed GUID rather than a readable name. This command translates each GUID encountered into its name via a lookup table verified against the official Microsoft documentation (Attack surface reduction rules reference). If a GUID unknown to this table shows up (a new rule added by Microsoft since), it is shown as-is with the label 'Unlisted rule' instead of silently failing.`n`nMeaning of the displayed action codes:`n- 0 = Disabled (rule present but inactive)`n- 1 = Block (the action is prevented)`n- 2 = Audit mode (nothing is blocked, only logged to Event Viewer - useful for testing a rule before turning on real blocking)`n- 6 = Warn (blocked by default, with an option for the user to force a bypass via a notification)`n`nOn a consumer machine (outside Defender for Endpoint / corporate GPO), it's perfectly normal for no rule to be configured by default - the corresponding message shows up instead of an empty table, without this being an anomaly to fix." }

                @{ Id      = 'sec-uac-status'
                   Label   = "UAC status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $uac = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction Stop; $luaState = if ($uac.EnableLUA -eq 1) { 'Active' } else { 'INACTIVE - UAC completely disabled (strongly discouraged)' }; Write-Host ('EnableLUA (UAC active): ' + $luaState) -ForegroundColor Cyan; $key = [string]$uac.ConsentPromptBehaviorAdmin + '-' + [string]$uac.PromptOnSecureDesktop; $level = switch ($key) { '2-1' { 'Always notify (the slider''s highest level)' } '5-1' { 'Notify only when an app tries to make changes - Windows default setting' } '5-0' { 'Notify only when an app tries to make changes, without dimming the desktop' } '0-0' { 'Never notify (the lowest level - strongly discouraged)' } default { 'Non-standard combination (ConsentPromptBehaviorAdmin=' + $uac.ConsentPromptBehaviorAdmin + ', PromptOnSecureDesktop=' + $uac.PromptOnSecureDesktop + ')' } }; Write-Host ('UAC slider level: ' + $level) -ForegroundColor Cyan } catch { Write-Host 'UAC registry key not found (EnableLUA defaults to active on a standard Windows install).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks whether UAC (User Account Control) is active (EnableLUA) and identifies the exact configured slider level (Always notify / Notify only on changes / same without dimming the desktop / Never notify), by combining ConsentPromptBehaviorAdmin and PromptOnSecureDesktop rather than a single isolated value that would be ambiguous. Clear message if the registry key doesn't exist (UAC active by default in that case), instead of a blocking error."
                   Help    = "UAC relies on two distinct registry keys under HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System, and the level shown by the Control Panel slider is actually a COMBINATION of the two, not a single value:`n`n- EnableLUA: the global toggle (1=active, 0=UAC entirely disabled - the machine then runs permanently with full admin rights, with no confirmation prompt at all, even for malicious software).`n`n- ConsentPromptBehaviorAdmin + PromptOnSecureDesktop: together, these two values determine which of the 4 UAC slider positions is active:`n  - 2/1 = Always notify (highest position)`n  - 5/1 = Notify only when an app tries to make changes, desktop dimmed (Windows' default setting)`n  - 5/0 = Same level as default but WITHOUT dimming the desktop (the secure/dimmed desktop normally prevents malware from simulating an automatic click on the UAC dialog - removing it slightly reduces this protection)`n  - 0/0 = Never notify (lowest position, practically equivalent to EnableLUA=0 for applications in practice, even though UAC technically stays active)`n`nIf the combination found matches none of the 4 standard slider positions, the command shows it as-is rather than forcing an approximate match - a rare situation, generally the sign of a manual registry edit rather than one made through the Control Panel." }

                @{ Id      = 'sec-exploit-protection-system-mitigations'
                   Label   = "Exploit Protection (system mitigations)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $m = Get-ProcessMitigation -System -ErrorAction Stop; Write-Host ('DEP (Data Execution Prevention): ' + $m.DEP.Enable) -ForegroundColor Cyan; Write-Host ('SEHOP: ' + $m.SEHOP.Enable) -ForegroundColor Cyan; Write-Host ('CFG (Control Flow Guard): ' + $m.CFG.Enable) -ForegroundColor Cyan; Write-Host ('ASLR BottomUp: ' + $m.ASLR.BottomUp) -ForegroundColor Cyan; Write-Host ('ASLR ForceRelocateImages: ' + $m.ASLR.ForceRelocateImages) -ForegroundColor Cyan; Write-Host ('ASLR HighEntropy: ' + $m.ASLR.HighEntropy) -ForegroundColor Cyan } catch { Write-Host 'Unable to retrieve Exploit Protection settings (Get-ProcessMitigation unavailable).' -ForegroundColor Red }
'@
                   Desc    = "Shows Exploit Protection's main system mitigations (DEP, SEHOP, CFG, ASLR in its three variants) as globally configured for the machine. Complementary to Defender's ASR rules already present: ASR blocks precise application behaviors, Exploit Protection acts at a lower level, on the memory mechanisms exploited by most vulnerability-exploitation techniques, independently of any signature or behavioral rule."
                   Help    = "Exploit Protection (formerly EMET, natively built into Windows Defender since Windows 10) applies a set of operating-system-level mitigations that make exploiting memory vulnerabilities (buffer overflow, heap corruption, etc.) structurally harder, regardless of the exact nature of the malware or vulnerability exploited:`n`n- DEP (Data Execution Prevention): prevents code execution from memory regions marked as data-only - the oldest and most fundamental mitigation, active by default for a long time.`n`n- SEHOP: protects the structured exception handling chain against hijacking, a classic exploitation technique on 32-bit systems.`n`n- CFG (Control Flow Guard): checks at runtime that indirect function calls point to a legitimate destination known at compile time, strongly complicating execution-flow hijacking techniques (ROP/JOP).`n`n- ASLR (Address Space Layout Randomization, three variants): randomizes the memory location of code and data on every run, preventing an attacker from predicting in advance where a function or structure to target sits.`n`nA value of 'NOTSET' for a setting does not mean disabled: it indicates that no explicit system-level configuration has been applied, and that Windows' default behavior (generally active for most of these mitigations on modern systems) silently applies. An explicit 'OFF' value, on the other hand, would be the sign of a deliberate disabling, potentially problematic if unintentional." }

                @{ Id      = 'sec-active-network-shares'
                   Label   = "Active network shares"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-SmbShare -ErrorAction Stop | Select-Object Name,Path,@{N='Type';E={if ($_.Special) { 'Administrative (cache, system)' } else { 'User share' }}} | Format-Table -AutoSize } catch { Write-Host 'Unable to retrieve the SMB share list.' -ForegroundColor Red }
'@
                   Desc    = "Lists all active SMB shares on the machine (manually created user shares and default administrative shares like C`$, ADMIN`$, IPC`$), with their local path. A quick audit of what's exposed on the local network, absent from the catalog until now - worth checking in particular on a machine that shouldn't normally be sharing anything."
                   Help    = "Windows automatically creates several hidden administrative shares at startup (marked Administrative in the Type column): C`$ (root of each drive), ADMIN`$ (Windows folder), IPC`$ (inter-process communication). These shares are normal on any standard Windows install, accessible only by an administrator account of the domain/machine, and are not an anomaly to fix - disabling them breaks remote administration features (MMC management, software deployment, etc.).`n`nWhat's worth attention are shares marked User share: any folder deliberately shared (or by an application, a game, network backup software...) shows up here with its exact local path. On a machine that shouldn't normally be sharing anything on the network, the presence of an unexpected user share is worth investigating - either a share created deliberately and forgotten, or installed by third-party software without it being obvious at first glance." }

                @{ Id      = 'sec-lsa-protection-runasppl'
                   Label   = "LSA Protection (RunAsPPL)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $lsa = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -ErrorAction Stop; $val = $lsa.RunAsPPL; $state = if ($null -eq $val -or $val -eq 0) { 'INACTIVE - LSASS not protected against credential extraction (not recommended)' } elseif ($val -eq 1) { 'Active' } elseif ($val -eq 2) { 'Active with UEFI lock (reinforced protection, cannot be disabled remotely)' } else { 'Non-standard value (' + $val + ')' }; Write-Host ('RunAsPPL (LSASS protection): ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Unable to read the LSA registry key.' -ForegroundColor Red }
'@
                   Desc    = "Checks whether LSA Protection (RunAsPPL) is active, which turns the LSASS process into a protected process (PPL) preventing even an administrator account from injecting code into it or extracting its memory content directly. A direct complement to the ASR rule 'Block credential stealing from LSASS' already present: ASR blocks a typical attack behavior, RunAsPPL protects the process itself at the kernel level, an independent and more fundamental layer."
                   Help    = "LSASS (Local Security Authority Subsystem Service) is the process that manages the active session's credentials in memory (password hashes, Kerberos tickets...) - a classic prime target for credential-extraction tools (Mimikatz and equivalents), even with local administrator privileges that are normally enough to read any process's memory.`n`nRunAsPPL turns LSASS into a protected process (Protected Process Light): only other processes that are also protected and signed by a specific trusted publisher can then interact with its memory, which structurally blocks most extraction tools even when run with full administrator privileges.`n`nThree possible states:`n- 0 or absent: protection inactive (Windows' historical default behavior, still the case on many installs).`n- 1: protection active, but can be disabled via the registry by an administrator (including by malware with sufficient privileges).`n- 2: protection active with UEFI lock - the value is then also stored in firmware and can no longer be disabled simply by editing the registry, even with full administrator privileges; requires physical access and a dedicated tool to disable it.`n`nEnabling this protection can occasionally prevent certain older third-party drivers or security software from working correctly if they expect to interact directly with LSASS - worth testing before wide deployment if third-party security software is used alongside Defender." }

                @{ Id      = 'sec-credential-guard-active'
                   Label   = "Credential Guard active?"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace 'root\Microsoft\Windows\DeviceGuard' -ErrorAction Stop; if ($dg.SecurityServicesRunning -contains 1) { Write-Host 'Credential Guard: ACTIVE' -ForegroundColor Green } else { Write-Host 'Credential Guard: INACTIVE' -ForegroundColor Yellow; Write-Host 'Normal state on a personal machine not joined to a domain - see the ? button for details.' -ForegroundColor Yellow } } catch { Write-Host 'Unable to query Win32_DeviceGuard (WMI namespace absent, Windows Home edition, or feature not supported on this hardware).' -ForegroundColor Red }
'@
                   Desc    = "Checks whether Credential Guard is active. WARNING - an enterprise/domain-oriented feature: protects domain credentials (cached NTLM/Kerberos secrets) against theft by tools like Mimikatz, on a machine joined to a local Active Directory or Entra ID. On a personal machine with only local accounts (not joined to a domain), an INACTIVE state is normal, expected behavior, not an anomaly to fix - there simply are no domain credentials to protect in that context."
                   Help    = "Credential Guard isolates locally cached domain credentials - NTLM hashes, Kerberos tickets - inside a virtualized container (via VBS, the same foundation as HVCI already covered in the Performance category), to prevent an attacker who has already compromised the machine, even with full administrator privileges, from extracting them and pivoting to other machines on the same domain (pass-the-hash or pass-the-ticket style attacks).`n`nThis is a protection specifically designed for enterprise environments, where machines are joined to a local Active Directory or Entra ID (formerly Azure AD) and where Credential Guard is generally deployed and managed centrally via GPO or Intune, rather than enabled manually machine by machine.`n`nOn a personal machine using only local accounts or a Microsoft account, with no enterprise domain join, there simply are no cached domain credentials to protect - Credential Guard then has nothing concrete to secure. An INACTIVE state in this specific context is therefore normal default behavior for a consumer machine, not a weakness to fix - unlike, for example, LSA protection (RunAsPPL) just above in this same catalog, which stays relevant on any machine regardless of any notion of a domain.`n`nIf this command fails with an error message rather than showing an ACTIVE/INACTIVE status, the most common cause is the installed Windows edition: the Win32_DeviceGuard WMI class and Credential Guard itself are only available on the Pro, Enterprise, and Education editions of Windows - absent by design on Windows Home, even if the hardware would technically be compatible (VBS active, TPM present, etc.)." }

                @{ Id      = 'sec-autoplay-autorun-current-state'
                   Label   = "AutoPlay / AutoRun - current state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
try { $val = (Get-ItemProperty -Path $path -Name NoDriveTypeAutoRun -ErrorAction Stop).NoDriveTypeAutoRun; $state = switch ($val) { 255 { 'AutoRun disabled on all drive types (maximum explicit hardening)' } 145 { 'Windows default value (0x91) - AutoRun disabled on network drives only' } 0 { 'AutoRun allowed on all drive types (no explicit restriction)' } default { 'Non-standard value: ' + $val } }; Write-Host ('NoDriveTypeAutoRun = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'No NoDriveTypeAutoRun value explicitly set - refer to Windows'' native behavior (see the ? button for details), not manually hardened on this machine.' -ForegroundColor Yellow }
'@
                   Desc    = "Shows the current state of the NoDriveTypeAutoRun registry setting, which controls automatic opening/execution of removable media (USB drive, CD/DVD) as soon as it's inserted - both AutoRun (silent program execution, already blocked by default since Windows 7) and AutoPlay (automatic content opening or a dialog box, active by default on Windows 10/11 - see Help for the distinction). Absent or 0 = Windows default behavior (AutoPlay active); 255 (0xFF) = every automatic behavior explicitly disabled on all drive types, including automatic content opening."
                   Help    = "Two distinct mechanisms, often lumped together under the same generic term 'autorun':`n`n- AutoRun: automatic, silent execution of a program referenced in an autorun.inf file at the root of a media, with no user action at all. A major malware-propagation vector in the 2000s-2010s (the Conficker worm is the best-known example). Since Windows 7 (following a security update backported all the way to Vista SP1), this automatic execution is disabled by default on removable drives (USB sticks) - a native system protection, independent of the NoDriveTypeAutoRun registry key.`n`n- AutoPlay: a distinct behavior that stays active by default on Windows 10/11, independently of the AutoRun protection above. When media is inserted, Windows offers an action-choice dialog box, or directly opens the content in File Explorer if a default behavior has been configured (via Settings > Devices > AutoPlay, or via this same NoDriveTypeAutoRun key). This is what explains content automatically opening when a USB drive is inserted on an otherwise up-to-date Windows 10/11 machine: no contradiction with native AutoRun protection, which only blocks silent program execution, not a window opening.`n`nWhat this command precisely checks: the NoDriveTypeAutoRun value, a historically older mechanism driven by group policy (GPO), which lets you explicitly harden this behavior by disabling AutoPlay itself (not just AutoRun) for one or more drive types. A value of 255 (0xFF) cuts off AutoPlay notifications/automatic openings on every drive type, which concretely translates into no automatic opening at all when media is inserted, unlike Windows' default behavior described above. An absent value means no explicit hardening of this kind has been configured - AutoPlay then follows its default behavior (active), even though AutoRun (execution) stays natively protected." }

                @{ Id      = 'sec-scheduled-tasks-with-a-non-microsoft-author'
                   Label   = "Scheduled tasks with a non-Microsoft author"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.Author -notmatch '(?i)^Microsoft' } | Select-Object TaskName,TaskPath,Author,State | Sort-Object TaskPath,TaskName | Format-Table -AutoSize
'@
                   Desc    = "Lists scheduled tasks whose declared author doesn't start with Microsoft (including tasks with no author set), to quickly spot ones added by third-party software or, in the worst case, a malicious persistence mechanism. Complements 'Active scheduled tasks (excluding logon)' already present in this catalog: this one specifically filters on origin rather than active/inactive state."
                   Help    = "A scheduled task is one of the most common persistence mechanisms, both for legitimate software (automatic updates, a sync service, a manufacturer utility) and for malware seeking to automatically relaunch after a restart without going through more closely watched startup locations (the Startup folder, the registry Run key).`n`nThe Author field is set by the task's creator at creation time and is not verified or signed by Windows - malicious software could theoretically write any value there, including a string resembling 'Microsoft'. This command is therefore a quick sorting filter and a starting point for investigation, not definitive proof of legitimacy or malice on its own.`n`nA task with no author set (empty field) isn't necessarily suspicious: many legitimate third-party installers, especially older ones or ones created via schtasks.exe on the command line without the corresponding option, simply don't fill in this field. Conversely, the presence of a known publisher name consistent with software actually installed on the machine (visible for example in the list of installed programs) is a good sign of legitimacy. What deserves the most attention: an absent, generic, or inconsistent author name, combined with a task whose action path (visible in Task Scheduler, Actions tab) points to an executable in an unusual location (a temp folder, AppData with a random name, etc.)." }

                @{ Id      = 'sec-remote-desktop-rdp-state'
                   Label   = "Remote Desktop (RDP) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $reg = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -ErrorAction SilentlyContinue; $allowed = ($reg -and $reg.fDenyTSConnections -eq 0); Write-Host ('Remote Desktop connections: ' + $(if ($allowed) { 'ALLOWED' } else { 'BLOCKED' })) -ForegroundColor $(if ($allowed) { 'Yellow' } else { 'Green' }); $rules = @(Get-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -ErrorAction SilentlyContinue); if ($rules.Count -eq 0) { $rules = @(Get-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue) }; $active = @($rules | Where-Object { $_.Enabled -eq 'True' }); Write-Host ('Associated firewall rules active: ' + $active.Count + ' / ' + $rules.Count) -ForegroundColor Cyan; $svc = Get-Service -Name TermService -ErrorAction SilentlyContinue; $serviceState = if ($svc) { $svc.Status } else { 'not found' }; Write-Host ('TermService service: ' + $serviceState) -ForegroundColor Cyan } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Checks at a glance whether Remote Desktop connections are allowed (fDenyTSConnections registry key), how many associated firewall rules are active, and the state of the TermService service that carries the feature."
                   Help    = "Three complementary checks, since none of the three alone is enough to confirm RDP's real state on a machine:`n`nfDenyTSConnections (registry)`nThe main toggle: 0 = connections allowed, 1 (or absent depending on config) = blocked. This is the setting changed by the Windows Settings panel / group policy.`n`nFirewall rules`nEven with fDenyTSConnections at 0, a disabled firewall rule prevents any real inbound connection - the two need to be aligned for functional RDP access. Since the rule group's name is localized based on the system language, the command tries 'Remote Desktop' then 'Bureau a distance' as a fallback.`n`nTermService service`nThe underlying Windows service: even with correct config and rules, a stopped service prevents any connection.`n`nLEGEND (line 1): ALLOWED = RDP accessible in theory (confirm with the other two lines) - BLOCKED = RDP explicitly disabled at the system level, the most reliable way to close it completely. Since RDP is a frequently targeted attack vector (brute-force, exploits), a BLOCKED state is recommended on any machine where remote access isn't needed." }

                @{ Id      = 'sec-controlled-folder-access-state'
                   Label   = "Controlled Folder Access - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $pref = Get-MpPreference; $state = $pref.EnableControlledFolderAccess; $legend = switch ($state) { 0 { 'Disabled' } 1 { 'Active (blocks suspicious changes in protected folders)' } 2 { 'Audit mode (logs without blocking)' } default { 'Non-standard value (' + $state + ')' } }; Write-Host ('Controlled Folder Access: ' + $legend) -ForegroundColor Cyan; $folders = @($pref.ControlledFolderAccessProtectedFolders); Write-Host ('Additional protected folders configured: ' + $folders.Count) -ForegroundColor Cyan } catch { Write-Host ('Error (Defender module unavailable?): ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Checks the state of Controlled Folder Access, Windows Defender's anti-ransomware protection that blocks unauthorized changes in protected folders (Documents, Pictures, Desktop, etc. by default)."
                   Help    = "Controlled Folder Access monitors Windows' default protected folders (Documents, Pictures, Desktop, Music, Videos, Favorites) and blocks any application not explicitly allowed from trying to modify or encrypt files in them - the key protection against ransomware that encrypts personal documents.`n`nVALUE LEGEND:`n0 = Disabled (Windows' out-of-the-box default behavior).`n1 = Active - the protection genuinely blocks suspicious changes.`n2 = Audit mode - logs what would have been blocked, without actually blocking anything (useful for pre-identifying which legitimate applications to allow, before turning on full protection).`n`nThe 'additional protected folders' count shows whether folders have been added to the default list (e.g. a personal projects folder, a local network share).`n`nPoint of caution: once active, any legitimate application that modifies files in protected folders (less common text editors, some backup/sync tools, games that save to Documents) will need to be explicitly allowed via Windows Security > Virus & threat protection > Manage ransomware protection - otherwise its writes will be silently blocked." }

                @{ Id      = 'sec-enable-controlled-folder-access'
                   Label   = "Enable Controlled Folder Access"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try { Set-MpPreference -EnableControlledFolderAccess Enabled -ErrorAction Stop; Write-Host 'Controlled Folder Access enabled.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "WARNING: enables the Controlled Folder Access anti-ransomware protection (EnableControlledFolderAccess = Enabled). Can block unrecognized legitimate applications that write to protected folders (Documents, Pictures, Desktop, etc.) - worth testing before wide deployment across a fleet, or enable in audit mode first (not covered by this command) to identify which applications to allow beforehand."
                   Help    = "Applies Set-MpPreference -EnableControlledFolderAccess Enabled - refer to 'Controlled Folder Access - state' just above for the full detail of what this protection does and its possible side effects on existing applications.`n`nIf a legitimate application ends up blocked after enabling (a silent write failure to Documents/Pictures/Desktop typically), two options: add it to exceptions via Windows Security > Virus & threat protection > Manage ransomware protection > Allow an app through controlled folder access, or revert with the 'Disable Controlled Folder Access' command just below while you investigate." }

                @{ Id      = 'sec-disable-controlled-folder-access'
                   Label   = "Disable Controlled Folder Access"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try { Set-MpPreference -EnableControlledFolderAccess Disabled -ErrorAction Stop; Write-Host 'Controlled Folder Access disabled.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Disables the Controlled Folder Access protection (EnableControlledFolderAccess = Disabled). Typically used to work around a legitimate application being blocked while you investigate, or if this protection isn't wanted on the machine."
                   Help    = "Applies Set-MpPreference -EnableControlledFolderAccess Disabled - undoes the effect of 'Enable Controlled Folder Access'. Any additional protected-folder list previously configured (visible via 'Controlled Folder Access - state') isn't erased by this command, it's just inactive while the protection stays disabled - switching back to 'Enabled' later will re-enable it with the same list." }

                @{ Id      = 'sec-active-firewall-rules-summary'
                   Label   = "Active firewall rules summary"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $allRules = @(Get-NetFirewallRule -ErrorAction Stop); $active = @($allRules | Where-Object { $_.Enabled -eq 'True' }); $inbound = @($active | Where-Object { $_.Direction -eq 'Inbound' }); $outbound = @($active | Where-Object { $_.Direction -eq 'Outbound' }); $allowing = @($active | Where-Object { $_.Action -eq 'Allow' }); $blocking = @($active | Where-Object { $_.Action -eq 'Block' }); Write-Host ('Total rules: ' + $allRules.Count) -ForegroundColor Cyan; Write-Host ('Active rules: ' + $active.Count) -ForegroundColor Cyan; Write-Host ('  of which inbound: ' + $inbound.Count) -ForegroundColor Cyan; Write-Host ('  of which outbound: ' + $outbound.Count) -ForegroundColor Cyan; Write-Host ('  of which allow: ' + $allowing.Count) -ForegroundColor Cyan; Write-Host ('  of which block: ' + $blocking.Count) -ForegroundColor Cyan } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Counts active Windows firewall rules by direction (inbound/outbound) and by action (allow/block) - a complement to 'Firewall check' (which checks the Domain/Private/Public profiles and the default policy) by this time giving an overview at the level of the individual rules themselves."
                   Help    = "While 'Firewall check' answers the question 'is the firewall active and what is its default policy?', this command answers 'how many specific rules are currently active, and in which direction?'.`n`nParticularly useful for spotting drift over time on a given machine (e.g. an abnormally high number of allowed inbound rules compared to another machine in the same fleet, a possible sign of an application having opened ports unintentionally) - a comparison between several machines assumed to be identical is the most telling use case.`n`nThis command does not list the detail of each individual rule (the volume would be unreadable in the console window - several hundred rules typically exist on a standard Windows install, between system rules and ones added by installed applications): it only gives the totals. To inspect a specific rule, use Get-NetFirewallRule directly with a filter." }

                @{ Id      = 'sec-automatic-ipv6-tunnels-state'
                   Label   = "Automatic IPv6 tunnels - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Write-Host '=== Teredo ===' -ForegroundColor Cyan
netsh interface teredo show state
Write-Host
Write-Host '=== 6to4 ===' -ForegroundColor Cyan
netsh interface 6to4 show state
Write-Host
Write-Host '=== ISATAP ===' -ForegroundColor Cyan
netsh interface isatap show state
'@
                   Desc    = "Shows the state of the three automatic IPv6 transition tunnels (Teredo, 6to4, ISATAP). These mechanisms wrap IPv6 traffic inside IPv4 and can bypass network or DNS filtering that only watches the normal path: worth checking during a security audit. Read-only: nothing is modified."
                   Help    = "WHAT ARE THEY?`nTeredo, 6to4 and ISATAP are 'transition tunnels': they were designed to carry IPv6 traffic over a network that only supported IPv4, back when ISPs did not yet offer IPv6.`n`n- Teredo: created by Microsoft. Wraps IPv6 inside IPv4 UDP packets to cross a router/box (NAT), going through Microsoft servers (win1910.ipv6.microsoft.com). Historically used by some peer-to-peer games and Xbox Live.`n- 6to4: wraps IPv6 directly inside IPv4 (protocol 41). Only works if the PC has a PUBLIC IPv4 address directly on its adapter. A technique that is now abandoned.`n- ISATAP: intended for internal corporate IPv4 networks. It only activates if the name 'isatap' resolves on the local network.`n`nWHY DISABLE THEM?`n1) Needless attack surface: if your ISP already provides native IPv6 (the case with most recent boxes) or you do not need IPv6, these tunnels serve no purpose.`n2) Filtering bypass: traffic wrapped in a tunnel can slip past a firewall, a DNS filter (a filtering service, Pi-hole...) or a monitoring tool that only watches the normal path.`n3) Exposure: Teredo lets inbound connections cross the NAT of the router, which then no longer acts as a de facto barrier. Only the Windows firewall still protects the PC.`n4) Hijacking: a spoofed 'isatap' name on a network, or an unmanaged 6to4 relay, can be used to route traffic through a point controlled by a third party.`n`nHOW TO READ THE RESULT:`n- Teredo: 'Type : disabled' and 'State : offline' = fully inactive. Any other type (client, enterpriseclient...) means the tunnel may be active.`n- 6to4: 'disabled' = inactive. 'default' = Windows decides on its own; in practice it only activates if the PC has a public IPv4 address directly on the adapter, which is not the case behind a typical home router.`n- ISATAP: 'disabled' = inactive. 'default' = Windows decides on its own; it only activates if the name 'isatap' resolves on the network (typical of a corporate network, not a home one).`n`nA 'default' state on 6to4/ISATAP is therefore not alarming behind a home router, but it can be switched to 'disabled' with 'Disable automatic IPv6 tunnels' just below.`n`nNative IPv6 (the one provided by your ISP) is a different thing: it is NOT affected by these three tunnels and is not covered by this command." }

                @{ Id      = 'sec-disable-automatic-ipv6-tunnels'
                   Label   = "Disable automatic IPv6 tunnels"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
Write-Host 'Disabling Teredo, 6to4 and ISATAP...' -ForegroundColor Cyan
$failed = @()
foreach ($tunnel in 'teredo', '6to4', 'isatap') {
    netsh interface $tunnel set state disabled
    if ($LASTEXITCODE -ne 0) { $failed += $tunnel }
}
Write-Host
Write-Host 'Resulting state:' -ForegroundColor Cyan
netsh interface teredo show state
netsh interface 6to4 show state
netsh interface isatap show state
if ($failed.Count -gt 0) { Write-Host ('netsh reported a failure for: ' + ($failed -join ', ') + '. These tunnels may still be enabled.') -ForegroundColor Red }
else { Write-Host 'netsh accepted all three changes (see the state above).' -ForegroundColor Green }
'@
                   Desc    = "WARNING: disables the three automatic IPv6 transition tunnels (Teredo, 6to4, ISATAP) via netsh, then displays the resulting state. Native IPv6 from your ISP keeps working. Reversible: see the help (?). Run 'Automatic IPv6 tunnels - state' first to see where you stand."
                   Help    = "Applies 'netsh interface teredo set state disabled', 'netsh interface 6to4 set state disabled' and 'netsh interface isatap set state disabled'. Needs administrator rights, which the toolbox already has since it self-elevates at startup. Takes effect immediately, no restart needed.`n`nWhy disable these tunnels: see the help of 'Automatic IPv6 tunnels - state' (needless attack surface, possible bypass of a firewall or DNS filter, exposure behind the NAT, hijacking risks).`n`nIMPACT: none on a normal home or office connection, with native IPv6 or plain IPv4. Only an unusual setup that relies on a tunnel (a corporate DirectAccess/ISATAP network, or a legacy Teredo-based peer-to-peer game on an IPv4-only line) could notice the change.`n`nTO UNDO, run in an administrator console:`nnetsh interface teredo set state default`nnetsh interface 6to4 set state default`nnetsh interface isatap set state default`n`nTeredo may also be restricted by a Windows policy or a previous tweak, in which case 'default' will not bring it back; that is expected.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'sec-legacy-name-resolution-llmnr-netbios-mdns'
                   Label   = "Legacy name resolution (LLMNR / NetBIOS / mDNS) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $dns = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'; Write-Host '=== LLMNR ===' -ForegroundColor Cyan; $mc = $null; if (Test-Path $dns) { $mc = (Get-ItemProperty -Path $dns -ErrorAction SilentlyContinue).EnableMulticast }; if ($mc -eq 0) { Write-Host 'LLMNR: DISABLED by policy (EnableMulticast = 0)' -ForegroundColor Green } elseif ($null -eq $mc) { Write-Host 'LLMNR: ENABLED (no policy set - Windows default)' -ForegroundColor Yellow } else { Write-Host ('LLMNR: ENABLED, EnableMulticast = ' + $mc) -ForegroundColor Yellow }; Write-Host ''; Write-Host '=== mDNS ===' -ForegroundColor Cyan; $md = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' -Name EnableMDNS -ErrorAction SilentlyContinue).EnableMDNS; if ($md -eq 0) { Write-Host 'mDNS: DISABLED (EnableMDNS = 0)' -ForegroundColor Green } elseif ($null -eq $md) { Write-Host 'mDNS: ENABLED (no value set - Windows default)' -ForegroundColor Yellow } else { Write-Host ('mDNS: ENABLED, EnableMDNS = ' + $md) -ForegroundColor Yellow }; Write-Host ''; Write-Host '=== NetBIOS over TCP/IP (per adapter) ===' -ForegroundColor Cyan; $adapters = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE'); foreach ($c in $adapters) { $v = $c.TcpipNetbiosOptions; $txt = switch ($v) { 0 { 'default (follows DHCP, usually ENABLED)' } 1 { 'ENABLED' } 2 { 'DISABLED' } default { 'unknown value: ' + $v } }; $col = 'Yellow'; if ($v -eq 2) { $col = 'Green' }; Write-Host ($c.Description + ' : ' + $txt) -ForegroundColor $col }; if ($adapters.Count -eq 0) { Write-Host 'No active IP adapter found.' -ForegroundColor Gray } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Shows whether the three legacy local name-resolution mechanisms are active: LLMNR, mDNS and NetBIOS over TCP/IP (per adapter). They let any machine on the local network answer name lookups, which attackers abuse to capture credentials. Read-only: nothing is modified."
                   Help    = "WHAT ARE THEY?`nWhen DNS cannot resolve a name, Windows falls back to older protocols that simply shout the question on the local network:`n- LLMNR (Link-Local Multicast Name Resolution): asks every machine on the LAN 'who is this name?'.`n- mDNS (multicast DNS): same idea, used by printers, Apple devices and casting gadgets.`n- NetBIOS over TCP/IP (NBT-NS): the very old Windows name service, still enabled by default on most adapters.`n`nWHY DISABLE THEM?`nThey have no authentication: any device on the same network (a guest on your Wi-Fi, a compromised smart gadget, a rogue laptop) can answer 'it is me' to a mistyped name or a leftover share. Windows then tries to sign in with the user's NTLM hash, which tools such as Responder capture, crack or relay. Turning these three off removes that whole family of attacks, and normal DNS keeps working.`n`nHOW TO READ THE RESULT:`n- LLMNR: 'DISABLED by policy' = good. 'ENABLED (Windows default)' = active.`n- mDNS: same logic, based on the EnableMDNS value.`n- NetBIOS: 'DISABLED' (green) = good. 'default (follows DHCP)' usually means ENABLED, because most routers do not turn it off.`n`nPurely informational. Use 'Disable LLMNR and NetBIOS over TCP/IP' and 'Disable mDNS' just below to turn them off ('Re-enable LLMNR and NetBIOS over TCP/IP' and 'Enable mDNS' undo them)." }

                @{ Id      = 'sec-disable-legacy-name-resolution-llmnr-netbios'
                   Label   = "Disable LLMNR and NetBIOS over TCP/IP"
                   OldLabels = @("Disable legacy name resolution (LLMNR / NetBIOS / mDNS)")
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $dns = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'
    if (-not (Test-Path $dns)) { New-Item -Path $dns -Force | Out-Null }
    Set-ItemProperty -Path $dns -Name EnableMulticast -Value 0 -Type DWord
    $now = (Get-ItemProperty -Path $dns -Name EnableMulticast).EnableMulticast
    if ($now -eq 0) {
        Write-Host 'LLMNR disabled (EnableMulticast = 0).' -ForegroundColor Green
    } else {
        Write-Host ('LLMNR: EnableMulticast is ' + $now + ' - the change was not applied.') -ForegroundColor Red
    }
    $adapters = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE')
    foreach ($c in $adapters) {
        $r = Invoke-CimMethod -InputObject $c -MethodName SetTcpipNetbios -Arguments @{ TcpipNetbiosOptions = [uint32]2 }
        if ($r.ReturnValue -ne 0 -and $r.ReturnValue -ne 1) { Write-Host ('NetBIOS: failed on ' + $c.Description + ' (' + $r.ReturnValue + ')') -ForegroundColor Red }
    }
    $done = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE' | Where-Object { $_.TcpipNetbiosOptions -eq 2 }).Count
    $color = 'Green'
    if ($done -lt $adapters.Count) { $color = 'Yellow' }
    Write-Host ('NetBIOS over TCP/IP disabled on ' + $done + ' of ' + $adapters.Count + ' active adapter(s).') -ForegroundColor $color
    Write-Host 'A restart is recommended for LLMNR to fully apply. mDNS is not touched (see Disable mDNS).' -ForegroundColor Yellow
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "WARNING: turns off LLMNR (policy value, restart recommended) and NetBIOS over TCP/IP on every active adapter. DNS and mDNS are not affected. May affect local discovery of old NAS devices and shares by bare name. Reversible: see 'Re-enable LLMNR and NetBIOS over TCP/IP' just below."
                   Help    = "Applies: LLMNR - policy value EnableMulticast = 0 under HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient (key created if missing), read back after writing. NetBIOS - SetTcpipNetbios(2) on every active IP adapter, then the state of each adapter is read back (a count 'N of M' is shown). Needs administrator rights, which the toolbox already has since it self-elevates at startup. NetBIOS changes immediately; LLMNR applies after a restart.`n`nIMPACT: none for normal Internet use, DNS is untouched. You may notice a change only if you rely on older local discovery: opening a very old NAS or share by bare name. Using the IP address or the full DNS name always keeps working. mDNS (network printers, AirPrint, Chromecast) is NOT touched by this command: see 'Disable mDNS' if you really want it.`n`nTO UNDO: run 'Re-enable LLMNR and NetBIOS over TCP/IP' (removes the policy value and puts NetBIOS back to each adapter's default).`n`nWhy disable them: see the help of 'Legacy name resolution (LLMNR / NetBIOS / mDNS) - state'.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'sec-reenable-llmnr-netbios'
                   Label   = "Re-enable LLMNR and NetBIOS over TCP/IP"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $dns = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'
    if ($null -ne (Get-ItemProperty -Path $dns -Name EnableMulticast -ErrorAction SilentlyContinue)) {
        Remove-ItemProperty -Path $dns -Name EnableMulticast
    }
    if ($null -eq (Get-ItemProperty -Path $dns -Name EnableMulticast -ErrorAction SilentlyContinue)) {
        Write-Host 'LLMNR back to the Windows default (EnableMulticast policy value removed).' -ForegroundColor Green
    } else {
        Write-Host 'The EnableMulticast policy value is still present - the change was not applied.' -ForegroundColor Red
    }
    $adapters = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE')
    foreach ($c in $adapters) {
        $r = Invoke-CimMethod -InputObject $c -MethodName SetTcpipNetbios -Arguments @{ TcpipNetbiosOptions = [uint32]0 }
        if ($r.ReturnValue -ne 0 -and $r.ReturnValue -ne 1) { Write-Host ('NetBIOS: failed on ' + $c.Description + ' (' + $r.ReturnValue + ')') -ForegroundColor Red }
    }
    $done = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE' | Where-Object { $_.TcpipNetbiosOptions -eq 0 }).Count
    $color = 'Green'
    if ($done -lt $adapters.Count) { $color = 'Yellow' }
    Write-Host ('NetBIOS over TCP/IP back to the adapter default on ' + $done + ' of ' + $adapters.Count + ' active adapter(s).') -ForegroundColor $color
    Write-Host 'A restart is recommended for LLMNR to fully apply.' -ForegroundColor Yellow
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Undoes 'Disable LLMNR and NetBIOS over TCP/IP': removes the EnableMulticast policy value (LLMNR back to the Windows default) and puts NetBIOS over TCP/IP back to each adapter's default setting (follows DHCP). Restart recommended. These are protocols considered insecure on untrusted networks: use this only if something needs them."
                   Help    = "Applies: LLMNR - the EnableMulticast policy value under HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient is removed ('not configured' = the Windows default) and its absence is checked. NetBIOS - SetTcpipNetbios(0) on every active IP adapter (0 = default, follows the DHCP server), then each adapter is read back and a count 'N of M' is shown. NetBIOS changes immediately; LLMNR applies after a restart.`n`nThe empty DNSClient policy key is left in place (harmless).`n`nCheck the result with 'Legacy name resolution (LLMNR / NetBIOS / mDNS) - state'." }

                @{ Id      = 'sec-disable-mdns'
                   Label   = "Disable mDNS"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
    Set-ItemProperty -Path $key -Name EnableMDNS -Value 0 -Type DWord
    $now = (Get-ItemProperty -Path $key -Name EnableMDNS).EnableMDNS
    if ($now -eq 0) {
        Write-Host 'mDNS disabled (EnableMDNS = 0).' -ForegroundColor Green
        Write-Host 'A restart is recommended for it to fully apply. Network printers found only through mDNS may need to be added by IP address; Enable mDNS restores the setting.' -ForegroundColor Yellow
    } else {
        Write-Host ('EnableMDNS is ' + $now + ' - the change was not applied.') -ForegroundColor Red
    }
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "WARNING: turns off mDNS (multicast DNS: EnableMDNS = 0, restart recommended). mDNS lets network printers and scanners, AirPrint/IPP devices, Apple devices and casting gadgets be found by name on the local network. Disabling it removes one family of local spoofing attacks, but a network printer that is only found through mDNS may stop being discovered. Reversible: 'Enable mDNS (EnableMDNS = 1)' just below."
                   Help    = "Sets the DWORD EnableMDNS = 0 under HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters (a setting of the DNS Client service) and reads it back. A restart is recommended.`n`nWHO NEEDS mDNS: network printers and scanners discovered by name ('Add a printer', names ending in .local), AirPrint/IPP Everywhere devices, Apple devices, Chromecast and similar. A printer already installed through an IP address or a WSD port normally keeps printing: what stops working is discovery and .local names.`n`nIf you own such devices, keep mDNS enabled. If something stops being discovered: run 'Enable mDNS (EnableMDNS = 1)'.`n`nThis value is not covered by an official Microsoft policy: check the effect on your own devices before relying on it." }

                @{ Id      = 'sec-enable-mdns'
                   Label   = "Enable mDNS (EnableMDNS = 1)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
    Set-ItemProperty -Path $key -Name EnableMDNS -Value 1 -Type DWord
    $now = (Get-ItemProperty -Path $key -Name EnableMDNS).EnableMDNS
    if ($now -eq 1) {
        Write-Host 'mDNS enabled (EnableMDNS = 1).' -ForegroundColor Green
        Write-Host 'A restart is recommended for it to fully apply. Network printers and .local names are discovered again once the restart is done.' -ForegroundColor Yellow
    } else {
        Write-Host ('EnableMDNS is ' + $now + ' - the change was not applied.') -ForegroundColor Red
    }
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Turns mDNS back on (EnableMDNS = 1, restart recommended): network printers, AirPrint devices and .local names are discovered again. Use it to undo 'Disable mDNS'. The value is set explicitly to 1 (not deleted) and read back."
                   Help    = "Sets the DWORD EnableMDNS = 1 under HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters and reads it back. A restart is recommended.`n`nWhy a value of 1 and not a deletion: the 'Legacy name resolution (LLMNR / NetBIOS / mDNS) - state' command then shows 'ENABLED, EnableMDNS = 1' instead of an inferred default. If you prefer to leave Windows decide, delete the value instead (Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' -Name EnableMDNS)." }

                @{ Id      = 'sec-defender-in-depth-tamper-pua-cloud-exclusions'
                   Label   = "Defender in depth (Tamper, PUA, cloud, exclusions)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $s = Get-MpComputerStatus; $p = Get-MpPreference; Write-Host '=== Core protections ===' -ForegroundColor Cyan; $items = @(@('Real-time protection', $s.RealTimeProtectionEnabled), @('Behavior monitoring', $s.BehaviorMonitorEnabled), @('Tamper Protection', $s.IsTamperProtected), @('Network inspection (NIS)', $s.NISEnabled)); foreach ($i in $items) { $col = 'Red'; if ($i[1]) { $col = 'Green' }; Write-Host ($i[0] + ' : ' + $i[1]) -ForegroundColor $col }; Write-Host ('Running mode: ' + $s.AMRunningMode); $age = $s.AntivirusSignatureAge; $col = 'Green'; if ($age -gt 3) { $col = 'Red' }; Write-Host ('Signature age: ' + $age + ' day(s) (' + $s.AntivirusSignatureLastUpdated + ')') -ForegroundColor $col; Write-Host ''; Write-Host '=== Protection settings ===' -ForegroundColor Cyan; $pua = switch ([int]$p.PUAProtection) { 0 { 'Disabled' } 1 { 'Enabled' } 2 { 'Audit mode only' } default { 'Unknown' } }; $np = switch ([int]$p.EnableNetworkProtection) { 0 { 'Disabled' } 1 { 'Enabled' } 2 { 'Audit mode only' } default { 'Unknown' } }; $maps = switch ([int]$p.MAPSReporting) { 0 { 'Disabled' } 1 { 'Basic' } 2 { 'Advanced' } default { 'Unknown' } }; Write-Host ('PUA protection: ' + $pua); Write-Host ('Network Protection: ' + $np); Write-Host ('Cloud protection (MAPS): ' + $maps); Write-Host ''; Write-Host '=== Exclusions (Defender never scans these) ===' -ForegroundColor Cyan; foreach ($e in @(@('Excluded paths', $p.ExclusionPath), @('Excluded extensions', $p.ExclusionExtension), @('Excluded processes', $p.ExclusionProcess))) { $v = @($e[1] | Where-Object { $_ }); if ($v.Count -gt 0) { Write-Host ($e[0] + ' (' + $v.Count + ') :') -ForegroundColor Yellow; foreach ($x in $v) { Write-Host ('   ' + $x) } } else { Write-Host ($e[0] + ' : none') -ForegroundColor Green } } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Goes beyond the basic Defender status: real-time and behavior protection, Tamper Protection, running mode, signature age, PUA protection, Network Protection, cloud protection and, above all, the EXCLUSIONS list (paths, extensions and processes Defender never scans). Read-only."
                   Help    = "WHY THIS MATTERS`nA healthy 'real-time protection: True' is not enough. Malware and careless installers often add Defender EXCLUSIONS so their files are never scanned, and attackers try to switch protections off. This command lists what is really configured.`n`nWHAT IS SHOWN`n- Real-time protection / Behavior monitoring / Network inspection: should all be True (green).`n- Tamper Protection: stops other programs, including malware, from turning Defender off. Should be True. It can only be changed from the Windows Security app, not by script.`n- Running mode: 'Normal' = Defender is the active antivirus. 'Passive' or 'EDR Block' = another security product has taken over.`n- Signature age: days since the last definition update (more than 3 days is flagged in red).`n- PUA protection (potentially unwanted apps): should be Enabled.`n- Network Protection: blocks connections to malicious domains. Enabled is best.`n- Cloud protection (MAPS): Basic or Advanced = cloud lookups active.`n- EXCLUSIONS - the key item. Every entry is a place Defender will NOT scan. Keep only those you added knowingly (a development folder, a game launcher...). An unknown entry, especially in a user profile, Temp or AppData folder, deserves investigation.`n`nThis command only reads. To enable PUA or Network Protection yourself, in an administrator console: Set-MpPreference -PUAProtection Enabled and Set-MpPreference -EnableNetworkProtection Enabled." }

                @{ Id      = 'sec-defender-threat-history-and-registered'
                   Label   = "Defender threat history and registered antivirus"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== Antivirus registered in Security Center ===' -ForegroundColor Cyan; try { $av = @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop); foreach ($a in $av) { $on = (($a.productState -band 0xF000) -eq 0x1000); $old = (($a.productState -band 0x00F0) -ne 0); $col = 'Green'; $state = 'ON'; if (-not $on) { $col = 'Yellow'; $state = 'OFF or snoozed' }; if ($old) { $state = $state + ' / signatures out of date' }; Write-Host ($a.displayName + ' : ' + $state) -ForegroundColor $col }; if ($av.Count -eq 0) { Write-Host 'No antivirus registered!' -ForegroundColor Red } } catch { Write-Host 'Security Center not available on this system.' -ForegroundColor Gray }; Write-Host ''; Write-Host '=== Defender threat detections (15 most recent) ===' -ForegroundColor Cyan; $det = @(Get-MpThreatDetection | Sort-Object InitialDetectionTime -Descending | Select-Object -First 15); if ($det.Count -eq 0) { Write-Host 'No threat detection recorded by Defender.' -ForegroundColor Green } else { $names = @{}; foreach ($t in @(Get-MpThreat)) { $names[$t.ThreatID] = $t.ThreatName }; foreach ($d in $det) { Write-Host ('' + $d.InitialDetectionTime + ' - ' + $names[$d.ThreatID] + ' - ' + ($d.Resources -join ' ; ')) -ForegroundColor Yellow } } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Lists the antivirus products registered in Windows Security Center (and whether each is on or out of date) and the 15 most recent threat detections recorded by Microsoft Defender. Read-only."
                   Help    = "REGISTERED ANTIVIRUS`nWindows Security Center lists every antivirus product that registered itself. You normally expect Microsoft Defender alone, or a single third-party product that took over from it. Two active products can conflict, and a name you do not recognize that you never installed is suspicious (rogue 'antivirus'). 'signatures out of date' means its definitions are old.`n`nTHREAT HISTORY`nThe 15 most recent detections with date, threat name and the affected resource (file, process, address). No detection is the normal, reassuring case. For each entry, check that the action succeeded: Windows Security > Protection history shows the details and lets you review or restore items.`n`nLIMITS`nThe history only contains what Defender recorded. It will not show threats handled by a third-party antivirus, nor anything that was never detected." }

                @{ Id      = 'sec-powershell-security-v2-logging-policy-state'
                   Label   = "PowerShell security (v2, logging, policy) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== PowerShell 2.0 (downgrade route) ===' -ForegroundColor Cyan; foreach ($n in 'MicrosoftWindowsPowerShellV2Root','MicrosoftWindowsPowerShellV2') { $x = $null; try { $x = Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction Stop } catch { }; if ($x) { $col = 'Green'; if ($x.State -eq 'Enabled') { $col = 'Red' }; Write-Host ($n + ' : ' + $x.State) -ForegroundColor $col } else { Write-Host ($n + ' : not present on this Windows build (removed)') -ForegroundColor Green } }; Write-Host ''; Write-Host '=== Logging policies ===' -ForegroundColor Cyan; $base = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell'; foreach ($e in @(@('Script Block Logging', 'ScriptBlockLogging', 'EnableScriptBlockLogging'), @('Module Logging', 'ModuleLogging', 'EnableModuleLogging'), @('Transcription', 'Transcription', 'EnableTranscripting'))) { $v = (Get-ItemProperty -Path ($base + '\' + $e[1]) -Name $e[2] -ErrorAction SilentlyContinue).($e[2]); if ($v -eq 1) { Write-Host ($e[0] + ' : ENABLED') -ForegroundColor Green } else { Write-Host ($e[0] + ' : not set by policy') -ForegroundColor Yellow } }; Write-Host ''; Write-Host '=== Execution policy (per scope) ===' -ForegroundColor Cyan; Get-ExecutionPolicy -List | Format-Table -AutoSize | Out-Host; Write-Host ('Language mode of this session: ' + $ExecutionContext.SessionState.LanguageMode) } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Checks PowerShell hardening: the legacy PowerShell 2.0 feature (a known downgrade-attack route), the Script Block Logging, Module Logging and Transcription policies, the execution policy for each scope, and the language mode of this session. Read-only."
                   Help    = "POWERSHELL 2.0`nThe old engine predates AMSI (antimalware scanning of scripts) and script logging. An attacker who can start 'powershell -Version 2' bypasses both. On recent Windows 11 builds Microsoft has removed it: 'not present' means there is nothing to do. If it shows Enabled (red), turn it off with 'Disable PowerShell 2.0' just below; almost nothing legitimate needs it today.`n`nLOGGING POLICIES`nScript Block Logging records the content of executed scripts (event 4104), Module Logging records pipeline details, Transcription writes full session transcripts to files. 'not set' is the Windows default (no policy). Enabling them helps investigations, but logs can contain secrets typed in scripts and take disk space, so it is a deliberate choice rather than an automatic fix.`n`nEXECUTION POLICY (per scope)`nA safety belt against accidental scripts, NOT a security boundary: it can be bypassed with one command. Typical values on a hardened machine: RemoteSigned or AllSigned.`n`nLANGUAGE MODE`nFullLanguage is normal. ConstrainedLanguage means an application-control policy (WDAC or AppLocker) restricts PowerShell, which is a hardening sign." }

                @{ Id      = 'sec-disable-powershell-2-0'
                   Label   = "Disable PowerShell 2.0"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $names = 'MicrosoftWindowsPowerShellV2Root','MicrosoftWindowsPowerShellV2'
    # One query for every optional feature: a failure here is a real error, whereas a feature that is
    # simply missing from the list is genuinely absent on this Windows build.
    $features = @(Get-WindowsOptionalFeature -Online)
    if ($features.Count -lt 10) { throw ('The optional features query returned only ' + $features.Count + ' item(s): the list looks incomplete, so no conclusion about PowerShell 2.0 can be drawn.') }
    $n = 0
    foreach ($name in $names) {
        $feature = $features | Where-Object { $_.FeatureName -eq $name } | Select-Object -First 1
        if (-not $feature) {
            Write-Host ($name + ' : not present on this Windows build.') -ForegroundColor Gray
        } elseif ($feature.State -eq 'Enabled') {
            Disable-WindowsOptionalFeature -Online -FeatureName $name -NoRestart | Out-Null
            $after = Get-WindowsOptionalFeature -Online -FeatureName $name
            if ($after.State -eq 'Enabled') {
                Write-Host ($name + ' : still enabled after the request.') -ForegroundColor Red
            } else {
                $n++
                Write-Host ($name + ' : disabled (state: ' + $after.State + ').') -ForegroundColor Green
            }
        } else {
            Write-Host ($name + ' : already disabled.') -ForegroundColor Green
        }
    }
    if ($n -gt 0) { Write-Host 'Done. Windows may ask for a restart to finish removing the feature.' -ForegroundColor Yellow }
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "WARNING: disables the PowerShell 2.0 Windows features (MicrosoftWindowsPowerShellV2Root and MicrosoftWindowsPowerShellV2) when present, closing the downgrade route that bypasses AMSI and script logging. A restart may be requested. Reversible: see the help (?)."
                   Help    = "Runs Disable-WindowsOptionalFeature -Online -NoRestart on both features. Needs administrator rights, which the toolbox already has. Features that are already disabled or absent (removed by Microsoft on recent builds) are reported and skipped. The list of optional features is read once (a few seconds): if that query fails, the error is shown instead of being reported as 'not present'. An implausibly short list (fewer than 10 features) is also treated as an error rather than as proof of absence.`n`nIMPACT: none for current PowerShell (5.1 and 7). Only very old scripts or tools that explicitly launch 'powershell -Version 2' would stop working, which is rare and usually a sign they should be updated.`n`nTO UNDO, in an administrator console:`nEnable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root`nNot possible on builds where Microsoft has removed the feature.`n`nWhy disable it: see the help of 'PowerShell security (v2, logging, policy) - state'." }

                @{ Id      = 'sec-remote-access-services-state'
                   Label   = "Remote access services - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== Remote-access services ===' -ForegroundColor Cyan; foreach ($n in 'WinRM','RemoteRegistry','WebClient','sshd','SSDPSRV','upnphost','RemoteAccess') { $s = Get-Service -Name $n -ErrorAction SilentlyContinue; if ($s) { $col = 'Yellow'; if ($s.Status -eq 'Running') { $col = 'Red' } elseif ($s.StartType -eq 'Disabled') { $col = 'Green' }; Write-Host ($n + ' : ' + $s.Status + ' / ' + $s.StartType) -ForegroundColor $col } else { Write-Host ($n + ' : not installed') -ForegroundColor Gray } }; Write-Host ''; Write-Host '=== Legacy features ===' -ForegroundColor Cyan; foreach ($n in 'TelnetClient','TFTP') { $x = $null; try { $x = Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction Stop } catch { }; if ($x) { $col = 'Green'; if ($x.State -eq 'Enabled') { $col = 'Red' }; Write-Host ($n + ' : ' + $x.State) -ForegroundColor $col } else { Write-Host ($n + ' : not installed') -ForegroundColor Gray } }; Write-Host ''; Write-Host '=== Remote Assistance ===' -ForegroundColor Cyan; $ra = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' -Name fAllowToGetHelp -ErrorAction SilentlyContinue).fAllowToGetHelp; if ($ra -eq 1) { Write-Host 'Remote Assistance: ALLOWED (fAllowToGetHelp = 1)' -ForegroundColor Red } else { Write-Host 'Remote Assistance: not allowed' -ForegroundColor Green } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Shows the state of services and features that open remote-access doors: WinRM, Remote Registry, WebClient (WebDAV), SSH server, SSDP/UPnP and Routing and Remote Access, the Telnet client and TFTP features, and Remote Assistance. Read-only."
                   Help    = "WHAT IS SHOWN`n- WinRM: remote PowerShell and management. Normally Stopped / Manual on a home PC.`n- RemoteRegistry: lets other machines read and edit this PC's registry. Should be Disabled.`n- WebClient: WebDAV access. Abused in NTLM relay and credential-coercion attacks; only needed if you map WebDAV drives or use some SharePoint setups.`n- sshd: the OpenSSH server. Fine if you installed it on purpose, otherwise it is absent.`n- SSDPSRV and upnphost: device discovery and UPnP. Used by some media sharing and gaming features, they widen what other devices on the network can see and do.`n- RemoteAccess: Routing and Remote Access (VPN server or router role). Should be Disabled on a client PC.`n- TelnetClient and TFTP features: clear-text protocols, Enabled is unusual.`n- Remote Assistance: 'ALLOWED' means someone you invite can connect to help you.`n`nCOLORS: Running = red (exposed right now), Disabled = green, stopped but startable (Manual or Automatic) = yellow, absent = grey.`n`nThis command only reads. 'Disable Remote Registry and WebClient' just below handles the two most commonly abused services." }

                @{ Id      = 'sec-disable-remote-registry-and-webclient'
                   Label   = "Disable Remote Registry and WebClient"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
foreach ($name in 'RemoteRegistry','WebClient') {
    try {
        $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
        if (-not $svc) {
            Write-Host ($name + ' : service not present.') -ForegroundColor Gray
            continue
        }
        if ($svc.Status -eq 'Running') { Stop-Service -Name $name -Force -ErrorAction Stop }
        Set-Service -Name $name -StartupType Disabled -ErrorAction Stop
        $svc = Get-Service -Name $name -ErrorAction Stop
        if ($svc.StartType -eq 'Disabled' -and $svc.Status -eq 'Stopped') {
            Write-Host ($name + ' : stopped and set to Disabled.') -ForegroundColor Green
        } else {
            Write-Host ($name + ' : startup type = ' + $svc.StartType + ', status = ' + $svc.Status + ' (not fully disabled).') -ForegroundColor Yellow
        }
    } catch {
        Write-Host ($name + ' : failed - ' + $_.Exception.Message) -ForegroundColor Red
    }
}
Write-Host ''
Get-Service -Name RemoteRegistry,WebClient -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-Host
'@
                   Desc    = "WARNING: stops the Remote Registry and WebClient services and sets them to Disabled. Reduces remote-access and NTLM relay exposure. May affect WebDAV drive mapping and remote administration tools. Reversible: see the help (?)."
                   Help    = "Runs Stop-Service then Set-Service -StartupType Disabled on RemoteRegistry and WebClient, then shows their state. Needs administrator rights, which the toolbox already has. The effect is immediate.`n`nIMPACT: none for typical home use. You would notice it only if you map a WebDAV share (net use to an https WebDAV address, some SharePoint libraries that still use WebDAV) or use remote-administration tools that read this PC's registry.`n`nTO UNDO, in an administrator console:`nSet-Service -Name WebClient -StartupType Manual`nSet-Service -Name RemoteRegistry -StartupType Manual`nStart-Service -Name WebClient (only if you need it right now)`n`nNote: RemoteRegistry is already Disabled by default on current Windows client editions, and WebClient is Manual by default.`n`nWhy disable them: see the help of 'Remote access services - state'.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'sec-stored-credentials-and-autologon-state'
                   Label   = "Stored credentials and autologon - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== Automatic logon (Winlogon) ===' -ForegroundColor Cyan; try { $w = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -ErrorAction Stop; if ($w.AutoAdminLogon -eq '1') { Write-Host ('AutoAdminLogon: ENABLED for user ' + $w.DefaultUserName) -ForegroundColor Red } else { Write-Host 'AutoAdminLogon: disabled' -ForegroundColor Green }; if ($null -ne $w.DefaultPassword) { Write-Host 'DefaultPassword: a PLAINTEXT password is stored in the registry (content not shown)' -ForegroundColor Red } else { Write-Host 'DefaultPassword: no plaintext password stored' -ForegroundColor Green }; } catch { Write-Host ('Winlogon settings could not be read: ' + $_.Exception.Message) -ForegroundColor Red }; Write-Host ''; Write-Host '=== Saved credentials (Credential Manager - names only) ===' -ForegroundColor Cyan; cmdkey /list; Write-Host ''; Write-Host '=== Local accounts ===' -ForegroundColor Cyan; $users = @(Get-LocalUser); foreach ($u in $users) { if ($u.Enabled -and -not $u.PasswordRequired) { Write-Host ($u.Name + ' : enabled and password NOT required (an empty password is allowed)') -ForegroundColor Red } }; $users | Select-Object Name,Enabled,PasswordRequired,PasswordExpires,PasswordLastSet | Format-Table -AutoSize | Out-Host } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Looks for credentials left in an easily readable place: automatic logon configured in Winlogon (and whether a plaintext DefaultPassword is stored), the entries saved in Windows Credential Manager (names only, never passwords), and local accounts that do not require a password. Read-only."
                   Help    = "AUTOMATIC LOGON`nWhen AutoAdminLogon = 1, Windows signs in by itself at startup. The classic way to set it up stores the account password in clear text in the registry (DefaultPassword), where other software on the PC can read it. This command reports only whether that value EXISTS, never its content. Utilities such as Sysinternals Autologon store the password as an LSA secret instead, which this check cannot see: AutoAdminLogon = 1 alone is already flagged in red.`n`nCREDENTIAL MANAGER`ncmdkey /list shows the targets (servers, sites, shares) and user names Windows has saved credentials for. Passwords are never displayed. Review it for entries you no longer use: old network shares and remote sessions linger there for years.`n`nLOCAL ACCOUNTS`nAn enabled account marked 'password NOT required' may be used with an empty password. The built-in Guest account must stay disabled. Compare with 'Local accounts and administrators'.`n`nThis command only reads. 'Disable automatic logon (Winlogon)' just below turns AutoAdminLogon off and removes a stored plaintext password." }

                @{ Id      = 'sec-disable-automatic-logon-winlogon'
                   Label   = "Disable automatic logon (Winlogon)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try {
    $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-ItemProperty -Path $key -Name AutoAdminLogon -Value '0' -ErrorAction Stop
    $now = (Get-ItemProperty -Path $key -Name AutoAdminLogon -ErrorAction Stop).AutoAdminLogon
    if ($now -eq '0') {
        Write-Host 'AutoAdminLogon set to 0 (applies at next startup).' -ForegroundColor Green
    } else {
        Write-Host ('AutoAdminLogon is still ' + $now + ' - the change was not applied.') -ForegroundColor Red
    }
    try {
        if ((Get-ItemProperty -Path $key -ErrorAction Stop).PSObject.Properties.Name -contains 'DefaultPassword') {
            Remove-ItemProperty -Path $key -Name DefaultPassword -ErrorAction Stop
            if ((Get-ItemProperty -Path $key -ErrorAction Stop).PSObject.Properties.Name -contains 'DefaultPassword') {
                Write-Host 'The plaintext DefaultPassword is still present.' -ForegroundColor Red
            } else {
                Write-Host 'Stored plaintext DefaultPassword removed.' -ForegroundColor Green
            }
        } else {
            Write-Host 'No plaintext DefaultPassword was stored.' -ForegroundColor Green
        }
    } catch {
        Write-Host ('Could not check or remove DefaultPassword, it may still be stored: ' + $_.Exception.Message) -ForegroundColor Red
    }
    Write-Host 'If automatic logon was set with Sysinternals Autologon, its password lives in an LSA secret: run Autologon and choose Disable to erase it.' -ForegroundColor Yellow
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "WARNING: sets AutoAdminLogon to 0 (Windows will ask for the password at startup) and DELETES a plaintext DefaultPassword value if one is stored in the registry. Re-enabling automatic logon means configuring it again. See the help (?)."
                   Help    = "Sets AutoAdminLogon = 0 under HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon and removes the DefaultPassword value if present, then reports the result. Needs administrator rights, which the toolbox already has. The change applies at the next startup.`n`nIMPACT: Windows stops signing in on its own, so you will type your password or PIN at each startup. The stored password is deleted, so re-enabling automatic logon means setting it up again (netplwiz, or the Sysinternals Autologon utility).`n`nNOTE: if automatic logon was set up with Sysinternals Autologon, the password lives in an LSA secret instead. Turning AutoAdminLogon off makes it inert, and running Autologon again and choosing Disable also erases that secret.`n`nWhy disable it: see the help of 'Stored credentials and autologon - state'." }

            )
        }
        @{
            Name = 'Privacy / Telemetry'
            Commands = @(
                @{ Id      = 'priv-windows-telemetry-level'
                   Label   = "Windows telemetry level"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name AllowTelemetry -ErrorAction Stop; $level = switch ($val.AllowTelemetry) { 0 { 'Security (0) - Enterprise/Education only, absolute minimum' } 1 { 'Basic (1) - essential diagnostic data only' } 2 { 'Enhanced (2) - removed since Windows 10 1803+, merged into 1 or 3 depending on build' } 3 { 'Full (3) - maximum data collected' } default { 'Non-standard value (' + $val.AllowTelemetry + ')' } }; Write-Host ('Explicitly configured telemetry level: ' + $level) -ForegroundColor Cyan } catch { Write-Host 'No AllowTelemetry value explicitly set - the installed Windows edition''s default level applies (see the ? button for details).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks the explicitly configured Windows telemetry level (AllowTelemetry), the master key that determines how much diagnostic data is collected and sent to Microsoft. Distinct from any network/DNS blocking (like a DNS filter or a hosts file): even with traffic blocked at the network level, Windows keeps generating and trying to send this data as long as this level isn't lowered at the application level."
                   Help    = "Windows defines four possible telemetry levels (0 to 3), from the absolute minimum to maximum collection. Level 2 (Enhanced) has been removed in recent versions of Windows 10/11 and merged into neighboring levels depending on the exact build.`n`nImportant point specific to consumer editions: on Windows Home and Pro (outside corporate GPO/MDM management), the minimum level accessible via the interface is generally 1 (Basic) - level 0 (Security) is only available on Enterprise, Education, and Windows Server editions, or via centralized management. It is therefore normal, on a consumer machine, to never be able to go below level 1 through standard means.`n`nThis command only reads the value if it has been set EXPLICITLY (via GPO, manually edited registry, or a third-party hardening tool) under the policy key. In the absence of this key, Windows applies its default behavior depending on the installed edition - which isn't necessarily the minimal level 1, simply the standard, non-forced setting.`n`nThis command is read-only. The change is made via Settings > Privacy & security > Diagnostics & feedback, or by directly setting AllowTelemetry under this registry key (requires administrator rights).`n`nVALUE LEGEND: unlike most other status commands in this category which show a simple binary (0 or 1), this is a 4-level scale (0 to 3, detailed above) - the higher the number, the more data is collected." }

                @{ Id      = 'priv-apps-with-camera-mic-gps-access'
                   Label   = "Apps with camera/mic/GPS access"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $capabilities = @{ 'webcam'='Camera'; 'microphone'='Microphone'; 'location'='Location' }; $results = foreach ($key in $capabilities.Keys) { $path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\' + $key; if (Test-Path $path) { Get-ChildItem $path -ErrorAction SilentlyContinue | ForEach-Object { $v = (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).Value; if ($v -eq 'Allow') { $name = if ($_.PSChildName -eq 'NonPackaged') { 'Desktop apps (non-Store, blanket permission)' } else { $_.PSChildName }; [PSCustomObject]@{ Capability = $capabilities[$key]; Application = $name } } } } }; if ($results) { $results | Sort-Object Capability,Application | Format-Table -AutoSize -Wrap } else { Write-Host 'No app with explicitly allowed access found.' -ForegroundColor Green } } catch { Write-Host 'Unable to read the ConsentStore.' -ForegroundColor Red }
'@
                   Desc    = "Lists apps that have explicitly been granted permission to access the camera, microphone, or location (only currently allowed access). A concrete, actionable angle: rather than only knowing whether these capabilities are globally enabled, seeing precisely WHICH apps benefit from them lets you spot a forgotten or unexpected access."
                   Help    = "Windows records the consent given to each app for these three sensitive capabilities in the registry (CapabilityAccessManager\ConsentStore), under HKCU (so specific to the active user session, not the machine as a whole - another user account on the same machine would have its own independent permissions).`n`nTwo types of entries show up: Microsoft Store/UWP apps, individually identified by their package family name (e.g. Microsoft.WindowsCamera_8wekyb3d8bbwe), and a single entry shown as 'Desktop apps (non-Store, blanket permission)' which represents the COLLECTIVE permission given to all classic desktop (Win32) apps at once - Windows does not track this consent individually per desktop app, unlike Store apps which each have their own distinct entry.`n`nOnly currently ALLOWED access is shown; access explicitly denied or never requested does not appear, to only show what represents a real exposure. Worth cross-referencing with Settings > Privacy & security > App permissions to revoke access deemed unnecessary - this command is read-only and changes nothing." }

                @{ Id      = 'priv-advertising-id'
                   Label   = "Advertising ID"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name Enabled -ErrorAction Stop; $state = if ($val.Enabled -eq 1) { 'ACTIVE - apps can use this identifier to personalize ads' } else { 'Inactive' }; Write-Host ('Advertising ID: ' + $state) -ForegroundColor Cyan } catch { Write-Host 'AdvertisingInfo key not found - Windows default state applies (generally active).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks whether the Windows Advertising ID is active, a per-user unique identifier apps can use to personalize the ads shown and track usage across apps. Distinct from general telemetry (AllowTelemetry): this is specifically an ad-tracking identifier, not system diagnostic data."
                   Help    = "The Advertising ID is a unique identifier generated per Windows user, comparable in principle to iOS's IDFA or Android's GAID: apps that use it can build an advertising profile tied to this identifier rather than the user by name, and share it between themselves for coordinated ad targeting (an app can know that the user of a given ID also used some other app).`n`nDisabling this setting does not block advertising itself (apps can still show ads), but prevents personalized targeting based on this specific identifier - an app can still use its own tracking mechanisms independent of this one.`n`nThis command is read-only. The simplest way to disable it is Settings > Privacy & security > General permissions > toggle 'Let apps show me personalized ads' - a one-click setting, no direct registry change needed.`n`nVALUE LEGEND (Enabled): 1 = active, 0 or absent = inactive - standard polarity (the setting's name starts with 'Enable', a value of 1 enables the feature)." }

                @{ Id      = 'priv-activity-history-timeline'
                   Label   = "Activity history (Timeline)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; if (Test-Path $path) { $vals = Get-ItemProperty -Path $path; $ef = if ($null -ne $vals.EnableActivityFeed) { $vals.EnableActivityFeed } else { 'not defined' }; $pub = if ($null -ne $vals.PublishUserActivities) { $vals.PublishUserActivities } else { 'not defined' }; $up = if ($null -ne $vals.UploadUserActivities) { $vals.UploadUserActivities } else { 'not defined' }; Write-Host ('EnableActivityFeed (show the feed): ' + $ef) -ForegroundColor Cyan; Write-Host ('PublishUserActivities (record locally): ' + $pub) -ForegroundColor Cyan; Write-Host ('UploadUserActivities (send to Microsoft cloud): ' + $up) -ForegroundColor Cyan } else { Write-Host 'No group policy set on activity history - Windows default behavior applies.' -ForegroundColor Yellow } } catch { Write-Host 'Unable to check activity history.' -ForegroundColor Red }
'@
                   Desc    = "Checks whether group policy restricts the Timeline/activity history feature: local recording of recent activities (apps used, documents opened) and their possible upload to the Microsoft account for syncing across devices (Continue on this PC). Distinct from the general telemetry level: this is specifically application usage history, not technical diagnostic data."
                   Help    = "Three distinct settings control this feature, generally managed together via GPO/registry but technically independent:`n`n- EnableActivityFeed: turns the activity feed display itself on or off (Task View / Timeline in the interface).`n`n- PublishUserActivities: controls whether Windows locally records recent activities (which app was used, which document opened, at what time) - even without a Microsoft account, this local history exists by default.`n`n- UploadUserActivities: specifically controls sending this history to the Microsoft cloud, to make it available on other devices linked to the same Microsoft account. Without a Microsoft account associated with the session, this value has no concrete effect since there is nowhere to send the data.`n`nVALUE LEGEND (same for all 3): 0 = the corresponding feature disabled, 1 = enabled - standard polarity (all 3 names start with 'Enable'/'Publish'/'Upload', a value of 1 enables). No value at all (policy key not present, shown as 'not defined') means no restriction is imposed and Windows' default behavior applies, generally active if a Microsoft account is used for the session." }

                @{ Id      = 'priv-windows-recall-current-state'
                   Label   = "Windows Recall - current state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $u = Get-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -ErrorAction SilentlyContinue; $m = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -ErrorAction SilentlyContinue; $valU = if ($u) { $u.DisableAIDataAnalysis } else { 'not defined' }; $valM = if ($m) { $m.DisableAIDataAnalysis } else { 'not defined' }; Write-Host ('User policy (HKCU): ' + $valU) -ForegroundColor Cyan; Write-Host ('Machine policy (HKLM): ' + $valM) -ForegroundColor Cyan; if ($valU -eq 1 -or $valM -eq 1) { Write-Host 'Recall is blocked by explicit policy.' -ForegroundColor Green } else { Write-Host 'No explicit block - if the hardware has a Copilot+ compatible NPU, Recall may be available or active via Settings > Privacy & security > Recall & snapshots.' -ForegroundColor Yellow } } catch { Write-Host 'Unable to check WindowsAI policies.' -ForegroundColor Red }
'@
                   Desc    = "Checks whether Windows Recall (periodic screen capture analyzed by AI to enable retroactive search through activity) is explicitly blocked by policy, at both the user (HKCU) and machine (HKLM) level. IMPORTANT: Recall requires a 'Copilot+' PC with an NPU of at least 40 TOPS - absent from nearly all machines from before 2024/2025. On non-compatible hardware, the feature simply does not exist, regardless of what this command shows."
                   Help    = "Windows Recall captures a screenshot every few seconds, analyzed locally by an embedded AI model, to enable natural-language search through 'everything that has been seen on screen' (documents, web pages, conversations...). A widely debated feature since its 2024 announcement because of privacy implications, even though processing and storage are advertised as local and encrypted (BitLocker/device encryption).`n`nRecall is reserved for 'Copilot+' PCs, a category of machines equipped with an NPU (a dedicated AI compute unit) of at least 40 TOPS of power - a recent hardware requirement that no machine from before 2024 meets, regardless of CPU/GPU power. On a non-compatible machine, the 'Recall & snapshots' entry doesn't even appear in Settings > Privacy & security, and this command then only confirms the absence of any needed block since there is nothing to block.`n`nThis command specifically checks the DisableAIDataAnalysis policy, the official mechanism documented by Microsoft for blocking Recall (distinct from any other privacy setting in the catalog) - unrelated to the DiagTrack service or general telemetry, which are entirely independent mechanisms.`n`nVALUE LEGEND - careful, INVERTED polarity compared to most other status commands in this category: 1 = Recall BLOCKED (the policy's name starts with 'Disable' - a value of 1 enables this block, exactly the opposite of an 'Enable' setting). 0 or 'not defined' = no explicit block imposed - which does NOT mean Recall is active, only that no restriction has been configured (and reminder: without a Copilot+ NPU, the question is moot anyway since the feature doesn't exist on the machine)." }

                @{ Id      = 'priv-block-windows-recall-by-policy'
                   Label   = "Block Windows Recall by policy"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI')) { New-Item -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -PropertyType DWord -Value 1 -Force | Out-Null; if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -PropertyType DWord -Value 1 -Force | Out-Null; Write-Host 'Recall blocked by policy (HKCU + HKLM). Restart recommended.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "WARNING: blocks Windows Recall via explicit policy (HKCU + HKLM), preventing its activation even on future Copilot+ compatible hardware. No visible effect on a machine without a compatible NPU (nothing to block), but useful as a preventive lock ahead of a possible hardware upgrade."
                   Help    = "Creates/modifies the DisableAIDataAnalysis value both under HKCU (current user) and HKLM (the whole machine, requires the admin rights already provided by the Toolbox's auto-elevation) - the mechanism officially documented by Microsoft to durably disable Recall, distinct from the simple toggle in Settings which stays one click away from being changed back by any user of the session.`n`nOn a machine without a Copilot+ compatible NPU (the vast majority of the current install base), this command has no visible effect since Recall isn't installed there - it then acts as a preventive lock, in case the machine is later replaced or upgraded to compatible hardware, without having to remember at that point.`n`nTo undo: delete the DisableAIDataAnalysis value under HKCU:\Software\Policies\Microsoft\Windows\WindowsAI and HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI, then restart.`n`nA restart is recommended for full effect, even though the policy is generally read when the relevant components start rather than continuously.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-start-menu-web-search-bing-state'
                   Label   = "Start menu web search (Bing) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name BingSearchEnabled -ErrorAction Stop).BingSearchEnabled; $state = if ($val -eq 0) { 'Disabled - local search only' } else { 'Active - typed content may be sent to Bing/Microsoft' }; Write-Host ('BingSearchEnabled = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Key not defined - Windows default behavior applies (web search generally active).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks whether Start menu search sends typed text to Bing/Microsoft (built-in web search) in addition to local search (files, apps, settings). An angle never covered by the rest of the catalog - distinct from the Advertising ID or the general telemetry level."
                   Help    = "By default, typing in Start menu search isn't limited to searching local files and apps: the typed text can be sent to Bing to enrich results with web content, even for a search that originally had nothing web-related about it (searching for a simple local file still triggers a background network request).`n`nThis behavior is often discovered by accident (a network connection visible in a firewall or traffic monitor when no web search was intended), rather than consciously chosen - few people know this setting exists independently of local search itself.`n`nVALUE LEGEND (BingSearchEnabled): 0 = disabled (local search only), 1 or absent = active - standard polarity." }

                @{ Id      = 'priv-disable-start-menu-web-search-bing'
                   Label   = "Disable Start menu web search (Bing)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name BingSearchEnabled -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Web search (Bing) in the Start menu disabled.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Disables web search (Bing) in the Start menu, leaving local search (files, apps, settings) intact. May require a session logoff/login to take full effect on the interface."
                   Help    = "Only changes the BingSearchEnabled value - no other search feature is touched. Local search (files, folders, installed apps, system settings) keeps working normally after this change, only the 'web results' pane disappears from Start menu search.`n`nTo undo: set BingSearchEnabled back to 1 under HKCU:\Software\Microsoft\Windows\CurrentVersion\Search (or delete the value).`n`nIf the change doesn't seem immediately visible, a session logoff/login (or restarting Explorer) generally forces it to take effect, since the search interface can cache its behavior during the current session.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-sponsored-suggestions-apps-start-menu-state'
                   Label   = "Sponsored suggestions/apps (Start menu) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $cdm = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -ErrorAction Stop; $names = 'SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SubscribedContent-338388Enabled','OemPreInstalledAppsEnabled'; foreach ($n in $names) { $v = $cdm.$n; $display = if ($null -ne $v) { $v } else { 'not defined' }; Write-Host ($n + ' = ' + $display) -ForegroundColor Cyan } } catch { Write-Host 'ContentDeliveryManager key not found.' -ForegroundColor Red }
'@
                   Desc    = "Checks the state of 4 settings grouped under ContentDeliveryManager that control ad suggestions and the automatic reinstallation of third-party apps (bloatware) in the Start menu. A value of 0 means disabled, 1 (or absent) means active."
                   Help    = "Detail of the 4 settings checked:`n`nSystemPaneSuggestionsEnabled`nShows app or content suggestions in the Start menu, generally based on usage or Microsoft commercial partnerships.`n`nSilentInstalledAppsEnabled`nAllows Windows to automatically install certain third-party apps in the background, without prior confirmation - the most direct source of 'bloatware coming back' after uninstalling it.`n`nSubscribedContent-338388Enabled`nA specific technical identifier corresponding to suggestions shown directly in the Start menu's app list.`n`nOemPreInstalledAppsEnabled`nControls whether apps pre-installed by the machine's manufacturer (OEM) are allowed to reinstall themselves or be promoted automatically.`n`nThese settings are partially exposed in Settings > Personalization > Start (the 'Show suggestions occasionally' toggle), but this single toggle doesn't necessarily cover all the sub-settings listed here individually - hence the value of a direct registry check.`n`nVALUE LEGEND (identical for all 4, reminder from the description above): 0 = disabled, 1 or absent = active - standard polarity, the same across all 4 settings." }

                @{ Id      = 'priv-disable-sponsored-suggestions-apps-start-menu'
                   Label   = "Disable sponsored suggestions/apps (Start menu)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { $names = 'SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SubscribedContent-338388Enabled','OemPreInstalledAppsEnabled','PreInstalledAppsEnabled','RotatingLockScreenEnabled'; foreach ($n in $names) { New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name $n -PropertyType DWord -Value 0 -Force | Out-Null }; Write-Host 'Start menu suggestions and sponsored apps disabled.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "WARNING: disables all 6 ContentDeliveryManager settings related to Start menu suggestions and automatic third-party app reinstallation in one go. Deliberately groups the action rather than requiring hunting down every individual toggle in Settings."
                   Help    = "Groups the action across 6 settings total (the 4 detailed in 'Sponsored suggestions/apps (Start menu) - state', plus PreInstalledAppsEnabled and RotatingLockScreenEnabled, which respectively control pre-installed app reinstallation broadly and lock-screen suggestions) - refer to the status command just above for the detail of each.`n`nTo undo: re-enable the suggestions in Settings (Personalization > Start / Lock screen), or set these 6 values back to 1 under HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager: SystemPaneSuggestionsEnabled, SilentInstalledAppsEnabled, SubscribedContent-338388Enabled, OemPreInstalledAppsEnabled, PreInstalledAppsEnabled, RotatingLockScreenEnabled.`n`nNo loss of functionality for everyday Windows use: these settings only control commercial suggestions/reinstalls, not a technical system feature. The Start menu and lock screen keep working normally, simply without suggestions or automatically reinstalled third-party apps appearing there.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-tailored-content-diagnostic-state'
                   Label   = "Tailored content (diagnostic) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name TailoredExperiencesWithDiagnosticDataEnabled -ErrorAction Stop).TailoredExperiencesWithDiagnosticDataEnabled; $state = if ($val -eq 0) { 'Disabled' } else { 'Active' }; Write-Host ('TailoredExperiencesWithDiagnosticDataEnabled = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Key not defined - Windows default behavior applies.' -ForegroundColor Yellow }
'@
                   Desc    = "Checks whether Microsoft is allowed to use collected diagnostic data to tailor content in Windows (tips, suggestions, lock screen). Distinct from the general telemetry level (Windows telemetry level): that one controls the VOLUME of data collected, this one controls its USE for tailoring purposes once collected."
                   Help    = "Even with a telemetry level already reduced to the minimum (see 'Windows telemetry level' in this same catalog), this setting stays independent: it determines whether the diagnostic data still collected (even in reduced quantity) can be used to tailor the Windows experience - contextual tips, suggestions in Settings, lock screen content.`n`nMany people disable general telemetry without knowing this separate setting exists, leaving Microsoft free to keep using what's still collected for tailoring purposes - two independent decisions that should each be made consciously rather than assuming one covers the other.`n`nVALUE LEGEND (TailoredExperiencesWithDiagnosticDataEnabled): 0 = disabled, 1 or absent = active - standard polarity." }

                @{ Id      = 'priv-disable-tailored-content-diagnostic'
                   Label   = "Disable tailored content (diagnostic)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy')) { New-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name TailoredExperiencesWithDiagnosticDataEnabled -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Diagnostic-based tailored content disabled.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Disables the use of diagnostic data for Windows content tailoring purposes (tips, suggestions, lock screen). Does not affect the collection volume itself (see 'Windows telemetry level' for that separate setting)."
                   Help    = "Only changes TailoredExperiencesWithDiagnosticDataEnabled - the general telemetry level (AllowTelemetry) is not touched by this command and must be managed separately if wanted, via 'Windows telemetry level' elsewhere in this catalog.`n`nTo undo: set TailoredExperiencesWithDiagnosticDataEnabled back to 1 under HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy, or re-enable tailored experiences in Settings > Privacy & security > Diagnostics & feedback.`n`nNo technical loss of functionality: Windows keeps working normally, simply without tips or suggestions tailored based on usage observed via diagnostic data.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-cloud-clipboard-state'
                   Label   = "Cloud Clipboard - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Clipboard' -Name EnableCloudClipboard -ErrorAction Stop).EnableCloudClipboard; $state = if ($val -eq 1) { 'Active - the clipboard can be synced to the Microsoft account and other linked devices' } else { 'Inactive' }; Write-Host ('EnableCloudClipboard = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Key not defined - sync inactive by default.' -ForegroundColor Yellow }
'@
                   Desc    = "Checks whether clipboard syncing between devices linked to the same Microsoft account (Cloud Clipboard) is active. Distinct from local clipboard history (Win+V, EnableClipboardHistory, a different key not covered here), which stays purely local and is not involved."
                   Help    = "Cloud Clipboard syncs copied content (text, and in some cases images/HTML) to the Microsoft account associated with the session, making it available on other devices linked to the same account - convenient, but with a real risk if a password, a key, or sensitive data ends up copied without thinking about it.`n`nSee 'Disable Cloud Clipboard' just below to disable it directly from the Toolbox rather than via Settings > System > Clipboard ('Sync across devices'/Cloud Clipboard).`n`nNot to be confused with local clipboard history (Win+V shortcut, enabled independently), which simply keeps the most recently copied items in local memory on this machine without ever sending anything to the cloud - a completely different feature, not covered by this command.`n`nVALUE LEGEND (EnableCloudClipboard): 1 = active, 0 or absent = inactive - standard polarity." }

                @{ Id      = 'priv-disable-cloud-clipboard'
                   Label   = "Disable Cloud Clipboard"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Microsoft\Clipboard')) { New-Item -Path 'HKCU:\Software\Microsoft\Clipboard' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Microsoft\Clipboard' -Name EnableCloudClipboard -PropertyType DWord -Value 0 -Force | Out-Null; if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name AllowCrossDeviceClipboard -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Cloud Clipboard disabled (user preference) and blocked by policy (all users).' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Disables clipboard sync between devices (user preference EnableCloudClipboard=0) and blocks the setting by policy (AllowCrossDeviceClipboard=0 under HKLM) to prevent any later re-enabling, including by another user on the same machine."
                   Help    = "Two levels applied together:`n`n1. EnableCloudClipboard=0 under HKCU:\Software\Microsoft\Clipboard - the same setting read by 'Cloud Clipboard - state' just above, for an immediate, right-away verifiable effect via that same command.`n`n2. AllowCrossDeviceClipboard=0 under HKLM:\SOFTWARE\Policies\Microsoft\Windows\System - the official policy documented by Microsoft, which fully grays out the option in Settings > System > Clipboard for every user on the machine, preventing any manual re-enabling as long as the policy stays in place.`n`nLocal clipboard history (Win+V) is not affected by this command and keeps working normally - only syncing to the Microsoft account is blocked.`n`nTo revert: remove both values (or set them back to 1), then re-enable from Settings if desired.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-widgets-news-and-interests-state'
                   Label   = "Widgets (News and interests) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name AllowNewsAndInterests -ErrorAction Stop).AllowNewsAndInterests; $state = if ($val -eq 0) { 'Blocked by policy' } else { 'Not blocked' }; Write-Host ('AllowNewsAndInterests = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Policy not defined - widgets available by default (freely enabled/disabled via Settings).' -ForegroundColor Yellow }
'@
                   Desc    = "Checks whether the Widgets panel (button in the taskbar, personalized news feed based on user engagement) is blocked at the system policy level, as opposed to the simple Settings toggle which only hides the button without disabling the underlying feature."
                   Help    = "The Widgets panel (Win+W) shows a personalized feed of news and information, whose relevance relies on tracking the user's engagement with the content offered - a data-collection mechanism comparable in principle to any personalized online news feed, integrated directly into the Windows taskbar.`n`nTwo clearly distinct levels of disabling:`n- The toggle in Settings > Personalization > Taskbar > Widgets: only hides the BUTTON in the taskbar. The panel stays accessible via the Win+W shortcut, and the feature keeps running in the background.`n- The AllowNewsAndInterests policy (what this command checks): blocks the feature as a WHOLE - button grayed out, Win+W shortcut has no effect, the toggle itself grayed out in Settings to prevent accidental re-enabling.`n`nThis command specifically checks the second level, more complete and harder to inadvertently bypass than the simple interface toggle.`n`nVALUE LEGEND: 0 = blocked by policy, 1 or absent = not blocked. Unlike 'Windows Recall - current state' earlier in this same catalog, where it's the value 1 that means blocked: the number alone is never enough to interpret a privacy state, you always have to check the setting's name and whether it explicitly allows ('Allow...') or blocks ('Disable...') before concluding." }

                @{ Id      = 'priv-disable-widgets-news-and-interests'
                   Label   = "Disable Widgets (News and interests)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name AllowNewsAndInterests -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Widgets blocked by policy (button and entire feature, restart required).' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "WARNING: completely blocks Widgets via system policy (HKLM, the whole machine) - button grayed out in the taskbar, Win+W shortcut disabled, the Settings toggle itself grayed out. More thorough than the simple Settings > Personalization > Taskbar toggle, which only hides the button without blocking the feature."
                   Help    = "Applies the AllowNewsAndInterests=0 policy under HKLM\SOFTWARE\Policies\Microsoft\Dsh, the official mechanism documented by Microsoft (identical to the one used by corporate management tools like Intune) to disable Widgets as a whole rather than just its visual presence in the taskbar.`n`nA restart is needed for full effect. To revert: remove the AllowNewsAndInterests value (or set it back to 1) then restart - the toggle in Settings then becomes changeable normally again.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-check-telemetry-services'
                   Label   = "Check telemetry services"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Service DiagTrack,dmwappushservice,DoSvc,WerSvc,CDPSvc | Select-Object Name,Status,StartType | Format-Table -AutoSize
'@
                   Desc    = "Checks the state (Running/Stopped) and startup mode of five services related to telemetry and tracking (DiagTrack, dmwappushservice, Delivery Optimization, Windows Error Reporting, Connected Devices Platform). Useful for confirming that hardening (registry, GPO) is actually effective at the service level. Windows Search (WSearch), which has nothing to do with telemetry, was deliberately excluded from this list - see 'Check the WSearch service' in the Performance category."
                   Help    = "Detail of the five services checked:`n`nDiagTrack (Connected User Experiences and Telemetry)`nWindows' main telemetry service: collects diagnostic and usage data and sends it to Microsoft (detailed crash reports, feature usage statistics, etc.). Disabling it directly reduces the amount of data sent to Microsoft - no loss of functionality for everyday use.`n`ndmwappushservice (WAP Push Message Routing Service)`nInherited from an old mobile messaging technology (WAP), today associated with certain device-management notifications. Not well publicly documented in its exact current use, but classed by general consensus as related to telemetry/notification push rather than an active user feature. No notable loss from disabling it for personal use.`n`nDoSvc (Delivery Optimization)`nLets Windows both download AND share Windows/Store app updates peer-to-peer - the machine can serve as a download source for other machines (on the local network, or even on the internet depending on the default config), and vice versa. Disabling it forces Windows to download only from direct Microsoft servers: more predictable bandwidth, but sometimes slightly slower for large updates. Often configured with StartType Manual by default (rather than Disabled): it then only runs during an active update download, not permanently.`n`nWerSvc (Windows Error Reporting)`nSends Microsoft crash reports for applications and the system (crash dumps, exception info). Disabling it stops this automatic sending - automatic crash reporting to Microsoft stops, but nothing affecting normal application operation itself.`n`nCDPSvc (Connected Devices Platform)`nPowers continuity features between devices linked to a Microsoft account: 'Continue on this PC' from a phone, Nearby Sharing, activity syncing. If the Windows session uses a LOCAL account rather than a Microsoft account, this service is genuinely useless - worth checking case by case depending on the type of account used on the machine." }

                @{ Id      = 'priv-disable-telemetry-services'
                   Label   = "Disable telemetry services"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$services = @('DiagTrack','dmwappushservice','DoSvc','WerSvc','CDPSvc')
foreach ($s in $services) {
    try {
        $svc = Get-Service -Name $s -ErrorAction Stop
        if ($svc.Status -ne 'Stopped') { Stop-Service -Name $s -Force -ErrorAction Stop }
        $mode = 'Disabled'
        try {
            Set-Service -Name $s -StartupType Disabled -ErrorAction Stop
        } catch {
            $mode = 'Manual'
            Set-Service -Name $s -StartupType Manual -ErrorAction Stop
        }
        # The message reflects the state actually read back, not the one that was requested.
        $after = Get-Service -Name $s -ErrorAction Stop
        if ($after.StartType -eq 'Disabled' -and $after.Status -eq 'Stopped') {
            Write-Host ($s + ' : disabled') -ForegroundColor Green
        } elseif ($mode -eq 'Manual' -and $after.StartType -eq 'Manual' -and $after.Status -eq 'Stopped') {
            Write-Host ($s + ' : stopped, limited to Manual (full disable refused by Windows for this service - see Disable Delivery Optimization P2P to block sharing independently of this state)') -ForegroundColor Yellow
        } else {
            Write-Host ($s + ' : final state is status ' + $after.Status + ', startup ' + $after.StartType + ' (not as requested; Windows may restart this service on demand)') -ForegroundColor Yellow
        }
    } catch {
        $reason = $_.Exception.Message
        # Read the real state back: a refused change leaves the service as it was.
        $now = $null
        try { $now = Get-Service -Name $s -ErrorAction Stop } catch { }
        if ($now -and $now.Status -eq 'Stopped' -and ($now.StartType -eq 'Manual' -or $now.StartType -eq 'Disabled')) {
            Write-Host ($s + ' : configuration change refused by Windows (' + $reason + '); already stopped with startup ' + $now.StartType + ', nothing more can be done here.') -ForegroundColor Yellow
        } else {
            $detail = ''
            if ($now) { $detail = ' (current state: status ' + $now.Status + ', startup ' + $now.StartType + ')' }
            Write-Host ($s + ' : failed - ' + $reason + $detail) -ForegroundColor Red
        }
    }
}
'@
                   Desc    = "WARNING: stops and disables the telemetry services listed by 'Check telemetry services'. DoSvc (Delivery Optimization) is an exception: Windows refuses to fully disable this service on many configurations, so it is left at the maximum achievable state (Manual startup at best; on some builds Windows even refuses any change - 'Access denied' - and the result line then shows its real current state) - see 'Disable Delivery Optimization P2P' just below to actually block peer-to-peer sharing independently of this service's state. Reduces data sent to Microsoft with no loss of functionality for everyday use. Windows Search (WSearch) is NOT included here (a performance trade-off unrelated to privacy) - see 'Disable WSearch (indexing)' in the Performance category if both are wanted."
                   Help    = "To undo: for each of the five services run Set-Service -Name <service> -StartupType Manual, then Start-Service -Name <service> (in an elevated PowerShell).`n`nGroups the action across the 5 services detailed individually via the ? button on 'Check telemetry services' just above - refer to that command to understand precisely what each service does before disabling them all at once.`n`nThese 5 services used to be grouped together with Windows Search (WSearch) in a single common command; splitting them into two distinct categories (Privacy / Telemetry here, Performance for WSearch) reflects the fact that these are two decisions of a different nature: reducing data sent to Microsoft comes with no functional trade-off, whereas disabling indexing genuinely slows down everyday file search - two independent trade-offs, which shouldn't be presented as a single grouped choice.`n`nSpecial case of DoSvc: unlike the other 4 services, DoSvc structurally refuses Set-Service -StartupType Disabled on many Windows configurations (the Service Control Manager blocks this full disable for this specific service) - when this command succeeds, DoSvc stays visible with Manual startup rather than Disabled, which is normal and expected. On some builds the Service Control Manager refuses ANY change to this service (error 'Access denied'): the command reads its state back and shows it: in yellow when DoSvc is already stopped with a Manual or Disabled startup (nothing more can be done), in red for any other state. This is expected for this service and not a malfunction of the toolbox. It therefore remains technically startable on demand (typically by Windows Update itself). To actually block peer-to-peer sharing independently of this service state, use 'Disable Delivery Optimization P2P' (category below), which acts via policy rather than stopping a service and is not affected by this limitation.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-delivery-optimization-p2p-state'
                   Label   = "Delivery Optimization P2P - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; $val = Get-ItemProperty -Path $path -Name DODownloadMode -ErrorAction SilentlyContinue; $mode = if ($val) { $val.DODownloadMode } else { $null }; if ($null -eq $mode) { $legend = 'not defined by policy - Windows applies its own default (also configurable via Settings, Windows Update, Advanced options, Delivery Optimization)' } elseif ($mode -eq 0) { $legend = 'HTTP only, no P2P sharing' } elseif ($mode -eq 1) { $legend = 'P2P with local network (LAN) devices only' } elseif ($mode -eq 2) { $legend = 'P2P within the defined group (Domain/DOGroupID)' } elseif ($mode -eq 3) { $legend = 'P2P Internet + LAN - sharing possible with unknown PCs on the Internet' } elseif ($mode -eq 99) { $legend = 'Simple mode - reliable HTTP with no P2P (functionally equivalent to 0)' } elseif ($mode -eq 100) { $legend = 'Bypass mode (BITS) - discouraged/deprecated on Windows 11' } else { $legend = 'non-standard value (' + $mode + ')' }; Write-Host ('Delivery Optimization policy (DODownloadMode): ' + $legend) -ForegroundColor Cyan; $svc = Get-Service -Name DoSvc -ErrorAction SilentlyContinue; if ($svc) { Write-Host ('DoSvc service: ' + $svc.Status + ' / startup ' + $svc.StartType) -ForegroundColor Cyan } else { Write-Host 'DoSvc service not found.' -ForegroundColor Yellow } } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Checks the peer-to-peer (P2P) sharing mode used by Delivery Optimization for Windows updates and Microsoft Store apps, as well as the state of the DoSvc service that carries it."
                   Help    = "Delivery Optimization spreads the downloading of Windows and Store app updates across several PCs (somewhat like torrent-style sharing), rather than each machine downloading entirely from Microsoft servers. Depending on the configured mode, the machine can both receive data from other PCs AND send data to them - including, depending on the setting, unknown PCs anywhere on the Internet, not just on the local network.`n`nVALUE LEGEND (DODownloadMode):`n0 = HTTP only, no P2P - the most conservative behavior, direct download from Microsoft only.`n1 = Sharing with local network (LAN) devices only.`n2 = Sharing within a defined group (used in corporate environments, via DOGroupID or domain membership).`n3 = Sharing extended to the Internet in addition to the local network - the machine can then distribute data to unknown PCs.`n99 = Simple mode - functionally equivalent to 0 (reliable HTTP, no P2P).`n100 = Bypass mode (switches to BITS) - discouraged on Windows 11, a source of documented download errors in this mode.`n`nIf no value is set by policy (the most common case on a Windows install not managed by a business), the setting visible in Settings > Windows Update > Advanced options > Delivery Optimization > 'Allow downloads from other devices' applies instead - with the scope (local network only, or Internet too) chosen there." }

                @{ Id      = 'priv-disable-delivery-optimization-p2p'
                   Label   = "Disable Delivery Optimization P2P"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -Name DODownloadMode -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Delivery Optimization forced to HTTP only (DODownloadMode=0) - no P2P sharing, neither receiving nor sending. The DoSvc service can keep running normally, with no impact.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "WARNING: blocks Delivery Optimization P2P sharing by policy (DODownloadMode=0) - no more sharing with other PCs, neither uploading nor downloading. Complements 'Disable telemetry services', which cannot fully stop DoSvc on many machines."
                   Help    = "Unlike 'Disable telemetry services' (which tries to stop and disable the DoSvc service itself, without fully succeeding for this specific service - Windows refuses full DoSvc disabling on many configurations, the maximum achievable being Manual startup), this command acts directly on the DODownloadMode policy: it lets the service keep running as-is but explicitly forbids it any use of sharing between PCs.`n`nThis approach is more reliable over time than stopping the service: Windows Update has self-repair mechanisms (notably via the Windows Update Medic Service and dedicated scheduled tasks) that can restore a service deemed necessary for updates to work correctly, even after a manual disable - a stopped/disabled service can therefore end up re-enabled with no warning, typically around a major update. The policy-based setting, on the other hand, is designed to be durably respected by Windows Update regardless of the service's state.`n`nNo loss of functionality for updates themselves: they keep downloading normally, just directly from Microsoft servers rather than via other PCs. To revert: remove the DODownloadMode value (or set it back to 1 for sharing limited to the local network only)." }

                @{ Id      = 'priv-windows-error-reporting-wer-state'
                   Label   = "Windows Error Reporting (WER) - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try {
    $settingsKey = 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting'
    $policyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'
    $setting = Get-ItemProperty -Path $settingsKey -Name Disabled -ErrorAction SilentlyContinue
    $policy = Get-ItemProperty -Path $policyKey -Name Disabled -ErrorAction SilentlyContinue
    $settingState = if ($setting -and $setting.Disabled -eq 1) { 'Disabled (Disabled = 1)' } else { 'Active (default behavior)' }
    $policyState = if ($policy -and $policy.Disabled -eq 1) { 'Disabled by policy (Disabled = 1)' } else { 'Not configured by policy' }
    Write-Host ('WER setting (Disabled): ' + $settingState) -ForegroundColor Cyan
    Write-Host ('WER policy (Disabled): ' + $policyState) -ForegroundColor Cyan
    $svc = Get-Service -Name WerSvc -ErrorAction SilentlyContinue
    if ($svc) { Write-Host ('WerSvc service: ' + $svc.Status + ' / startup ' + $svc.StartType) -ForegroundColor Cyan } else { Write-Host 'WerSvc service not found.' -ForegroundColor Yellow }
} catch {
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Checks whether automatically sending crash reports to Microsoft (Windows Error Reporting) is blocked by policy, along with the state of the WerSvc service that carries it."
                   Help    = "When an application or system component crashes, Windows Error Reporting collects information about the incident (and, depending on the nature of the crash, potentially a partial or full memory dump of the process at the moment of the crash) then offers to send it to Microsoft for analysis.`n`nThis risk isn't just theoretical: a memory dump captured at the moment of a crash can contain data that was in memory at that exact instant - typed passwords, session tokens, fragments of open documents - regardless of any targeted collection intent, simply because that's what happened to be in memory.`n`nThe WerSvc service is already covered by 'Disable telemetry services' (category above) - this command additionally checks the Disabled policy under Windows Error Reporting, which blocks the subsystem more broadly than just stopping the service (it also disables the associated Control Panel interface, and stays respected even if the service restarts for any reason)." }

                @{ Id      = 'priv-disable-windows-error-reporting-wer'
                   Label   = "Disable Windows Error Reporting (WER)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    # Both keys are set: the WER setting and the key written by the "Disable Windows Error Reporting" Group Policy.
    $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting', 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'
    foreach ($key in $keys) {
        if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
        New-ItemProperty -Path $key -Name Disabled -PropertyType DWord -Value 1 -Force | Out-Null
        $now = (Get-ItemProperty -Path $key -Name Disabled).Disabled
        if ($now -eq 1) {
            Write-Host ('Disabled = 1 set under ' + $key) -ForegroundColor Green
        } else {
            Write-Host ('Disabled is ' + $now + ' under ' + $key + ' - the change was not applied.') -ForegroundColor Red
        }
    }
} catch {
    Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Blocks sending crash reports to Microsoft by setting Disabled=1 under the Windows Error Reporting setting key and under its Group Policy key - complements stopping the WerSvc service already done by 'Disable telemetry services', for a more complete and durable subsystem disable."
                   Help    = "Applies Disabled=1 under both HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting (the WER setting) and HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting (the key written by the 'Disable Windows Error Reporting' Group Policy), so the subsystem stays disabled whichever of the two Windows consults - more complete than just stopping the service.`n`nNo loss of functionality for local diagnostics: events remain visible in Windows Event Viewer as usual, only sending to Microsoft and the associated interface are affected.`n`nTo revert: remove the Disabled value (or set it back to 0) under both keys.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-windows-copilot-state'
                   Label   = "Windows Copilot - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $u = Get-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -ErrorAction SilentlyContinue; $m = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -ErrorAction SilentlyContinue; $valU = if ($u) { $u.TurnOffWindowsCopilot } else { 'not defined' }; $valM = if ($m) { $m.TurnOffWindowsCopilot } else { 'not defined' }; Write-Host ('User policy (HKCU): ' + $valU) -ForegroundColor Cyan; Write-Host ('Machine policy (HKLM): ' + $valM) -ForegroundColor Cyan; if ($valU -eq 1 -or $valM -eq 1) { Write-Host 'Copilot is disabled by policy.' -ForegroundColor Green } else { Write-Host 'No explicit block - Copilot active by default if present on this build.' -ForegroundColor Yellow } } catch { Write-Host 'Unable to check Copilot policies.' -ForegroundColor Red }
'@
                   Desc    = "Checks whether Copilot integration (Windows' built-in AI assistant, distinct from Recall and any NPU) is explicitly blocked by policy, at both the user (HKCU) and machine (HKLM) level."
                   Help    = "Copilot is the conversational assistant built into Windows (sidebar or taskbar icon depending on the version): unlike Recall, it requires no particular hardware (no NPU needed) and has been widely rolled out since 2023-2024 on Windows 11. Using it sends the requests you make to Microsoft's cloud services to generate a response.`n`nThis command specifically checks the TurnOffWindowsCopilot policy, the official mechanism documented by Microsoft (identical to the one used by corporate management tools like Intune/GPO) to disable Copilot at the system level rather than just hiding its icon.`n`nVALUE LEGEND: 1 = Copilot disabled by policy (the name starts with 'TurnOff' - a value of 1 enables this block). 0 or 'not defined' = no explicit block imposed - depending on version and region, Copilot may then be present and active by default.`n`nDepending on the Windows build and feature updates, Copilot's implementation (name, location in the interface, distribution method) may have evolved since this policy was first introduced - worth checking case by case if the observed behavior doesn't match what this command reports." }

                @{ Id      = 'priv-disable-windows-copilot'
                   Label   = "Disable Windows Copilot"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot')) { New-Item -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -PropertyType DWord -Value 1 -Force | Out-Null; if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -PropertyType DWord -Value 1 -Force | Out-Null; Write-Host 'Copilot disabled by policy (HKCU + HKLM). Session restart recommended.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Blocks Copilot via explicit policy (HKCU + HKLM), the official mechanism documented by Microsoft. A session logoff/login or a restart may be needed for the interface to fully reflect this."
                   Help    = "Creates/modifies the TurnOffWindowsCopilot value both under HKCU (current user) and HKLM (the whole machine, requires the admin rights already provided by the Toolbox's auto-elevation) - identical to the official blocking mechanism used by enterprise management tools (Intune/GPO).`n`nDepending on the Windows version and how Copilot is distributed on the machine (built into the system or installed separately from the Microsoft Store), this policy may not cover every possible entry point - checking via 'Windows Copilot - state' after a restart is still recommended to confirm the effect.`n`nTo revert: remove the TurnOffWindowsCopilot value (or set it back to 0) in both keys, then restart the session.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-residual-edge-telemetry-state'
                   Label   = "Residual Edge telemetry - state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $p = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -ErrorAction SilentlyContinue; $names = 'MetricsReportingEnabled','PersonalizationReportingEnabled'; foreach ($n in $names) { $v = $p.$n; $display = if ($null -ne $v) { $v } else { 'not defined' }; Write-Host ($n + ' = ' + $display) -ForegroundColor Cyan } } catch { Write-Host 'Edge policy key not found - no setting imposed.' -ForegroundColor Yellow }
'@
                   Desc    = "Checks the state of two Edge policies related to sending usage/diagnostic statistics to Microsoft. Relevant to any machine where Edge stays installed (a system component on Windows 11), even if another browser is used day-to-day - Edge can keep running in the background (updates, WebView2, quick startup) independently of the main browser chosen."
                   Help    = "Detail of the two settings checked:`n`nMetricsReportingEnabled`nControls the sending of usage statistics and crash reports (UMA - User Metrics Analysis) to Microsoft from Edge.`n`nPersonalizationReportingEnabled`nControls whether Edge usage data can be used for content personalization purposes (suggestions, offers, Microsoft Rewards).`n`nOn Windows 11, Edge stays a system component even if another browser is set as default: its residual presence (background updates, WebView2 shared by other applications) can keep reporting data if these policies aren't explicitly set, regardless of the browser actually used day-to-day.`n`nVALUE LEGEND (identical for both): 0 = disabled, 1 or 'not defined' = active - standard polarity." }

                @{ Id      = 'priv-disable-residual-edge-telemetry'
                   Label   = "Disable residual Edge telemetry"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name MetricsReportingEnabled -PropertyType DWord -Value 0 -Force | Out-Null; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name PersonalizationReportingEnabled -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Residual Edge telemetry disabled by policy.' -ForegroundColor Green } catch { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Applies MetricsReportingEnabled=0 and PersonalizationReportingEnabled=0 under HKLM\SOFTWARE\Policies\Microsoft\Edge - reduces statistics and personalization data sent by Edge, without uninstalling the browser or affecting another browser installed on the machine."
                   Help    = "Creates the Edge policy key if absent and applies the two values detailed in 'Residual Edge telemetry - state' just above - refer to that command for the detail of each setting.`n`nOnly affects the Edge component itself (usage statistics, crash reports, personalization): no impact on another browser installed on the machine (Chrome, Firefox, Brave, LibreWolf, or other) or on Edge's day-to-day browsing features if it ends up being used anyway.`n`nTo revert: remove both values (or set them back to 1) under the Edge policy key.`n`nNOTE: undoing this returns to Windows defaults or to fixed values, not necessarily to what you had before. Write down the current state before running this command." }

                @{ Id      = 'priv-onedrive-sync-startup-state'
                   Label   = "OneDrive - sync/startup state"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $proc = Get-Process -Name OneDrive -ErrorAction SilentlyContinue; $processState = if ($proc) { 'running' } else { 'not started' }; $run = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name OneDrive -ErrorAction SilentlyContinue; $startupState = if ($run) { 'automatic startup active' } else { 'no automatic startup detected' }; $pol = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' -Name DisableFileSyncNGSC -ErrorAction SilentlyContinue; $policyState = if ($pol -and $pol.DisableFileSyncNGSC -eq 1) { 'sync blocked by policy' } else { 'no block by policy' }; Write-Host ('OneDrive process: ' + $processState) -ForegroundColor Cyan; Write-Host ('Automatic startup: ' + $startupState) -ForegroundColor Cyan; Write-Host ('Sync policy: ' + $policyState) -ForegroundColor Cyan } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Checks at a glance whether the OneDrive process is currently running, whether it's configured to start automatically with the session, and whether syncing is blocked by policy. Useful for confirming the actual state on a given machine before acting."
                   Help    = "Three independent checks:`n`nOneDrive process`nShows whether OneDrive.exe is currently running in memory, regardless of its startup mode (manual or automatic).`n`nAutomatic startup`nChecks for an entry in the current user's Run key (HKCU), the standard mechanism through which OneDrive relaunches on every logon.`n`nSync policy (DisableFileSyncNGSC)`nChecks whether the official policy for blocking OneDrive syncing (documented by Microsoft, identical to the one used in corporate environments) is applied at the machine level (HKLM).`n`nThese three states are independent: a OneDrive process can be running even with sync blocked by policy (the client stays present but inactive), and conversely an automatic-startup entry can exist without the process running at the exact moment of the check." }

                @{ Id      = 'priv-disable-onedrive-sync'
                   Label   = "Disable OneDrive sync"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
$policy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$blocked = $false
try {
    if (-not (Test-Path $policy)) { New-Item -Path $policy -Force | Out-Null }
    New-ItemProperty -Path $policy -Name DisableFileSyncNGSC -PropertyType DWord -Value 1 -Force | Out-Null
    if ((Get-ItemProperty -Path $policy -Name DisableFileSyncNGSC).DisableFileSyncNGSC -ne 1) { throw 'the value was not written' }
    $blocked = $true
    Write-Host 'Sync policy: blocked.' -ForegroundColor Green
} catch { Write-Host ('Sync policy: FAILED, nothing else was changed - ' + $_.Exception.Message) -ForegroundColor Red }
if ($blocked) {
    try {
        if ((Get-ItemProperty -Path $run).PSObject.Properties.Name -contains 'OneDrive') {
            Remove-ItemProperty -Path $run -Name OneDrive
            if ((Get-ItemProperty -Path $run).PSObject.Properties.Name -contains 'OneDrive') { throw 'the entry is still there' }
            Write-Host 'Automatic startup: removed.' -ForegroundColor Green
        } else { Write-Host 'Automatic startup: there was no entry.' -ForegroundColor Green }
    } catch { Write-Host ('Automatic startup: FAILED - ' + $_.Exception.Message) -ForegroundColor Red }
    try {
        if (@(Get-Process | Where-Object { $_.Name -eq 'OneDrive' }).Count -eq 0) {
            Write-Host 'OneDrive process: not running.' -ForegroundColor Green
        } else {
            Stop-Process -Name OneDrive -Force
            Start-Sleep -Seconds 1
            if (@(Get-Process | Where-Object { $_.Name -eq 'OneDrive' }).Count -eq 0) { Write-Host 'OneDrive process: stopped.' -ForegroundColor Green }
            else { Write-Host 'OneDrive process: still running.' -ForegroundColor Yellow }
        }
    } catch { Write-Host ('OneDrive process: could not be stopped - ' + $_.Exception.Message) -ForegroundColor Red }
}
'@
                   Desc    = "WARNING: blocks OneDrive sync via machine policy (DisableFileSyncNGSC), removes the current user's automatic-startup entry, and stops the process if running. Does not uninstall OneDrive - the component stays present but inactive."
                   Help    = "Combines the three actions needed for a complete, durable block, rather than just closing the process (which would then restart at the next logon):`n`n1. Applies DisableFileSyncNGSC=1 under HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive - the official mechanism documented by Microsoft preventing any syncing, including for other users on the same machine.`n`n2. Removes the OneDrive entry from the Run key (HKCU) that causes the client to automatically restart on every logon.`n`n3. Stops the OneDrive process if currently running, for an immediate effect without waiting for the next session.`n`nThe OneDrive component itself is not uninstalled by this command (no impact on any files already synced locally) - it stays present on disk but disabled. To revert: remove the DisableFileSyncNGSC value (or set it back to 0), which lets the user relaunch OneDrive manually if desired (automatic startup won't come back on its own, syncing will have to be relaunched/reconfigured manually)." }

            )
        }
        @{
            Name = 'Miscellaneous'
            Commands = @(
                @{ Id      = 'misc-battery-report'
                   Label   = "Battery report"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'battery-report.html'
powercfg /batteryreport /output $out
if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) {
    Start-Process $out
} else {
    Write-Host 'The battery report could not be generated (no battery on this machine?).' -ForegroundColor Yellow
}
'@
                   Desc    = "Generates a detailed HTML report on battery wear (current capacity vs original capacity, usage history) and opens it automatically." }

                @{ Id      = 'misc-power-diagnostic-report'
                   Label   = "Power diagnostic report"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'energy-report.html'
powercfg /energy /output $out
if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) {
    Start-Process $out
} else {
    Write-Host 'The power diagnostic report could not be generated.' -ForegroundColor Yellow
}
'@
                   Desc    = "Analyzes the system for 60 seconds and generates a report on power/sleep issues (drivers preventing sleep, USB errors, etc.)." }

                @{ Id      = 'misc-instant-cpu-load'
                   Label   = "Instant CPU load"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_Processor | Select-Object LoadPercentage
'@
                   Desc    = "Shows the CPU usage percentage at the moment of execution. A simple snapshot, not continuous monitoring." }

                @{ Id      = 'misc-disk-space-get-volume'
                   Label   = "Disk space (Get-Volume)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Volume
'@
                   Desc    = "Lists every partition with its free/total space in a readable format, faster to read than File Explorer." }

                @{ Id      = 'misc-available-power-states'
                   Label   = "Available power states"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'powercfg /a'
                   Desc    = "Shows which sleep/hibernation states are available on the machine, and why some are unavailable if that's the case (useful for diagnosing S3/Modern Standby)." }

                @{ Id      = 'misc-restart-pc'
                   Label   = "Restart PC"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'shutdown /r /t 0'
                   Desc    = "WARNING: restarts the machine IMMEDIATELY, with no delay. Closes all open applications with no prior confirmation from them."
                   Help    = "Important difference from a classic restart via the Start menu: this uses /t 0 (0-second delay), so Windows does NOT give open applications time to offer saving their current work - unlike a normal restart, which generally shows a 'do you want to save?' prompt for each affected application before closing.`n`nWhat this means in practice: any unsaved document at the moment you click (an Office file, code being edited, a filled-out web form...) is lost, with no warning. Only use this when you're certain your current work is saved, or for a deliberately quick restart with no prior check." }

                @{ Id      = 'misc-shut-down-pc'
                   Label   = "Shut down PC"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'shutdown /s /t 0'
                   Desc    = "WARNING: shuts down the machine IMMEDIATELY, with no delay. Closes all open applications with no prior confirmation from them."
                   Help    = "Same logic as 'Restart PC' but for a full shutdown: /t 0 means no delay, so no save prompt for open applications before closing. Any unsaved document at the moment you click is lost.`n`nDifference from sleep: this is a full shutdown (power cut), not sleep - on the next startup, Windows boots up entirely rather than instantly resuming where you left off. Only use this knowingly if you have unsaved work in progress." }

                @{ Id      = 'misc-directx-report-dxdiag'
                   Label   = "DirectX report (dxdiag)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$out = Join-Path $env:TEMP 'dxdiag.txt'
if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force -ErrorAction SilentlyContinue }
Write-Host 'Generating the DirectX report (this can take up to a minute)...' -ForegroundColor Cyan
Start-Process dxdiag -ArgumentList '/t', $out -Wait
$deadline = (Get-Date).AddSeconds(90)
while (((Get-Date) -lt $deadline) -and (-not (Test-Path -LiteralPath $out))) { Start-Sleep -Seconds 1 }
if (Test-Path -LiteralPath $out) {
    Start-Sleep -Seconds 2
    Start-Process notepad $out
} else {
    Write-Host 'The DirectX report was not generated.' -ForegroundColor Red
}
'@
                   Desc    = "Generates the DirectX diagnostic report (GPU, drivers, DirectX support) and opens it in Notepad. Useful for gaming troubleshooting." }

                @{ Id      = 'misc-windows-activation-status'
                   Label   = "Windows activation status"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'slmgr /xpr'
                   Desc    = "Shows Windows activation status (license active or not) in a popup window (slmgr's native behavior, not an error if the console below stays empty)." }

                @{ Id      = 'misc-empty-the-recycle-bin'
                   Label   = "Empty the Recycle Bin"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Script  = @'
try { Clear-RecycleBin -Confirm:$false -ErrorAction Stop; Write-Host 'Recycle Bin emptied.' -ForegroundColor Green } catch { if ($_.Exception -is [System.ComponentModel.Win32Exception] -and $_.Exception.NativeErrorCode -eq 2) { Write-Host 'Recycle Bin emptied.' -ForegroundColor Green } else { Write-Host ('Failed: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "WARNING: permanently deletes all content of the Recycle Bin, with no way to recover it. Check its content before launching if in doubt."
                   Help    = "Clear-RecycleBin empties the Recycle Bin on ALL of the machine's drives at once (not just C:), no file-by-file selection possible from this command. Files aren't moved elsewhere or archived - they're erased in the sense that the disk space they occupied is marked as free and reusable, with no second recovery layer.`n`nWhat this means in practice: unlike a simple drag-and-drop into the Recycle Bin (recoverable), this action is genuinely irreversible in Windows' normal operation - only a specialized data-recovery tool (which searches for traces on the disk before they're overwritten by new files) could potentially recover something, with no guarantee. If a recently deleted file might still have value, check the Recycle Bin's content before running this command rather than after." }

                @{ Id      = 'misc-general-system-information'
                   Label   = "General system information"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
$reg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
[PSCustomObject]@{OS=$os.Caption;Version=$reg.DisplayVersion;Build=($os.BuildNumber.ToString() + '.' + $reg.UBR.ToString());Manufacturer=$cs.Manufacturer;Model=$cs.Model;InstallDate=$os.InstallDate} | Format-List
'@
                   Desc    = "A quick ID card for the machine (Windows edition, version, build, manufacturer, model, install date). Uses Win32_OperatingSystem.Caption + the registry DisplayVersion/UBR rather than WindowsProductName (a known Microsoft bug, never fixed: the ProductName registry key stays frozen on 'Windows 10 [Edition]' even on an up-to-date Windows 11 install - Get-ComputerInfo inherits this flaw)." }

                @{ Id      = 'misc-open-maintenance-reports'
                   Label   = "Open Maintenance_Reports"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$root = $env:TOOLBOX_REPORTS
if (-not $root) { $root = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Maintenance_Reports' }
if (-not (Test-Path -LiteralPath $root)) { New-Item -ItemType Directory -Path $root -Force | Out-Null }
Invoke-Item -LiteralPath $root
'@
                   Desc    = "Directly opens the folder where all HTML/JSON reports generated by the maintenance script suite land." }

                @{ Id      = 'misc-active-powershell-version'
                   Label   = "Active PowerShell version"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$PSVersionTable
(Get-Command powershell.exe).Source
'@
                   Desc    = "Shows the exact PowerShell version resolved by 'powershell.exe' on this machine, plus the full path of the executable used. Useful for quickly checking whether powershell.exe points to PowerShell 7 or native Windows PowerShell 5.1 (the two can coexist depending on PATH)." }

                @{ Id      = 'misc-environment-variables'
                   Label   = "Environment variables"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-ChildItem Env: | Sort-Object Name | Format-Table -AutoSize
'@
                   Desc    = "Lists all active environment variables (PATH, TEMP, USERPROFILE, etc.), sorted by name. A basic but handy diagnostic for quickly checking a PATH value or a custom variable without opening System Properties." }

                @{ Id      = 'misc-unexpected-shutdown-restart-history'
                   Label   = "Unexpected shutdown/restart history"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Id,@{N='Type';E={if ($_.Id -eq 41) { 'Kernel-Power (abrupt cutoff: power outage, hardware crash, forced shutdown)' } else { 'EventLog 6008 (Windows itself detected an unplanned shutdown at the next startup)' }}} | Format-Table -AutoSize } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'No unexpected shutdown/restart found in the System log (good sign).' -ForegroundColor Green } else { Write-Host ('Unable to read the event log: ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Lists the last 10 unexpected shutdowns/restarts logged in the System log (event 41 Kernel-Power = abrupt cutoff with no clean Windows shutdown, event 6008 = Windows itself detected at the next startup that the previous shutdown wasn't planned). Distinct from 'Recent system errors' (Performance) which covers all generic errors: this one specifically targets cutoffs/crashes, a strong signal of a hardware, power, or low-level driver problem. Clear message if no matching event is found, instead of a blocking error."
                   Help    = "The two events have a different origin but point to the same symptom: a shutdown that did NOT go through Windows' normal closing sequence.`n`nEvent 41 (Kernel-Power): logged by the kernel at the next startup, when Windows notices the previous session never properly signaled its shutdown before disappearing - typically a power outage, a forced long press on the power button, a total crash (a severe BSOD with not even time to write the crash dump), or a hardware issue like a failing power supply or overheating triggering a hardware protection.`n`nEvent 6008 (EventLog): historically older, logs a similar finding ('the system restarted without shutting down cleanly beforehand') but coming from the EventLog service itself rather than the kernel - the two generally appear together for the same incident, not one instead of the other.`n`nAn isolated event isn't necessarily worrying (a genuine power outage, for instance). What deserves attention is RECURRENCE: several occurrences close together in time are a strong signal worth investigating on the power supply side (an aging or undersized PSU), overheating (check via a hardware monitoring tool, CPU/GPU temperatures), or an unstable low-level driver (GPU, chipset) rather than coincidence. Unrelated to a deliberate shutdown via 'Restart PC'/'Shut down PC' in this same catalog - those go through the normal sequence and generate neither event 41 nor 6008." }

                @{ Id      = 'misc-time-synchronization'
                   Label   = "Time synchronization"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'w32tm /query /status'
                   Desc    = "Shows the system clock's sync status: current time source (NTP server, hardware source...), last measured offset, and sync frequency. A significant clock offset can cause silent authentication failures (Kerberos), TLS connection failures, or scheduled task failures, with no explicit error message pointing to the time itself."
                   Help    = "The command queries the Windows Time service (W32Time), which by default syncs the system clock against an NTP server (time.windows.com by default, or another server if configured via GPO/registry) at a deliberately low frequency (roughly once a week) - the hardware clock (RTC) drifts very little between two syncs on modern hardware, a higher frequency brings no significant benefit.`n`nIf the command returns an error like 'the service has not been started' rather than a status report, that means the Windows Time service is currently stopped. In everyday desktop use, this service is often configured to start on demand rather than run permanently in the background, which is normal and not necessarily an anomaly to fix.`n`nAn offset of a few hundred milliseconds is normal and has no consequence. An offset of several seconds or more, on the other hand, can genuinely trigger Kerberos authentication failures (Windows' default tolerance is 5 minutes, but some services are stricter) or TLS certificate validation errors if the difference is large enough." }

                @{ Id      = 'misc-installed-printers'
                   Label   = "Installed printers"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-Printer -ErrorAction Stop | Select-Object Name,DriverName,PortName,Shared | Format-Table -AutoSize } catch { Write-Host 'No printer found or PrintManagement module unavailable.' -ForegroundColor Yellow }
'@
                   Desc    = "Lists installed printers (physical, virtual like Microsoft Print to PDF, and network), with their driver, port, and whether they're shared on the network. A simple inventory, absent from the catalog until now."
                   Help    = "Includes both physically connected printers (USB, network) and virtual printers natively provided by Windows (Microsoft Print to PDF, Microsoft XPS Document Writer) - the latter are normal and present by default on a standard Windows install, not an anomaly.`n`nThe Shared column shows whether the printer is shared on the local network, making it usable from other machines - useful information for a network exposure-surface audit, in the same spirit as 'Active network shares' just above in the Quick security category (a poorly configured or outdated shared printer driver can be an attack vector, as illustrated by the PrintNightmare vulnerability)." }

            )
        }
    )
}

# SIG # Begin signature block
# MIIFwgYJKoZIhvcNAQcCoIIFszCCBa8CAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCD5WfXWqBq56I4s
# Dr/tPGzJiQvKxLp1WQhS5e8eiGxeSaCCAygwggMkMIICDKADAgECAhB6X4r8AlBU
# p0MV3JpMuQ6sMA0GCSqGSIb3DQEBCwUAMCoxKDAmBgNVBAMMH05lcGhyZW4gUG93
# ZXJTaGVsbCBDb2RlIFNpZ25pbmcwHhcNMjYwNzA0MDIzMzIwWhcNMzEwNzA0MDI0
# MzIwWjAqMSgwJgYDVQQDDB9OZXBocmVuIFBvd2VyU2hlbGwgQ29kZSBTaWduaW5n
# MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA1JnV5AocUnAMNIG3nYF9
# 5mOQz5NzMYJqc9D6mq3pjRlmuYIgvYEuJL5dvt8eoAiUKd+XHTaY5wl+zt7LUon+
# TmEldVwfrYvROpI+5TDyBRc5BzY4uACsA4JUM4ienjX04BBKT3uH6JwHzBluWqcG
# Xrg16NqzDiae7WNzVrev+BME00mgSvBo3hKp3sHIvFQaAmjGXLyJd+llfnBpmoD9
# JnOxMKO7VFIlhAz5cEUnFu/xDLHgARdBUfXA5odScWKiDvygNZsH1vHo07Oo7pDK
# awR3bT6lcXWRXSUmawgE1mZra+b9qpeNol+5J+86zN83RccBKZBUtQQoyy+cv20x
# VQIDAQABo0YwRDAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMw
# HQYDVR0OBBYEFNxVaDYoNv8UXQWnbtEy/DTaQHjYMA0GCSqGSIb3DQEBCwUAA4IB
# AQCE4NqZbeximmbNEORyLxvIYiMQwP59B9R95blQQ/zugPSt4wab61yBbgO1E3mH
# mUdN0fCHhN/u0uB7h7ZBYw1w4hnzoiBac4UYzsXH4/D41gBjutbtDllRy6/zs3dl
# /hbbHAmwKXdjNVLG9cPkpWlkvKR1DJLMugU2uj+S6k+U7DfHo76sbAKqiu3biXtd
# mao6PP99EU7JBYZjsJ+BsnYcZ2KcnZ8TKiRuhSXoxAyPman7Z0BVo1H2O+fxd96b
# 4W8VclmpFh7T2CyRAHolwEy5coFYyueisO0PZg+nKwXr66+m1T1CBLQYwh79/SKO
# wGUJyU5RtTryD+hfLwkTQKVCMYIB8DCCAewCAQEwPjAqMSgwJgYDVQQDDB9OZXBo
# cmVuIFBvd2VyU2hlbGwgQ29kZSBTaWduaW5nAhB6X4r8AlBUp0MV3JpMuQ6sMA0G
# CWCGSAFlAwQCAQUAoIGEMBgGCisGAQQBgjcCAQwxCjAIoAKAAKECgAAwGQYJKoZI
# hvcNAQkDMQwGCisGAQQBgjcCAQQwHAYKKwYBBAGCNwIBCzEOMAwGCisGAQQBgjcC
# ARUwLwYJKoZIhvcNAQkEMSIEIAiZGzGTjsd5yQtPoB80EDQ8ulz3resBTZsrlGNR
# Vw3QMA0GCSqGSIb3DQEBAQUABIIBAMOT/zRoI5/oeu53wwezR4FbRS/jjUFKly/O
# o0yNcLEH/thxW+M0h816Xj9hSuzact5xvUHV4hXf/24vWJIq5hEpU9agO0rLQb+D
# 1P7hYWivdg3508sPNXPwZKMgRm3y0oeg4yKWC+ho0XNWEmPJC0P9EFFFNPhr1J+u
# tqhTM/Ls2tnMidG2fSWkKxx/1KjmLQd+74MyHpYRRRU4fp5JcoVWiGouj3I4aTE0
# ATyPnVMJ9E2gZrRGi4Ik7D+H4vJDTvLxefyJszCxzfHEEzIrSgVRzd4DudVHu0bY
# WRw0TuhDAEbh+mKlaB74pKa3q8PPggZscKF95+ltJoPI0Xt2sU8=
# SIG # End signature block
