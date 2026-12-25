#Requires -Version 5.1
<#
.SYNOPSIS
    Toolbox-SystemCommands - a WinForms launcher for Windows 11 maintenance, diagnostic and hardening commands.

.DESCRIPTION
    Shows the command catalog (Commands.psd1, same folder; optional Commands.Personnel.psd1) as a list of
    buttons. Each command opens in its own persistent console window, as administrator. Commands that change
    the system ask for a Yes/No confirmation first. Every launch is logged to
    Desktop\Maintenance_Reports\ToolboxCommands\History.log and can be exported as HTML or JSON.

    The script relaunches itself elevated (UAC prompt) when needed.

.PARAMETER SelfTest
    Runs the built-in checks (catalog integrity, logging, exports) and exits with code 0 (all passed) or 1.
    Needs no administrator rights and does not open the window.

.EXAMPLE
    .\Toolbox-SystemCommands.ps1

.EXAMPLE
    .\Toolbox-SystemCommands.ps1 -SelfTest

.NOTES
    Version : 2.7.2
    Author  : Nephren
    Changes : see CHANGELOG.md
    Catalog : see the header of Commands.psd1 for the format
#>

param(
    [switch]$SelfTest
)

$global:ToolboxVersion = '2.7.2'
$global:ToolboxBrand   = 'Nephren'
$global:ToolboxTitle   = 'Toolbox System Commands'

# Releases AND closes the single-instance mutex: without Dispose, a second start from the same PowerShell
# session would still find the object and report "already running".
function global:Close-InstanceMutex {
    if (-not $global:instanceMutex) { return }
    try { $global:instanceMutex.ReleaseMutex() } catch { }
    try { $global:instanceMutex.Dispose() } catch { }
    $global:instanceMutex = $null
}

# Will this PowerShell process still be there once the script ends? Yes with -NoExit, or when the script was
# typed into an interactive console (no -File / -Command on the command line). A shortcut running -File exits.
function global:Test-ConsoleStaysOpen {
    param([string[]]$CommandLine)
    foreach ($arg in @($CommandLine | Select-Object -Skip 1)) {
        if ($arg -notmatch '^[-/]') {
            if ($arg -like '*.ps1') { return $false }   # powershell.exe script.ps1
            continue
        }
        $name = $arg.Substring(1).ToLowerInvariant()
        if ($name.Length -ge 3 -and 'noexit'.StartsWith($name)) { return $true }
        # What follows -File / -Command / -EncodedCommand belongs to the script, not to PowerShell.
        if ($name -and ('file'.StartsWith($name) -or 'command'.StartsWith($name) -or 'encodedcommand'.StartsWith($name) -or $name -eq 'ec')) { return $false }
    }
    return $true
}

# Shows again the console hidden at startup, so that no invisible PowerShell is left behind.
function global:Restore-HiddenConsole {
    if (-not $global:hiddenConsole) { return }
    try { [void][ToolboxConsole.Window]::ShowWindow($global:hiddenConsole, 5) } catch { }   # SW_SHOW
    $global:hiddenConsole = $null
}
$global:hiddenConsole = $null

# ============================================================
# REGION: AUTO-ELEVATION
# ============================================================
if (-not $SelfTest) {
    Add-Type -AssemblyName System.Windows.Forms
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal(
        [Security.Principal.WindowsIdentity]::GetCurrent()
    )
    if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        if ([string]::IsNullOrWhiteSpace($PSCommandPath)) {
            [void][System.Windows.Forms.MessageBox]::Show(
                "The script cannot relaunch itself as administrator because it was not started from a saved .ps1 file.`n`nSave it to disk and run it from there, or start PowerShell as administrator.",
                $global:ToolboxTitle,
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            )
            exit 1
        }
        try {
            Start-Process powershell.exe -Verb RunAs -ErrorAction Stop -ArgumentList @(
                "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`""
            )
        } catch {
            [void][System.Windows.Forms.MessageBox]::Show(
                "Administrator rights are required and could not be obtained (the UAC prompt was cancelled or failed).`n`n$($_.Exception.Message)",
                $global:ToolboxTitle,
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            )
            exit 1
        }
        exit
    }

    # Single instance (per Windows session): the console is hidden below, so a second window would
    # otherwise be easy to start by accident and impossible to notice.
    try {
        $createdNew = $false
        $global:instanceMutex = New-Object System.Threading.Mutex($true, 'Local\Nephren.ToolboxSystemCommands', [ref]$createdNew)
        if (-not $createdNew) {
            [void][System.Windows.Forms.MessageBox]::Show(
                "Toolbox System Commands is already running (look for its window or the taskbar icon).",
                $global:ToolboxTitle,
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information
            )
            Close-InstanceMutex   # or this console keeps the name busy after the other window is closed
            exit 0
        }
    } catch {
        # A failing mutex must never prevent the tool from starting.
    }

    # Hides this process's own console window (Win32 call, done once already running: combining
    # Start-Process -Verb RunAs with -WindowStyle Hidden is unreliable and can prevent the elevated
    # process from starting at all).
    try {
        Add-Type -Name Window -Namespace ToolboxConsole -MemberDefinition '
            [DllImport("kernel32.dll")]
            public static extern IntPtr GetConsoleWindow();
            [DllImport("user32.dll")]
            public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
        '
        $consoleHandle = [ToolboxConsole.Window]::GetConsoleWindow()
        if ($consoleHandle -ne [IntPtr]::Zero) {
            # ShowWindow returns $true if the window was visible: only then, and only if the console outlives
            # the script, is it remembered to be shown again.
            $wasVisible = [ToolboxConsole.Window]::ShowWindow($consoleHandle, 0)  # SW_HIDE
            if ($wasVisible -and (Test-ConsoleStaysOpen ([Environment]::GetCommandLineArgs()))) {
                $global:hiddenConsole = $consoleHandle
            }
        }
    } catch { }
}
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ------------------------------------------------------------
# Paths. The Desktop is resolved through the shell folder API (a Desktop redirected to OneDrive is
# NOT under %USERPROFILE%\Desktop). Folders are created lazily, only when something is written.
# ------------------------------------------------------------
function global:Get-DesktopPath {
    $desktop = $null
    try { $desktop = [Environment]::GetFolderPath('Desktop') } catch { }
    if ([string]::IsNullOrWhiteSpace($desktop)) {
        $base = $env:USERPROFILE
        if ([string]::IsNullOrWhiteSpace($base)) { $base = $HOME }
        $desktop = Join-Path $base 'Desktop'
    }
    return $desktop
}

$global:reportsRoot = Join-Path (Get-DesktopPath) 'Maintenance_Reports'
$global:logDir      = Join-Path $global:reportsRoot 'ToolboxCommands'
$global:logFile     = Join-Path $global:logDir 'History.log'
$global:favFile     = Join-Path $global:logDir 'Favorites.txt'
$global:errorFile   = Join-Path $global:logDir 'Errors.log'
# Inherited by every console window the toolbox opens: catalog scripts use it to find the reports folder.
$env:TOOLBOX_REPORTS = $global:reportsRoot

function global:Initialize-LogDir {
    if (-not (Test-Path -LiteralPath $global:logDir)) {
        New-Item -Path $global:logDir -ItemType Directory -Force -ErrorAction Stop | Out-Null
    }
}

# Machine context, captured once at startup
# Environment variables can be missing in unusual contexts; an empty value would make the log line unreadable.
$global:machineName = $env:COMPUTERNAME
if ([string]::IsNullOrWhiteSpace($global:machineName)) { try { $global:machineName = [Environment]::MachineName } catch { } }
if ([string]::IsNullOrWhiteSpace($global:machineName)) { $global:machineName = 'unknown' }
$global:userName = $env:USERNAME
if ([string]::IsNullOrWhiteSpace($global:userName)) { try { $global:userName = [Environment]::UserName } catch { } }
if ([string]::IsNullOrWhiteSpace($global:userName)) { $global:userName = 'unknown' }
try {
    # Win32_OperatingSystem.Caption is reliable on Windows 11 (the registry ProductName stays frozen on
    # "Windows 10"); DisplayVersion comes from the registry.
    $winReg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop
    $osCaption = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).Caption
    $global:winInfo = "$osCaption $($winReg.DisplayVersion)".Trim()
} catch {
    $global:winInfo = "Windows (unknown version)"
}

# Category collapse state (Group -> $true if collapsed)
$global:collapsedGroups = @{}
$global:favorites = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)

# ------------------------------------------------------------
# User messages and error reporting. In GUI mode the console is hidden, so an error that is only
# written to the error stream would be invisible: it is logged to Errors.log and shown once in a
# dialog (at most 3 dialogs per session, to avoid a storm if a handler fails repeatedly).
# ------------------------------------------------------------
$global:errorDialogCount = 0

function global:Show-ToolboxMessage {
    param(
        [string]$Text,
        [string]$Title = $global:ToolboxTitle,
        [string]$Buttons = 'OK',
        [string]$Icon = 'Information',
        [string]$Default = 'Button1'
    )
    # Enum casts are done here, at call time, so that no System.Windows.Forms type is needed when the
    # script is parsed.
    return [System.Windows.Forms.MessageBox]::Show(
        $Text, $Title,
        [System.Windows.Forms.MessageBoxButtons]$Buttons,
        [System.Windows.Forms.MessageBoxIcon]$Icon,
        [System.Windows.Forms.MessageBoxDefaultButton]$Default
    )
}

function global:Write-ToolboxError {
    param(
        [string]$Where,
        $ErrorRecord
    )
    $message = if ($ErrorRecord -is [System.Exception]) { $ErrorRecord.Message }
               elseif ($ErrorRecord -and $ErrorRecord.Exception) { $ErrorRecord.Exception.Message }
               else { [string]$ErrorRecord }
    $logFailure = ''
    try {
        Initialize-LogDir
        $line = "[{0}] {1}: {2}" -f (Get-LogTimestamp), $Where, ($message -replace '\s*[\r\n]+\s*', ' ')
        Add-Content -Path $global:errorFile -Value $line -Encoding UTF8 -ErrorAction Stop
    } catch { $logFailure = $_.Exception.Message }
    $where_ = if ($logFailure) { "Errors.log could not be written ($logFailure), so these details are not saved anywhere." }
              else { 'Details are in Errors.log next to the history files.' }
    $global:lastErrorText = "An error occurred ($Where):`n`n$message`n`n$where_"
    if ($global:errorDialogCount -lt 3 -and -not $SelfTest) {
        $global:errorDialogCount++
        try {
            [void](Show-ToolboxMessage -Text $global:lastErrorText -Icon Error)
        } catch { }
    }
}

# ------------------------------------------------------------
# Text helpers (pure functions)
# ------------------------------------------------------------
function global:Get-LogTimestamp {
    return (Get-Date).ToString('yyyy-MM-dd HH:mm:ss', [System.Globalization.CultureInfo]::InvariantCulture)
}

# Collapses any line break into a single-line text (log lines must stay one line each).
function global:ConvertTo-SingleLine {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    $parts = @($Text -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    $joined = $parts -join '; '
    return ($joined -replace ';\s*;', ';')
}

# cmd.exe's "title" command takes the rest of the line literally up to & | < > : those characters (and
# % and ^) would break the "/k title X && command" line, so they are replaced in the window title only.
function global:ConvertTo-CmdTitle {
    param([string]$Title)
    $t = $Title -replace '[&|<>^%"]', ' '
    return ($t -replace '\s{2,}', ' ').Trim()
}

# Readable text of a command line for logs/exports: decodes -EncodedCommand (Base64, UTF-16LE), also in
# the variants written by older versions (powershell -NoExit -EncodedCommand ..., pwsh, -NoProfile...).
function global:Resolve-DisplayCommand {
    param([string]$Cmd)
    if ($Cmd -match '^(?:"[^"]*[\\/](?:powershell|pwsh)(?:\.exe)?"|(?:[^\s"]*[\\/])?(?:powershell|pwsh)(?:\.exe)?)\s+(?:-\w+\s+)*?-EncodedCommand\s+[''"]?(?<b64>[A-Za-z0-9+/=]+)[''"]?\s*$') {
        try {
            return [System.Text.Encoding]::Unicode.GetString([Convert]::FromBase64String($Matches['b64'])) + " (decoded from -EncodedCommand)"
        } catch {
            return $Cmd
        }
    }
    return $Cmd
}

# Full path of Windows PowerShell 5.1. cmd.exe looks for an unqualified "powershell" in the CURRENT DIRECTORY
# first, so the child console is started by full path (falls back to the bare name if the file is not found).
function global:Get-WindowsPowerShellPath {
    $root = $env:SystemRoot
    if (-not [string]::IsNullOrWhiteSpace($root)) {
        $candidate = Join-Path $root 'System32\WindowsPowerShell\v1.0\powershell.exe'
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    return 'powershell'
}

# Builds what is actually launched (Launch) and what is shown/copied/logged (Display) for a catalog entry.
# Script = PowerShell source, encoded here (no cmd.exe escaping needed); Cmd = native command line.
function global:Resolve-ToolboxCommand {
    param(
        [string]$Cmd,
        [string]$Script
    )
    if (-not [string]::IsNullOrWhiteSpace($Script)) {
        $text = $Script.Trim()
        $b64  = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($text))
        # -NoProfile: the console runs elevated, so a profile script (user-writable) must not be executed in it.
        # The path is quoted only if it contains a space (the usual C:\WINDOWS needs no quotes inside the cmd /k line).
        $exe = Get-WindowsPowerShellPath
        if ($exe -match '\s') { $exe = '"' + $exe + '"' }
        return [PSCustomObject]@{ Launch = "$exe -NoProfile -NoExit -EncodedCommand $b64"; Display = $text }
    }
    return [PSCustomObject]@{ Launch = $Cmd; Display = (Resolve-DisplayCommand $Cmd) }
}

# ------------------------------------------------------------
# History log. Line format (one line per launch):
#   [yyyy-MM-dd HH:mm:ss +01:00] PC=.. | User=.. | Win=.. | Sens=0/1 | PID=.. | Id=.. | Title -> command
# Older formats (dd/MM/yyyy dates, no UTC offset, no Sens, no PID, no Id) are still read.
# Sens=1 means "a confirmation was required".
# ------------------------------------------------------------
function global:Write-CommandLog {
    param(
        [string]$Title,
        [string]$Command,
        [int]$ProcessId = 0,
        [bool]$Sensitive = $false,
        [string]$Id = ''
    )
    try {
        Initialize-LogDir
        $pidPart  = if ($ProcessId -gt 0) { "PID=$ProcessId" } else { "PID=?" }
        $sens     = if ($Sensitive) { 1 } else { 0 }
        $safeTitle = (ConvertTo-SingleLine $Title) -replace ' -> ', ' - '
        $display  = ConvertTo-SingleLine (Resolve-DisplayCommand $Command)
        $idPart   = if ($Id -cmatch '^[a-z0-9][a-z0-9-]*$') { "Id=$Id | " } else { '' }
        # UTC offset, so that logs from machines in different time zones can be compared.
        $stamp    = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss zzz', [System.Globalization.CultureInfo]::InvariantCulture)
        $entry = "[{0}] PC={1} | User={2} | Win={3} | Sens={4} | {5} | {6}{7} -> {8}" -f `
            $stamp, $global:machineName, $global:userName, $global:winInfo, $sens, $pidPart, $idPart, $safeTitle, $display
        Add-Content -Path $global:logFile -Value $entry -Encoding UTF8 -ErrorAction Stop
        return $true
    } catch {
        Write-ToolboxError -Where 'Writing History.log' -ErrorRecord $_
        return $false
    }
}

# How a catalog command is started: cmd.exe /d (no AutoRun registry command), by full path, from a trusted
# working directory (cmd resolves unqualified commands in the current directory first).
function global:New-ConsoleLaunchSpec {
    param([string]$Title, [string]$Launch)
    $filePath = $env:ComSpec
    if ([string]::IsNullOrWhiteSpace($filePath) -or -not (Test-Path -LiteralPath $filePath)) { $filePath = 'cmd.exe' }
    $workDir = $null
    if (-not [string]::IsNullOrWhiteSpace($env:SystemRoot)) {
        $system32 = Join-Path $env:SystemRoot 'System32'
        if (Test-Path -LiteralPath $system32) { $workDir = $system32 }
    }
    return [PSCustomObject]@{
        FilePath         = $filePath
        Arguments        = "/d /k title $(ConvertTo-CmdTitle $Title) && $Launch"
        WorkingDirectory = $workDir
    }
}

# Launches a command in a new, persistent console window (cmd /k keeps it open to read the result).
function global:Invoke-ConsoleCommand {
    param(
        [string]$Id,
        [string]$Title,
        [string]$Launch,
        [string]$Display,
        [string]$Desc,
        [bool]$RequireConfirm,
        [bool]$Sensitive
    )

    if ($RequireConfirm) {
        $message = "$Desc`n`nConfirm launching:`n$Title ?"
        $result = Show-ToolboxMessage -Text $message -Title 'Confirmation required' -Buttons YesNo -Icon Warning -Default Button2
        if ($result -ne [System.Windows.Forms.DialogResult]::Yes) { return }
    }

    $spec = New-ConsoleLaunchSpec -Title $Title -Launch $Launch
    if ($spec.Arguments.Length -gt 8000) {
        # cmd.exe refuses command lines above 8191 characters.
        [void](Show-ToolboxMessage -Text "This command is too long to be launched through cmd.exe ($($spec.Arguments.Length) characters, limit 8191).`n`nShorten the script in the catalog." -Icon Error)
        return
    }
    try {
        # -PassThru gives the PID without waiting for the window to be closed.
        $startArgs = @{ FilePath = $spec.FilePath; ArgumentList = $spec.Arguments; PassThru = $true; ErrorAction = 'Stop' }
        if ($spec.WorkingDirectory) { $startArgs.WorkingDirectory = $spec.WorkingDirectory }
        $proc = Start-Process @startArgs
    } catch {
        Write-ToolboxError -Where "Launching '$Title'" -ErrorRecord $_
        return
    }
    [void](Write-CommandLog -Title $Title -Command $Display -ProcessId $proc.Id -Sensitive $Sensitive -Id $Id)
}

# ------------------------------------------------------------
# Favorites (stored by command Id, one per line). Lines holding a former Label are migrated to the Id.
# ------------------------------------------------------------
function global:Import-Favorites {
    param(
        [string]$Path,
        [hashtable]$LabelToId,
        [System.Collections.Generic.HashSet[string]]$KnownIds
    )
    $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $changed = $false
    $readError = $null
    if (Test-Path -LiteralPath $Path) {
        try {
            $lines = @(Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction Stop)
        } catch {
            $lines = @()
            $readError = $_.Exception.Message
        }
        foreach ($line in $lines) {
            if ([string]::IsNullOrWhiteSpace($line)) { continue }
            $key = $line.Trim()
            if ($KnownIds -and $KnownIds.Contains($key)) { [void]$set.Add($key); continue }
            if ($LabelToId -and $LabelToId.ContainsKey($key)) { [void]$set.Add([string]$LabelToId[$key]); $changed = $true; continue }
            [void]$set.Add($key)   # unknown: possibly from a catalog that is not loaded right now, never dropped
        }
    }
    return [PSCustomObject]@{ Set = $set; Changed = $changed; Error = $readError }
}

$global:favoritesReadError = $null

function global:Save-Favorites {
    # If the file could not be read at startup the in-memory set is empty: writing it would erase the user's favorites.
    if ($global:favoritesReadError) {
        Write-ToolboxError -Where 'Saving favorites' -ErrorRecord "Favorites.txt could not be read at startup ($($global:favoritesReadError)), so it is left untouched. Fix the file or delete it, then restart the toolbox."
        return
    }
    try {
        Initialize-LogDir
        $lines = [string[]]@($global:favorites | Sort-Object)
        [System.IO.File]::WriteAllLines($global:favFile, $lines, (New-Object System.Text.UTF8Encoding($true)))
    } catch {
        Write-ToolboxError -Where 'Saving favorites' -ErrorRecord $_
    }
}

# ------------------------------------------------------------
# History parsing
# ------------------------------------------------------------
function global:ConvertTo-IsoLogDate {
    param([string]$Text)
    $t = $Text.Trim()
    $m = $null
    if ($t -match '^(?<y>\d{4})-(?<mo>\d{2})-(?<d>\d{2})[ T](?<h>\d{2}):(?<mi>\d{2}):(?<s>\d{2})(?:\s*(?<off>[+-]\d{2}:\d{2}))?') {
        $m = $Matches
    }
    # Legacy: dd/MM/yyyy HH:mm:ss, where the separators followed the machine's culture (/ . -  and : or .)
    elseif ($t -match '^(?<d>\d{2})[./-](?<mo>\d{2})[./-](?<y>\d{4})\s+(?<h>\d{2})[:.](?<mi>\d{2})[:.](?<s>\d{2})') {
        $m = $Matches
    }
    if ($m) {
        $key  = '{0}-{1}-{2}' -f $m['y'], $m['mo'], $m['d']
        $date = '{0} {1}:{2}:{3}' -f $key, $m['h'], $m['mi'], $m['s']
        # The digits must also form a date that exists (2026-19-45 does not).
        $parsed = [datetime]::MinValue
        if ([datetime]::TryParseExact($date, 'yyyy-MM-dd HH:mm:ss', [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::None, [ref]$parsed)) {
            return [PSCustomObject]@{ Date = $date; Key = $key; Offset = [string]$m['off'] }
        }
    }
    return [PSCustomObject]@{ Date = $t; Key = 'Unknown'; Offset = '' }
}

$global:lastHistorySkipped = 0

function global:Get-HistoryEntries {
    param([string]$Path = $global:logFile)
    $global:lastHistorySkipped = 0
    if (-not (Test-Path -LiteralPath $Path)) { return @() }

    $skipped = 0
    $rows = foreach ($line in @(Get-Content -LiteralPath $Path -Encoding UTF8)) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line -match '^\[(?<date>[^\]]+)\] PC=(?<pc>.+?) \| User=(?<user>.+?) \| Win=(?<win>.+?) \| (?:Sens=(?<sens>[01]) \| )?(?:PID=(?<pid>\d+|\?) \| )?(?:Id=(?<id>[a-z0-9][a-z0-9-]*) \| )?(?<title>.+?) -> (?<cmd>.+)$') {
            $when  = ConvertTo-IsoLogDate $Matches['date']
            $title = $Matches['title'].Trim()
            # Entries written before v2.6.0 carry no Sens flag: fall back to the current catalog.
            $sens = if ($Matches['sens']) { $Matches['sens'] -eq '1' } else { ($global:sensitiveTitles -and $global:sensitiveTitles.Contains($title)) }
            [PSCustomObject]@{
                Date    = $when.Date
                DateKey = $when.Key
                Offset  = $when.Offset
                PC      = $Matches['pc'].Trim()
                User    = $Matches['user'].Trim()
                Win     = $Matches['win'].Trim()
                PID     = if ($Matches['pid']) { $Matches['pid'].Trim() } else { '' }
                Id      = [string]$Matches['id']
                Title   = $title
                Sens    = [bool]$sens
                Cmd     = Resolve-DisplayCommand ($Matches['cmd'].Trim())
            }
        } else {
            $skipped++
        }
    }
    $global:lastHistorySkipped = $skipped
    return @($rows)
}

# ------------------------------------------------------------
# HTML history report (pure: builds the HTML text, no I/O)
# ------------------------------------------------------------
function global:ConvertTo-HtmlText {
    param($Value)
    return [System.Net.WebUtility]::HtmlEncode([string]$Value)
}

$global:historyTemplate = @'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>History - Toolbox System Commands</title>
<style>
*{box-sizing:border-box;margin:0;padding:0}
:root{
  --bg:       #080b12;
  --bg2:      #0d1117;
  --bg3:      #111827;
  --bg4:      #1a2235;
  --bg5:      #0a0f1a;
  --border:   #1e2d45;
  --border2:  #243350;
  --accent:   #00d4ff;
  --accent2:  #0099cc;
  --accent3:  #005f80;
  --purple:   #7c6af7;
  --yellow:   #ffb347;
  --text:     #e2e8f0;
  --text2:    #94a3b8;
  --text3:    #475569;
}
body{background:var(--bg);color:var(--text);font-family:'Segoe UI',system-ui,sans-serif;font-size:13px;line-height:1.6;min-height:100vh}
::-webkit-scrollbar{width:12px;height:12px}
::-webkit-scrollbar-track{background:var(--bg2)}
::-webkit-scrollbar-thumb{background:var(--border2);border-radius:6px;border:3px solid var(--bg2)}
::-webkit-scrollbar-thumb:hover{background:var(--accent3)}
header{background:linear-gradient(160deg,#060c1a 0%,#0a1628 50%,#060a14 100%);border-bottom:2px solid var(--accent3);padding:32px 48px 24px;position:relative;overflow:hidden}
header::before{content:'';position:absolute;top:0;left:0;right:0;bottom:0;background:radial-gradient(ellipse at 20% 50%,rgba(0,212,255,.06) 0%,transparent 60%),radial-gradient(ellipse at 80% 20%,rgba(124,106,247,.05) 0%,transparent 50%);pointer-events:none}
.titlerow{display:flex;align-items:flex-end;gap:0;position:relative;z-index:1}
.title-text h1{font-family:'Cascadia Code','Consolas','Courier New',monospace;font-size:26px;font-weight:700;color:var(--accent);text-shadow:0 0 20px rgba(0,212,255,.4);letter-spacing:1px;margin:0 0 10px 0}
.logo-sub{font-family:'Cascadia Code','Consolas',monospace;font-size:12px;color:var(--text2);letter-spacing:2px;margin-bottom:14px}
.logo-sub b{color:var(--accent)}
.meta-bar{display:flex;flex-wrap:wrap;gap:8px 24px;font-size:11.5px;color:var(--text3);border-top:1px solid var(--border);padding-top:12px;margin-top:4px;position:relative;z-index:1}
.meta-bar span{display:flex;align-items:center;gap:6px}
.meta-bar b{color:var(--text2)}
.meta-dot{width:5px;height:5px;border-radius:50%;background:var(--accent);display:inline-block;box-shadow:0 0 6px var(--accent)}
main{padding:24px 48px 64px}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:12px;margin-bottom:22px}
.stat-card{background:var(--bg3);border:1px solid var(--border);border-radius:8px;padding:14px 16px}
.stat-card .num{font-size:22px;font-weight:700;color:var(--accent);line-height:1.2}
.stat-card .lbl{font-size:11px;color:var(--text3);text-transform:uppercase;letter-spacing:.05em;margin-top:2px}
.stat-card.warn .num{color:var(--yellow)}
.searchbar{margin-bottom:18px;position:sticky;top:12px;z-index:5}
.searchbar input{width:100%;max-width:380px;padding:10px 14px;background:var(--bg3);border:1px solid var(--border2);color:var(--text);border-radius:6px;font-size:13px;transition:border-color .15s,box-shadow .15s}
.searchbar input::placeholder{color:var(--text3)}
.searchbar input:focus{outline:none;border-color:var(--accent);box-shadow:0 0 0 3px rgba(0,212,255,.12)}
table{border-collapse:collapse;width:100%}
th,td{padding:9px 12px;border-bottom:1px solid var(--border);text-align:left;font-size:13px;vertical-align:top}
th{color:var(--accent);text-transform:uppercase;font-size:11px;letter-spacing:.05em;background:var(--bg5);position:sticky;top:52px}
tr.row{transition:background-color .1s}
tr.row:hover{background:var(--bg3)}
tr.row.sensible{background:rgba(255,179,71,.06)}
tr.row.sensible:hover{background:rgba(255,179,71,.12)}
tr.daysep{cursor:pointer;user-select:none}
tr.daysep td{background:var(--bg4);color:var(--accent);font-weight:700;font-size:12.5px;text-transform:uppercase;letter-spacing:.05em;padding:12px;border-bottom:1px solid var(--border2)}
tr.daysep:hover td{background:#212c45}
tr.daysep .count{color:var(--text3);font-weight:400;text-transform:none;letter-spacing:normal;margin-left:8px}
.chevron{display:inline-block;margin-right:8px;transition:transform .18s;color:var(--purple)}
tr.daysep.collapsed .chevron{transform:rotate(-90deg)}
.label-sensible{color:var(--yellow);font-weight:600}
.label-sensible::before{content:"⚠ "}
code{color:var(--accent2);background:var(--bg4);padding:2px 6px;border-radius:4px;font-family:Consolas,'Cascadia Code',monospace;font-size:12px;word-break:break-all}
details summary{cursor:pointer;color:var(--purple);font-size:12px;list-style:none}
details summary::-webkit-details-marker{display:none}
details summary::before{content:"▸ "}
details[open] summary::before{content:"▾ "}
details[open] summary{margin-bottom:6px;display:block}
th.pc,td.pc,th.user,td.user{white-space:nowrap}
</style>
</head>
<body>

<header>
  <div class="titlerow">
    <div class="title-text">
      <h1>History - Toolbox System Commands</h1>
      <div class="logo-sub">by <b>%%BRAND%%</b> &middot; v%%VERSION%%</div>
    </div>
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="9.39 8.477 484.197 428.149" style="width:76px;height:76px;margin-left:24px;align-self:flex-end;filter:drop-shadow(0 0 12px rgba(0,212,255,.4));flex-shrink:0"><path d="m347.015 235.334 42.877-112.525 67.515 25.727-42.877 112.524z" fill="#a8ce81"/><path d="m303.267 350.143 42.92-112.634 67.514 25.726-42.919 112.634z" fill="#fddb1d"/><path d="m263.921 207.033 42.879-112.525 67.406 25.685-42.877 112.525z" fill="#ef7066"/><path d="m220.505 320.972 42.588-111.764 67.406 25.685-42.588 111.764z" fill="#6eaed7"/><path d="m415.69 247.559c-12.962-10.418-30.606-21.623-53.002-30.158-1.455-.43-2.827-1.077-4.131-1.574l33.307-87.41c1.755.295 3.277.875 4.893 1.864 22.194 8.083 39.661 19.097 52.64 29.147zm-44.284 116.221a216.14 216.14 0 0 0 -53.045-30.048c-1.496-.321-2.91-.86-4.131-1.574l34.136-89.586c1.673.513 3.236.984 4.893 1.865 22.153 8.192 39.62 19.206 52.392 29.8zm122.181-212.166s-25.485-37.351-81.827-59.07c-56.66-21.216-98.7-15.447-98.482-15.364l-15.038 39.466c-.135-.3 27.632-5.533 68.583 3.971l-33.597 88.172c-41.045-9.913-68.776-3.795-68.693-4.013l-10.29 27.33s27.736-7.111 69.123 2.558l-34.717 91.108c-33.74-8.499-58.772-7.828-67.506-6.798l-14.5 38.052c10.873-1.087 47.89-2.17 95.075 15.809 56.467 21.392 82.284 57.873 82.408 57.547zm-241.467-32.87 14.747-38.705 41.45-2.259-14.748 38.705zm-91.514 240.162 14.748-38.704 41.45-2.259-14.5 38.052zm16.364-42.944 13.38-35.117 41.492-2.367-13.423 35.225zm60.11-157.752 13.382-35.118 41.45-2.259-13.381 35.117zm-30.034 78.821 13.381-35.116 41.45-2.26-13.381 35.117zm-15.038 39.466 13.38-35.117 41.45-2.26-13.38 35.117zm30.035-78.823 13.422-35.225 41.45-2.259-13.423 35.225zm-10.213-90.174 11.476-30.115 40.145-2.756-11.766 30.876zm-110.927-84.974 4.93-12.937 16.36-1.112-4.93 12.937zm76.852 67.881 8.99-23.592 35.117-2.306-9.03 23.7zm-28.691-20.768 6.835-17.94 28.455-1.483-6.836 17.94zm-24.068-24.734 5.469-14.351 23.495-.884-5.179 13.59zm40.932 183.057 11.476-30.115 39.855-1.995-11.475 30.115zm-110.927-84.974 4.93-12.938 16.36-1.111-5.178 13.59zm76.852 67.881 9.031-23.7 35.077-2.198-9.032 23.7zm-28.691-20.769 6.835-17.938 28.455-1.484-6.835 17.939zm-24.067-24.734 5.22-13.698 23.743-1.536-5.179 13.59zm41.222 182.297 11.475-30.115 40.145-2.757-11.475 30.116zm-110.927-84.974 5.178-13.59 16.112-.46-4.93 12.938zm77.1 67.229 8.74-22.94 35.119-2.307-8.783 23.05zm-28.691-20.769 6.587-17.287 28.454-1.483-6.587 17.286zm-24.026-24.843 5.178-13.59 23.495-.883-5.178 13.59z" fill="#000101"/><path d="m114.017 84.174 4.889-12.83 17.411-1.582-4.888 12.829zm88.133 61.472 9.529-25.006 32.364-1.612-9.28 24.353zm-34.836-17.383 7.913-20.766 29.355-1.887-7.913 20.766zm-29.271-19.247 6.049-15.873 22.733-1.173-6.007 15.764zm-50.589-48.909 4.102-10.763 12.995-.776-4.101 10.764zm11.525 63.532 4.93-12.938 17.411-1.583-4.93 12.938zm88.133 61.472 9.57-25.114 32.612-2.265-9.528 25.006zm-34.588-18.035 7.664-20.113 29.397-1.996-7.954 20.874zm-29.478-18.703 6.007-15.764 22.734-1.174-5.758 15.112zm-50.63-48.8 4.392-11.525 12.995-.775-4.392 11.524z" fill="#ef7066"/><path d="m68.115 204.635 4.93-12.937 17.122-.822-4.93 12.938zm87.844 62.234 9.57-25.114 32.653-2.374-9.57 25.114zm-34.547-18.144 7.913-20.766 29.107-1.235-7.664 20.113zm-29.229-19.355 5.717-15.004 22.733-1.173-5.717 15.003zm-50.92-48.04 4.391-11.524 12.995-.776-4.35 11.416zm11.814 62.77 4.93-12.937 17.122-.822-4.93 12.938zm88.133 61.473 9.28-24.353 32.654-2.374-9.57 25.115zm-34.836-17.383 7.913-20.765 29.397-1.996-7.955 20.874zm-29.229-19.355 5.717-15.004 23.023-1.934-6.007 15.764zm-50.631-48.801 4.102-10.763 12.995-.775-4.101 10.763z" fill="#6eaed7"/></svg>
  </div>
  <div class="meta-bar">
%%META%%
  </div>
</header>

<main>
  <div class="stats">
%%STATS%%
  </div>

  <div class="searchbar"><input type="text" id="searchBox" placeholder="Filter (command name, date, PID...)" oninput="filterHistory()"></div>

  <table>
    <thead><tr>%%THEAD%%</tr></thead>
    <tbody>
%%ROWS%%
    </tbody>
  </table>
</main>

<script>
function toggleDay(id) {
  var header = document.querySelector('tr.daysep[data-group="' + id + '"]');
  var collapsed = header.classList.toggle('collapsed');
  document.querySelectorAll('tr.row[data-group="' + id + '"]').forEach(function(r) {
    r.style.display = collapsed ? 'none' : '';
  });
}
function filterHistory() {
  var filtre = document.getElementById('searchBox').value.toLowerCase();
  var groups = document.querySelectorAll('tr.daysep');
  if (filtre === '') {
    groups.forEach(function(g, idx) {
      var id = g.getAttribute('data-group');
      var collapse = idx !== 0;
      g.style.display = '';
      g.classList.toggle('collapsed', collapse);
      document.querySelectorAll('tr.row[data-group="' + id + '"]').forEach(function(r) {
        r.style.display = collapse ? 'none' : '';
      });
    });
    return;
  }
  groups.forEach(function(g) {
    var id = g.getAttribute('data-group');
    var any = false;
    g.classList.remove('collapsed');
    document.querySelectorAll('tr.row[data-group="' + id + '"]').forEach(function(r) {
      var ok = r.textContent.toLowerCase().indexOf(filtre) !== -1;
      r.style.display = ok ? '' : 'none';
      if (ok) { any = true; }
    });
    g.style.display = any ? '' : 'none';
  });
}
</script>
</body>
</html>
'@

function global:New-HistoryHtml {
    param(
        [Parameter(Mandatory)][object[]]$Rows,
        [string]$GeneratedAt = (Get-LogTimestamp)
    )
    $all = @($Rows)
    $pcs   = @($all | ForEach-Object { $_.PC }   | Select-Object -Unique)
    $users = @($all | ForEach-Object { $_.User } | Select-Object -Unique)
    $wins  = @($all | ForEach-Object { $_.Win }  | Select-Object -Unique)
    $multiPc = ($pcs.Count -gt 1)
    $multiUser = ($users.Count -gt 1)
    $colSpan = 4 + [int]$multiPc + [int]$multiUser

    # Most recent day first. Grouping key = ISO date, so a plain string sort is a date sort (no culture
    # dependent parsing). Entries with an unreadable date are grouped last. @() because a history that fits
    # on a single day yields ONE group that PowerShell would otherwise unwrap.
    $grouped = @($all | Group-Object { if ($_.DateKey -eq 'Unknown') { '' } else { $_.DateKey } } | Sort-Object Name -Descending)

    $nbSens  = @($all | Where-Object { $_.Sens }).Count
    $topCmd  = ($all | Group-Object Title | Sort-Object Count -Descending | Select-Object -First 1).Name
    $entries = if ($all.Count -gt 1) { 'entries' } else { 'entry' }

    $rowsHtml = New-Object System.Text.StringBuilder
    for ($i = 0; $i -lt $grouped.Count; $i++) {
        $grp = $grouped[$i]
        $collapsedClass = if ($i -eq 0) { '' } else { ' collapsed' }
        $dayName = if ($grp.Name) { $grp.Name } else { 'Unknown date' }
        $dayEntries = if ($grp.Count -gt 1) { 'entries' } else { 'entry' }
        [void]$rowsHtml.AppendLine('<tr class="daysep' + $collapsedClass + '" data-group="' + $i + '" onclick="toggleDay(' + $i + ')"><td colspan="' + $colSpan + '"><span class="chevron">&#9662;</span>' + (ConvertTo-HtmlText $dayName) + '<span class="count">(' + $grp.Count + ' ' + $dayEntries + ')</span></td></tr>')
        foreach ($r in $grp.Group) {
            $rowClass  = if ($r.Sens) { 'row sensible' } else { 'row' }
            $styleAttr = if ($i -eq 0) { '' } else { ' style="display:none"' }
            $titleHtml = if ($r.Sens) { '<span class="label-sensible">' + (ConvertTo-HtmlText $r.Title) + '</span>' } else { ConvertTo-HtmlText $r.Title }

            # The 'powershell -NoExit -Command' prefix of older entries adds nothing: removed for readability.
            $cmdShown = ConvertTo-HtmlText ($r.Cmd -replace '^powershell -NoExit -Command ', '')
            $detail = if ($cmdShown.Length -gt 120) { '<details><summary>View full command</summary><code>' + $cmdShown + '</code></details>' } else { '<code>' + $cmdShown + '</code>' }

            $pcCell = if ($multiPc) { '<td class="pc">' + (ConvertTo-HtmlText $r.PC) + '</td>' } else { '' }
            $userCell = if ($multiUser) { '<td class="user">' + (ConvertTo-HtmlText $r.User) + '</td>' } else { '' }
            $offset = if ($r.PSObject.Properties['Offset']) { [string]$r.Offset } else { '' }
            $dateAttr = if ($offset) { ' title="UTC' + (ConvertTo-HtmlText $offset) + '"' } else { '' }
            [void]$rowsHtml.AppendLine('<tr class="' + $rowClass + '" data-group="' + $i + '"' + $styleAttr + '><td' + $dateAttr + '>' + (ConvertTo-HtmlText $r.Date) + '</td>' + $pcCell + $userCell + '<td>' + (ConvertTo-HtmlText $r.PID) + '</td><td>' + $titleHtml + '</td><td>' + $detail + '</td></tr>')
        }
    }

    $meta = @(
        '    <span><span class="meta-dot"></span>Generated on <b>' + (ConvertTo-HtmlText $GeneratedAt) + '</b></span>'
        '    <span><b>' + $all.Count + '</b> ' + $entries + '</span>'
        '    <span>' + $(if ($multiPc) { 'Machines' } else { 'Machine' }) + ': <b>' + (ConvertTo-HtmlText ($pcs -join ', ')) + '</b></span>'
        '    <span>' + $(if ($users.Count -gt 1) { 'Users' } else { 'User' }) + ': <b>' + (ConvertTo-HtmlText ($users -join ', ')) + '</b></span>'
        '    <span>Windows: <b>' + (ConvertTo-HtmlText ($wins -join ', ')) + '</b></span>'
    ) -join "`n"

    $stats = @(
        '    <div class="stat-card"><div class="num">' + $all.Count + '</div><div class="lbl">Commands launched</div></div>'
        '    <div class="stat-card"><div class="num">' + $grouped.Count + '</div><div class="lbl">Active days</div></div>'
        '    <div class="stat-card warn"><div class="num">' + $nbSens + '</div><div class="lbl">Confirmed commands</div></div>'
        '    <div class="stat-card"><div class="num">' + (ConvertTo-HtmlText $topCmd) + '</div><div class="lbl">Most used command</div></div>'
    ) -join "`n"

    $thead = '<th>Date</th>' + $(if ($multiPc) { '<th class="pc">PC</th>' } else { '' }) + $(if ($multiUser) { '<th class="user">User</th>' } else { '' }) + '<th>PID</th><th>Command</th><th>Detail</th>'

    $map = @{
        BRAND   = (ConvertTo-HtmlText $global:ToolboxBrand)
        VERSION = (ConvertTo-HtmlText $global:ToolboxVersion)
        META    = $meta
        STATS   = $stats
        THEAD   = $thead
        ROWS    = $rowsHtml.ToString().TrimEnd()
    }
    # Single pass: inserted values are never re-scanned for placeholders.
    return [regex]::Replace($global:historyTemplate, '%%(\w+)%%', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $map[$m.Groups[1].Value] })
}

# Selects the file in Explorer. It is not opened: this process is elevated, and the associated application
# (browser, editor) would inherit administrator rights and write its messages into the hidden console.
function global:Show-ExportedFile {
    param([string]$Path)
    try {
        $explorer = if ($env:SystemRoot) { Join-Path $env:SystemRoot 'explorer.exe' } else { 'explorer.exe' }
        Start-Process -FilePath $explorer -ArgumentList "/select,`"$Path`"" -ErrorAction Stop
    } catch {
        [void](Show-ToolboxMessage -Text "The file was created but Explorer could not show it:`n`n$Path`n`n$($_.Exception.Message)" -Icon Warning)
    }
}

function global:Show-SkippedLinesWarning {
    if ($global:lastHistorySkipped -gt 0) {
        [void](Show-ToolboxMessage -Text "$($global:lastHistorySkipped) line(s) of History.log could not be read and were left out of the export." -Title 'History export' -Icon Warning)
    }
}

function global:Export-History {
    try {
        $rows = @(Get-HistoryEntries)
        if ($rows.Count -eq 0) {
            [void](Show-ToolboxMessage -Text 'No history to export yet.' -Title 'History export')
            return
        }
        Initialize-LogDir
        $htmlPath = Join-Path $global:logDir 'History.html'
        Set-Content -Path $htmlPath -Value (New-HistoryHtml -Rows $rows) -Encoding UTF8 -ErrorAction Stop
        Show-SkippedLinesWarning
        Show-ExportedFile -Path $htmlPath
    } catch {
        Write-ToolboxError -Where 'Export HTML' -ErrorRecord $_
    }
}

# JSON text of the history rows. Always a JSON array, even for a single row: Windows PowerShell 5.1 and
# PowerShell 7 both keep the array when it is passed through -InputObject.
function global:ConvertTo-HistoryJson {
    param([object[]]$Rows)
    return (ConvertTo-Json -InputObject @($Rows) -Depth 3)
}

function global:Export-HistoryJson {
    try {
        $rows = @(Get-HistoryEntries)
        if ($rows.Count -eq 0) {
            [void](Show-ToolboxMessage -Text 'No history to export yet.' -Title 'History export')
            return
        }
        Initialize-LogDir
        $jsonPath = Join-Path $global:logDir 'History.json'
        ConvertTo-HistoryJson -Rows $rows | Set-Content -Path $jsonPath -Encoding UTF8 -ErrorAction Stop
        Show-SkippedLinesWarning
        Show-ExportedFile -Path $jsonPath
    } catch {
        Write-ToolboxError -Where 'Export JSON' -ErrorRecord $_
    }
}

# ============================================================
# Command catalog
# ============================================================
$global:toolboxRoot = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($global:toolboxRoot) -and -not [string]::IsNullOrWhiteSpace($PSCommandPath)) {
    $global:toolboxRoot = Split-Path -Parent $PSCommandPath
}
if ([string]::IsNullOrWhiteSpace($global:toolboxRoot)) { $global:toolboxRoot = (Get-Location).Path }

$global:catalogPath         = Join-Path $global:toolboxRoot 'Commands.psd1'
$global:personalCatalogPath = Join-Path $global:toolboxRoot 'Commands.Personnel.psd1'

# ============================================================
# Can a non-elevated program change what this elevated tool runs? Warn only: no permission is modified.
# ============================================================
# Access bits that allow tampering, by kind of target.
$global:writeMask = @{
    File     = 0x500D0006   # write, append, delete, change permissions, take ownership, generic write/all
    Folder   = 0x500D0042   # add a file, delete a child, delete, change permissions, take ownership
    Ancestor = 0x100D0040   # rename or replace the chain: delete (child), change permissions, ownership
}

# SYSTEM, Administrators, TrustedInstaller, CREATOR OWNER, OWNER RIGHTS, built-in/domain administrators.
function global:Test-TrustedSid {
    param([string]$Sid)
    return ($Sid -in 'S-1-5-18', 'S-1-5-32-544', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464', 'S-1-3-0', 'S-1-3-4') -or
           ($Sid -match '^S-1-5-21-[\d-]+-(500|512|519)$')
}

# Returns the untrusted SIDs able to tamper. Deny rules are ignored (may over-warn, never under-warn).
function global:Get-UntrustedWriters {
    param([string]$Owner, [object[]]$Rules, [ValidateSet('File', 'Folder', 'Ancestor')][string]$Kind)
    $found = @()
    if (-not (Test-TrustedSid $Owner)) { $found += $Owner }   # an owner can always rewrite the permissions
    foreach ($rule in $Rules) {
        if ($rule.Allow -and -not $rule.InheritOnly -and ($rule.Rights -band $global:writeMask[$Kind]) -and -not (Test-TrustedSid $rule.Sid)) {
            $found += $rule.Sid
        }
    }
    return @($found | Select-Object -Unique)
}

function global:Get-FolderExposure {
    param([string]$Folder, [string[]]$Files)
    $findings = @(); $failures = @()
    $targets = @()
    foreach ($f in $Files) { if (Test-Path -LiteralPath $f) { $targets += , @($f, 'File') } }
    $targets += , @($Folder, 'Folder')
    $parent = [System.IO.Path]::GetDirectoryName($Folder)
    while ($parent) { $targets += , @($parent, 'Ancestor'); $parent = [System.IO.Path]::GetDirectoryName($parent) }
    $sidType = [System.Security.Principal.SecurityIdentifier]
    foreach ($target in $targets) {
        try {
            $acl = Get-Acl -LiteralPath $target[0] -ErrorAction Stop
            $rules = @($acl.GetAccessRules($true, $true, $sidType) | ForEach-Object {
                [PSCustomObject]@{ Sid = $_.IdentityReference.Value; Allow = ([string]$_.AccessControlType -eq 'Allow')
                                   Rights = [int]$_.FileSystemRights; InheritOnly = [bool]([int]$_.PropagationFlags -band 2) }
            })
            foreach ($sid in (Get-UntrustedWriters -Owner $acl.GetOwner($sidType).Value -Rules $rules -Kind $target[1])) {
                $name = $sid
                try { $name = (New-Object System.Security.Principal.SecurityIdentifier($sid)).Translate([System.Security.Principal.NTAccount]).Value } catch { }
                $findings += "$($target[0])  ($name)"
            }
        } catch { $failures += "$($target[0])  ($($_.Exception.Message))" }
    }
    # A failed check is never reported as safe.
    $state = if ($findings) { 'Exposed' } elseif ($failures) { 'Unknown' } else { 'Safe' }
    return [PSCustomObject]@{ State = $state; Findings = @($findings); Failures = @($failures) }
}

function global:ConvertTo-CommandSlug {
    param([string]$Text)
    $slug = ($Text.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if ($slug.Length -gt 48) { $slug = $slug.Substring(0, 48).Trim('-') }
    if ([string]::IsNullOrEmpty($slug)) { $slug = 'command' }
    return $slug
}

# Reads one catalog file and normalizes every entry. Never throws: a problem with one entry skips that
# entry and is reported in .Problems; a problem with the whole file is reported in .Fatal.
function global:Import-ToolboxCatalog {
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$Source = 'main'
    )
    $result = [PSCustomObject]@{
        Source        = $Source
        SchemaVersion = 1
        Categories    = (New-Object System.Collections.Generic.List[object])
        Problems      = (New-Object System.Collections.Generic.List[string])
        Fatal         = $null
    }
    $file = Split-Path -Leaf $Path
    try {
        $data = Import-PowerShellDataFile -Path $Path -ErrorAction Stop
    } catch {
        $result.Fatal = "$file could not be loaded: $($_.Exception.Message)"
        return $result
    }
    # A catalog written for another schema could be misread: refuse it instead of guessing.
    if ($data.ContainsKey('SchemaVersion')) {
        if ([string]$data.SchemaVersion -notmatch '^[12]$') {
            $result.Fatal = "$file has an unsupported SchemaVersion '$($data.SchemaVersion)' (this toolbox reads 1 and 2)."
            return $result
        }
        $result.SchemaVersion = [int]$data.SchemaVersion
    }
    if (-not $data.ContainsKey('Categories') -or $null -eq $data.Categories) {
        $result.Fatal = "$file has no 'Categories' list."
        return $result
    }

    foreach ($cat in @($data.Categories)) {
        if ($cat -isnot [hashtable] -or -not $cat.ContainsKey('Name') -or [string]::IsNullOrWhiteSpace([string]$cat.Name)) {
            $result.Problems.Add("${file}: a category without a Name was skipped.")
            continue
        }
        $items = New-Object System.Collections.Generic.List[object]
        foreach ($raw in @($cat.Commands)) {
            if ($raw -isnot [hashtable]) { $result.Problems.Add("${file}: an entry of '$($cat.Name)' is not a hashtable and was skipped."); continue }
            $label = if ($raw.ContainsKey('Label')) { [string]$raw.Label } else { '' }
            if ([string]::IsNullOrWhiteSpace($label)) { $result.Problems.Add("${file}: an entry of '$($cat.Name)' has no Label and was skipped."); continue }

            $hasCmd    = $raw.ContainsKey('Cmd')    -and -not [string]::IsNullOrWhiteSpace([string]$raw.Cmd)
            $hasScript = $raw.ContainsKey('Script') -and -not [string]::IsNullOrWhiteSpace([string]$raw.Script)
            if ($hasCmd -eq $hasScript) {
                $result.Problems.Add("${file}: '$label' needs exactly one of Cmd or Script and was skipped.")
                continue
            }

            $risk = if ($raw.ContainsKey('Risk')) { [string]$raw.Risk } else { '' }
            if ($risk -ne '' -and @('ReadOnly', 'Maintenance', 'Modify', 'Disruptive') -notcontains $risk) {
                $result.Problems.Add("${file}: '$label' has an unknown Risk '$risk' (treated as Modify).")
                $risk = 'Modify'
            }
            # Fail-safe: a missing Confirm means "ask"; Modify/Disruptive can never skip the confirmation.
            # A tab, line break or other control character would break a log line and the button text.
            if ($label -match '[\x00-\x1F\x7F-\x9F\u2028\u2029]') {
                $shown = $label -replace '[\x00-\x1F\x7F-\x9F\u2028\u2029]', '?'
                $result.Problems.Add("${file}: '$shown' has a control character in its Label; the command was skipped.")
                continue
            }

            # Only a real $true / $false is accepted: $null, 0, 'false'... are not "no confirmation" (fail-safe: ask).
            $confirm = $true
            if ($raw.ContainsKey('Confirm')) {
                if ($raw.Confirm -is [bool]) {
                    $confirm = $raw.Confirm
                } else {
                    $result.Problems.Add("${file}: '$label' has Confirm set to a value that is not `$true or `$false; confirmation was forced on.")
                }
            }
            if (-not $confirm -and ($risk -eq 'Modify' -or $risk -eq 'Disruptive')) {
                $confirm = $true
                $result.Problems.Add("${file}: '$label' is Risk=$risk with Confirm=`$false; confirmation was forced on.")
            }

            $id = if ($raw.ContainsKey('Id')) { [string]$raw.Id } else { '' }
            if ($id -ne '' -and $id -notmatch '^[a-z0-9][a-z0-9-]*$') {
                $result.Problems.Add("${file}: '$label' has an invalid Id '$id' (lowercase letters, digits, hyphens); an Id was derived from the Label.")
                $id = ''
            }
            if ($id -eq '') { $id = 'auto-' + (ConvertTo-CommandSlug $label) }

            $cmdText    = if ($hasCmd)    { [string]$raw.Cmd }    else { '' }
            $scriptText = if ($hasScript) { [string]$raw.Script } else { '' }
            $resolved   = Resolve-ToolboxCommand -Cmd $cmdText -Script $scriptText

            $items.Add([PSCustomObject]@{
                Id        = $id
                Label     = $label
                OldLabels = @(if ($raw.ContainsKey('OldLabels')) { @($raw.OldLabels) | ForEach-Object { [string]$_ } })
                Risk      = $risk
                Confirm   = $confirm
                Cmd       = $cmdText
                Script    = $scriptText
                Launch    = $resolved.Launch
                Display   = $resolved.Display
                Desc      = if ($raw.ContainsKey('Desc')) { [string]$raw.Desc } else { '' }
                Help      = if ($raw.ContainsKey('Help')) { [string]$raw.Help } else { '' }
                Source    = $Source
            })
        }
        $result.Categories.Add([PSCustomObject]@{ Name = [string]$cat.Name; Items = $items })
    }
    return $result
}

$global:commandGroups    = [ordered]@{}
$global:itemsById        = New-Object System.Collections.Hashtable ([StringComparer]::OrdinalIgnoreCase)
$global:labelToId        = New-Object System.Collections.Hashtable ([StringComparer]::OrdinalIgnoreCase)
$global:sensitiveTitles  = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
$global:catalogProblems  = New-Object System.Collections.Generic.List[string]
$global:catalogFatal     = $null
$global:seenLabels       = New-Object System.Collections.Hashtable ([StringComparer]::OrdinalIgnoreCase)

# Merges a loaded catalog into $global:commandGroups. Categories with the same name are merged (the personal
# catalog extends a main category instead of replacing it); a repeated Id is skipped and reported.
function global:Add-CatalogToGroups {
    param($Catalog)
    foreach ($cat in $Catalog.Categories) {
        $key = $null
        foreach ($existing in $global:commandGroups.Keys) { if ($existing -ieq $cat.Name) { $key = $existing; break } }
        if (-not $key) { $key = $cat.Name; $global:commandGroups[$key] = New-Object System.Collections.Generic.List[object] }
        foreach ($item in $cat.Items) {
            if ($global:itemsById.ContainsKey($item.Id)) {
                $global:catalogProblems.Add("Duplicate Id '$($item.Id)' ('$($item.Label)' from the $($Catalog.Source) catalog) was skipped.")
                continue
            }
            $global:itemsById[$item.Id] = $item
            $global:commandGroups[$key].Add($item)
            # Two buttons with the same text are kept (favorites use the Id) but reported; the first one keeps the label.
            if ($global:seenLabels.ContainsKey($item.Label)) {
                $global:catalogProblems.Add("Duplicate Label '$($item.Label)' (Ids '$($global:seenLabels[$item.Label])' and '$($item.Id)'): both buttons are shown.")
            } else {
                $global:seenLabels[$item.Label] = $item.Id
                $global:labelToId[$item.Label] = $item.Id
            }
            foreach ($old in $item.OldLabels) { if (-not $global:labelToId.ContainsKey($old)) { $global:labelToId[$old] = $item.Id } }
            if ($item.Confirm) {
                [void]$global:sensitiveTitles.Add($item.Label)
                foreach ($old in $item.OldLabels) { [void]$global:sensitiveTitles.Add($old) }
            }
        }
    }
}

$mainCatalog = Import-ToolboxCatalog -Path $global:catalogPath -Source 'main'
if (-not (Test-Path -LiteralPath $global:catalogPath)) {
    $global:catalogFatal = "Commands.psd1 was not found next to the script:`n$($global:catalogPath)"
} elseif ($mainCatalog.Fatal) {
    $global:catalogFatal = $mainCatalog.Fatal
} else {
    foreach ($p in $mainCatalog.Problems) { $global:catalogProblems.Add($p) }
    Add-CatalogToGroups -Catalog $mainCatalog
    if ($global:itemsById.Count -eq 0) { $global:catalogFatal = 'Commands.psd1 loaded but contains no usable command.' }
}

$personalCatalog = $null
if (Test-Path -LiteralPath $global:personalCatalogPath) {
    $personalCatalog = Import-ToolboxCatalog -Path $global:personalCatalogPath -Source 'personal'
    if ($personalCatalog.Fatal) {
        $global:catalogProblems.Add("Personal catalog ignored: $($personalCatalog.Fatal)")
    } else {
        foreach ($p in $personalCatalog.Problems) { $global:catalogProblems.Add($p) }
        Add-CatalogToGroups -Catalog $personalCatalog
    }
}

# Favorites: stored by Id; older files hold Labels, migrated here (and saved back in GUI mode).
$knownIds = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
foreach ($k in $global:itemsById.Keys) { [void]$knownIds.Add([string]$k) }
$favImport = Import-Favorites -Path $global:favFile -LabelToId $global:labelToId -KnownIds $knownIds
$global:favorites = $favImport.Set
$global:startupWarnings = New-Object System.Collections.Generic.List[string]
if ($favImport.Error) {
    $global:favoritesReadError = $favImport.Error
    $global:startupWarnings.Add("Favorites.txt could not be read ($($favImport.Error)). Your favorites are not loaded and the file will not be overwritten.")
}
if ($favImport.Changed -and -not $SelfTest -and -not $global:favoritesReadError) { Save-Favorites }

# ------------------------------------------------------------
# Window refresh according to search + favorites filter + collapsed categories.
# Visibility is cached per entry ($entry.Shown): WinForms' Control.Visible getter also reports $false
# while the form itself is not displayed yet, so it cannot be used to detect "no change".
# ------------------------------------------------------------
function global:Update-Visibility {
    $filterLower = ""
    if ($global:searchBox) { $filterLower = $global:searchBox.Text.Trim().ToLowerInvariant() }
    $filterActive = $filterLower -ne ""

    $favOnly = $false
    if ($global:favOnlyCheck) { $favOnly = $global:favOnlyCheck.Checked }

    $groupHasMatch = @{}
    $panel = $global:flowPanel
    if ($panel) { $panel.SuspendLayout() }
    try {
        foreach ($entry in $global:layoutItems) {
            if ($entry.Type -ne "Button") { continue }

            # Plain substring test: -like would treat [ ] * ? typed in the search box as wildcards
            # (and a lone "[" raises an error).
            $matchesSearch = (-not $filterActive) -or $entry.Search.Contains($filterLower)
            $matchesFav    = (-not $favOnly) -or $global:favorites.Contains($entry.Id)
            $groupCollapsed = [bool]$global:collapsedGroups[$entry.Group]

            $matchesFilters = $matchesSearch -and $matchesFav
            if ($matchesFilters) { $groupHasMatch[$entry.Group] = $true }

            # A collapsed category hides its commands, unless a search or the favorites filter is active.
            $overrideCollapse = $filterActive -or $favOnly
            $visible = $matchesFilters -and (-not $groupCollapsed -or $overrideCollapse)
            if ($entry.Shown -ne $visible) { $entry.Control.Visible = $visible; $entry.Shown = $visible }
        }

        foreach ($entry in $global:layoutItems) {
            if ($entry.Type -ne "Header") { continue }
            $visible = [bool]$groupHasMatch[$entry.Group]
            if ($entry.Shown -ne $visible) { $entry.Control.Visible = $visible; $entry.Shown = $visible }
            $collapsed = [bool]$global:collapsedGroups[$entry.Group]
            $arrow = if ($collapsed) { "+" } else { "-" }
            $entry.Control.Text = "[$arrow] $($entry.Group)"
        }
    } finally {
        if ($panel) { $panel.ResumeLayout($true) }
    }
}

# When UAC elevation used ANOTHER administrator account than the one signed in, HKCU settings written by
# catalog commands and the Desktop used for reports belong to that other account. Returns the two account
# names in that case, otherwise $null. Never throws.
function global:Test-ElevatedAsDifferentUser {
    try {
        $current = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
        $console = (Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).UserName
        if ($console -and $current -and ($console -ine $current)) {
            return [PSCustomObject]@{ SignedIn = $console; Elevated = $current }
        }
    } catch { }
    return $null
}

# ============================================================
# -SelfTest mode: no window, no administrator rights needed.
# Verifies the catalog and the logic that does not need a window. Writes only inside a temporary folder.
# Exit code: 0 = every check passed, 1 = at least one failed.
# ============================================================
if ($SelfTest) {

    $script:testTotal  = 0
    $script:testFailed = 0
    $script:testWarned = 0
    $script:asWarning  = $false

    function Test-Assertion {
        param([string]$Name, [bool]$Condition, [string]$Detail = '', [switch]$MainOnly)
        # Personal catalog pass: findings are warnings only, and main-catalog-only rules are skipped.
        if ($script:asWarning) {
            if (-not $MainOnly -and -not $Condition) { Write-TestWarning "Personal catalog: $Name - $Detail" }
            return
        }
        $script:testTotal++
        if ($Condition) {
            Write-Host "[PASS] $Name" -ForegroundColor Green
        } else {
            $script:testFailed++
            Write-Host "[FAIL] $Name" -ForegroundColor Red
            if ($Detail) { Write-Host "       $Detail" -ForegroundColor Yellow }
        }
    }
    function Write-TestWarning {
        param([string]$Text)
        $script:testWarned++
        Write-Host "[WARN] $Text" -ForegroundColor Yellow
    }
    function Get-AstOf {
        param([string]$Text)
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$tokens, [ref]$errors)
        return [PSCustomObject]@{ Ast = $ast; Tokens = $tokens; Errors = @($errors) }
    }
    function Get-CommandNameOf {
        param($CommandAst)
        return [string]$CommandAst.GetCommandName()
    }

    Write-Host "`n=== Toolbox-SystemCommands $($global:ToolboxVersion) - SelfTest ===`n" -ForegroundColor Cyan

    # ---------------------------------------------------------------- 1. Environment
    Write-Host '--- Environment ---' -ForegroundColor Cyan
    Test-Assertion 'PowerShell 5.1 or later' ($PSVersionTable.PSVersion -ge [version]'5.1')
    Test-Assertion 'Commands.psd1 present next to the script' (Test-Path -LiteralPath $global:catalogPath) $global:catalogPath
    Test-Assertion 'Main catalog loads without a fatal error' (-not $global:catalogFatal) $global:catalogFatal

    $mainItems = @()
    if ($mainCatalog -and -not $mainCatalog.Fatal) {
        $mainItems = @($mainCatalog.Categories | ForEach-Object { $_.Items } | ForEach-Object { $_ })
    }

    $catalogChecks = {
        param([object[]]$items, [string]$label)

    # ---------------------------------------------------------------- 2. Catalog structure
    Write-Host "`n--- $label catalog: structure ($($items.Count) commands) ---" -ForegroundColor Cyan
    if ($script:asWarning -or ($mainCatalog -and -not $mainCatalog.Fatal)) {
        Test-Assertion 'Catalog schema version is 2 or later' ($mainCatalog.SchemaVersion -ge 2) "SchemaVersion = $($mainCatalog.SchemaVersion)" -MainOnly
        Test-Assertion 'At least 20 commands' ($items.Count -ge 20) -MainOnly
        $emptyCats = @($mainCatalog.Categories | Where-Object { $_.Items.Count -eq 0 } | ForEach-Object { $_.Name })
        Test-Assertion 'No empty category' ($emptyCats.Count -eq 0) ($emptyCats -join ', ') -MainOnly
        Test-Assertion 'Loader reported no problem with the main catalog' ($mainCatalog.Problems.Count -eq 0) ($mainCatalog.Problems -join ' | ') -MainOnly

        $dupIds = @($items | Group-Object Id | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
        Test-Assertion 'Every Id is unique' ($dupIds.Count -eq 0) ($dupIds -join ', ') -MainOnly
        $badIds = @($items | Where-Object { $_.Id -notmatch '^[a-z0-9][a-z0-9-]*$' -or $_.Id -like 'auto-*' } | ForEach-Object { $_.Label })
        Test-Assertion 'Every command has an explicit, well-formed Id' ($badIds.Count -eq 0) ($badIds -join ', ') -MainOnly
        $dupLabels = @($items | Group-Object { $_.Label.ToLowerInvariant() } | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
        Test-Assertion 'Every Label is unique' ($dupLabels.Count -eq 0) ($dupLabels -join ', ') -MainOnly
        $allLabels = @($items | ForEach-Object { $_.Label.ToLowerInvariant() })
        $oldClash = @($items | ForEach-Object { $_.OldLabels } | Where-Object { $_ -and ($allLabels -contains $_.ToLowerInvariant()) })
        Test-Assertion 'No OldLabels entry equals a current Label' ($oldClash.Count -eq 0) ($oldClash -join ', ') -MainOnly
        $noRisk = @($items | Where-Object { -not $_.Risk } | ForEach-Object { $_.Label })
        Test-Assertion 'Every command declares a Risk' ($noRisk.Count -eq 0) ($noRisk -join ', ')
        $unsafe = @($items | Where-Object { ($_.Risk -eq 'Modify' -or $_.Risk -eq 'Disruptive') -and -not $_.Confirm } | ForEach-Object { $_.Label })
        Test-Assertion 'Modify / Disruptive commands all require confirmation' ($unsafe.Count -eq 0) ($unsafe -join ', ')
        $noDesc = @($items | Where-Object { [string]::IsNullOrWhiteSpace($_.Desc) } | ForEach-Object { $_.Label })
        Test-Assertion 'Every command has a Desc' ($noDesc.Count -eq 0) ($noDesc -join ', ')
        $longDesc = @($items | Where-Object { $_.Desc.Length -gt 1200 -or $_.Help.Length -gt 4000 } | ForEach-Object { $_.Label })
        Test-Assertion 'Desc <= 1200 and Help <= 4000 characters' ($longDesc.Count -eq 0) ($longDesc -join ', ')
        $tooLong = @($items | Where-Object { ("/k title $(ConvertTo-CmdTitle $_.Label) && $($_.Launch)").Length -gt 8000 } | ForEach-Object { $_.Label })
        Test-Assertion 'Launch command lines stay under the cmd.exe limit (8000 of 8191)' ($tooLong.Count -eq 0) ($tooLong -join ', ')
    }

    # ---------------------------------------------------------------- 3. Command content
    Write-Host "`n--- $label catalog: command content ---" -ForegroundColor Cyan
    $cmdItems    = @($items | Where-Object { $_.Cmd })
    $scriptItems = @($items | Where-Object { $_.Script })

    $psPrefixed = @($cmdItems | Where-Object { $_.Cmd -match '(?i)^\s*(powershell|pwsh)\b' } | ForEach-Object { $_.Label })
    Test-Assertion 'Cmd entries are native commands (PowerShell code belongs in Script)' ($psPrefixed.Count -eq 0) ($psPrefixed -join ', ')
    $quoted = @($cmdItems | Where-Object { $_.Cmd.Contains('"') } | ForEach-Object { $_.Label })
    Test-Assertion 'No double quote in any Cmd' ($quoted.Count -eq 0) ($quoted -join ', ')
    $wmic = @($items | Where-Object { ($_.Cmd + $_.Script) -match '(?i)\bwmic\b' } | ForEach-Object { $_.Label })
    Test-Assertion 'No wmic (removed from recent Windows 11 builds)' ($wmic.Count -eq 0) ($wmic -join ', ')
    $encoded = @($items | Where-Object { ($_.Cmd + $_.Script) -match '(?i)-EncodedCommand' } | ForEach-Object { $_.Label })
    Test-Assertion 'No hand-encoded command left in the catalog (Script is encoded at launch)' ($encoded.Count -eq 0) ($encoded -join ', ')
    $hardC = @($items | Where-Object { ($_.Cmd + "`n" + $_.Script) -match '(?i)(?<![A-Za-z0-9])C:(?=[\s\\]|$)' } | ForEach-Object { $_.Label })
    Test-Assertion 'No hard-coded C: drive (use %SystemDrive% / $env:SystemDrive)' ($hardC.Count -eq 0) ($hardC -join ', ')
    $deskPath = @($items | Where-Object { ($_.Cmd + "`n" + $_.Script) -match '(?i)%USERPROFILE%\\Desktop|\$env:USERPROFILE\s*\+\s*''\\Desktop|\$env:USERPROFILE\\Desktop' } | ForEach-Object { $_.Label })
    Test-Assertion 'No path built from USERPROFILE\Desktop (the Desktop may be redirected)' ($deskPath.Count -eq 0) ($deskPath -join ', ')

    $badLaunch = @($scriptItems | Where-Object { $_.Launch -notmatch '^(?:"[^"]+powershell\.exe"|[^\s"]*powershell(?:\.exe)?) -NoProfile -NoExit -EncodedCommand [A-Za-z0-9+/=]+$' } | ForEach-Object { $_.Label })
    Test-Assertion 'Every Script is launched with -NoProfile, -NoExit and -EncodedCommand (full path or bare powershell)' ($badLaunch.Count -eq 0) ($badLaunch -join ', ')

    $parseFail = @(); $ps7only = @(); $winEventBad = @(); $noStop = @(); $silenced = @()
    # A state change must never fail silently. Declared exceptions: Id -> cmdlet (temporary-file cleanup).
    $silentAllowed = @{ 'misc-directx-report-dxdiag' = 'Remove-Item' }
    $stateCmdlets = 'Set-ItemProperty','New-ItemProperty','Remove-ItemProperty','Set-Service','Stop-Service','Start-Service','Disable-WindowsOptionalFeature','Enable-WindowsOptionalFeature','Set-MpPreference','Add-MpPreference','Rename-Item','Remove-Item','New-Item','Export-WindowsDriver','Set-Content','Export-Csv'
    foreach ($it in $scriptItems) {
        $a = Get-AstOf $it.Script
        if ($a.Errors.Count -gt 0) { $parseFail += "$($it.Label): $($a.Errors[0].Message)"; continue }
        # Syntax that parses in PowerShell 7 but not in Windows PowerShell 5.1 (the engine that runs the scripts)
        $nodes = @($a.Ast.FindAll({ param($n) $n.GetType().Name -in 'TernaryExpressionAst', 'PipelineChainAst' }, $true))
        $kinds = @($a.Tokens | Where-Object { $_.Kind.ToString() -in 'QuestionQuestion', 'QuestionQuestionEquals', 'QuestionDot', 'QuestionLBracket' })
        $cmds  = @($a.Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true))
        $params = @($cmds | ForEach-Object { $_.CommandElements } | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] } | ForEach-Object { $_.ParameterName })
        if ($nodes.Count -gt 0 -or $kinds.Count -gt 0 -or ($params | Where-Object { $_ -in 'AsUTC', 'Parallel', 'AsHashtable' })) { $ps7only += $it.Label }
        # Get-WinEvent: an empty result must not be confused with a real failure
        foreach ($c in ($cmds | Where-Object { (Get-CommandNameOf $_) -eq 'Get-WinEvent' })) {
            $hasStop = @($c.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq 'ErrorAction' }).Count -gt 0
            if (-not $hasStop -or $it.Script -notmatch 'NoMatchingEventsFound') { $winEventBad += $it.Label; break }
        }
        foreach ($c in ($cmds | Where-Object { ($stateCmdlets + 'Stop-Process', 'Restart-Service') -contains (Get-CommandNameOf $_) })) {
            $name = Get-CommandNameOf $c
            if ($c.Extent.Text -match '(?i)\s-(ErrorAction|EA)[\s:]+[''"]?(SilentlyContinue|Ignore|0|2|4)\b' -and $silentAllowed[$it.Id] -ne $name) { $silenced += "$($it.Label) ($name)" }
        }
        # State-changing cmdlets inside try/catch must be able to reach the catch block
        $hasTry = @($a.Ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.TryStatementAst] }, $true)).Count -gt 0
        if ($hasTry -and $it.Script -notmatch '\$ErrorActionPreference\s*=') {
            foreach ($c in ($cmds | Where-Object { $stateCmdlets -contains (Get-CommandNameOf $_) })) {
                $hasEa = @($c.CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] -and $_.ParameterName -eq 'ErrorAction' }).Count -gt 0
                if (-not $hasEa) { $noStop += "$($it.Label) ($(Get-CommandNameOf $c))"; break }
            }
        }
    }
    Test-Assertion "Every Script parses ($($scriptItems.Count) checked)" ($parseFail.Count -eq 0) ($parseFail -join ' | ')
    Test-Assertion 'No syntax or parameter that Windows PowerShell 5.1 does not support' ($ps7only.Count -eq 0) ($ps7only -join ', ')
    Test-Assertion 'Every Get-WinEvent uses -ErrorAction Stop and handles "no matching events"' ($winEventBad.Count -eq 0) ($winEventBad -join ', ')
    Test-Assertion 'State-changing cmdlets in try/catch can reach the catch block' ($noStop.Count -eq 0) ($noStop -join ', ')
    Test-Assertion 'No state-changing cmdlet has its errors silenced' ($silenced.Count -eq 0) ($silenced -join ', ')
    }
    & $catalogChecks $mainItems 'Main'

    # Optional personal catalog: problems are reported, never fatal
    if ($personalCatalog) {
        Test-Assertion 'Personal catalog loads' (-not $personalCatalog.Fatal) $personalCatalog.Fatal
        foreach ($p in $personalCatalog.Problems) { Write-TestWarning "Personal catalog: $p" }
        $personalItems = @($personalCatalog.Categories | ForEach-Object { $_.Items } | ForEach-Object { $_ })
        if ($personalItems.Count -gt 0) {
            $script:asWarning = $true
            try { & $catalogChecks $personalItems 'Personal' } finally { $script:asWarning = $false }
        }
    }
    foreach ($p in ($global:catalogProblems | Where-Object { $_ -like 'Duplicate *' })) { Write-TestWarning $p }

    # ---------------------------------------------------------------- 4. Catalog loader behavior (synthetic catalogs)
    Write-Host "`n--- Loader behavior (synthetic catalogs) ---" -ForegroundColor Cyan
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('toolbox-selftest-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    $saved = @{ logDir = $global:logDir; logFile = $global:logFile; favFile = $global:favFile; errorFile = $global:errorFile }
    try {
        $syn = Join-Path $tmp 'syn.psd1'
        Set-Content -Path $syn -Encoding UTF8 -Value @'
@{ SchemaVersion = 2
   Categories = @(
     @{ Name = 'T'; Commands = @(
        @{ Id = 'a-ok'; Label = 'No confirm key'; Cmd = 'echo 1'; Desc = 'x' }
        @{ Id = 'b-forced'; Label = 'Modify without confirm'; Risk = 'Modify'; Confirm = $false; Cmd = 'echo 2'; Desc = 'x' }
        @{ Id = 'c-both'; Label = 'Both kinds'; Cmd = 'echo 3'; Script = 'Get-Date'; Confirm = $false; Desc = 'x' }
        @{ Id = 'd-none'; Label = 'Neither kind'; Confirm = $false; Desc = 'x' }
        @{ Label = 'Needs derived id'; Script = 'Get-Date'; Confirm = $false; Desc = 'x' }
        @{ Id = 'BAD ID'; Label = 'Bad id format'; Cmd = 'echo 5'; Confirm = $false; Desc = 'x' }
        @{ Id = 'f-risk'; Label = 'Unknown risk'; Risk = 'Whatever'; Cmd = 'echo 6'; Confirm = $true; Desc = 'x' }
        @{ Cmd = 'echo 7'; Confirm = $false }
        @{ Id = 'g-null'; Label = 'Confirm null'; Cmd = 'echo 8'; Confirm = $null; Desc = 'x' }
        @{ Id = 'h-zero'; Label = 'Confirm zero'; Cmd = 'echo 9'; Confirm = 0; Desc = 'x' }
        @{ Id = 'i-str'; Label = 'Confirm string'; Cmd = 'echo 10'; Confirm = 'false'; Desc = 'x' }
        @{ Id = 'j-explicit'; Label = 'Explicit false'; Cmd = 'echo 11'; Confirm = $false; Desc = 'x' }
     ) }
     @{ Commands = @() }
   ) }
'@
        $r = Import-ToolboxCatalog -Path $syn -Source 'synthetic'
        $items = @($r.Categories | ForEach-Object { $_.Items } | ForEach-Object { $_ })
        $byLabel = @{}; foreach ($i in $items) { $byLabel[$i.Label] = $i }
        Test-Assertion 'Missing Confirm defaults to "ask" (fail-safe)' ($byLabel['No confirm key'].Confirm -eq $true)
        Test-Assertion 'Risk=Modify with Confirm=$false is forced to confirm' ($byLabel['Modify without confirm'].Confirm -eq $true)
        Test-Assertion 'An entry with both Cmd and Script is rejected' (-not $byLabel.ContainsKey('Both kinds'))
        Test-Assertion 'An entry with neither Cmd nor Script is rejected' (-not $byLabel.ContainsKey('Neither kind'))
        Test-Assertion 'A missing Id is derived from the Label' ($byLabel['Needs derived id'].Id -eq 'auto-needs-derived-id')
        Test-Assertion 'An invalid Id is replaced by a derived one' ($byLabel['Bad id format'].Id -eq 'auto-bad-id-format')
        Test-Assertion 'An unknown Risk is treated as Modify (and confirmed)' ($byLabel['Unknown risk'].Risk -eq 'Modify' -and $byLabel['Unknown risk'].Confirm)
        Test-Assertion 'An entry without Label and a category without Name are skipped and reported' ($r.Problems.Count -ge 8 -and $items.Count -eq 9) "items = $($items.Count), problems = $($r.Problems.Count)"
        Test-Assertion 'Confirm = $null, 0 or "false" is not taken as "no confirmation" (confirmation forced, reported)' ($byLabel['Confirm null'].Confirm -and $byLabel['Confirm zero'].Confirm -and $byLabel['Confirm string'].Confirm -and (@($r.Problems | Where-Object { $_ -like '*not `$true or `$false*' }).Count -eq 3))
        Test-Assertion 'An explicit Confirm = $false without Risk is still honored (older personal catalogs keep working)' ($byLabel['Explicit false'].Confirm -eq $false)

        Set-Content -Path (Join-Path $tmp 'nocat.psd1') -Value "@{ Foo = 1 }" -Encoding UTF8
        $r2 = Import-ToolboxCatalog -Path (Join-Path $tmp 'nocat.psd1')
        Test-Assertion 'A catalog without Categories is a fatal error (no silent empty window)' ([bool]$r2.Fatal)
        Set-Content -Path (Join-Path $tmp 'broken.psd1') -Value "@{ Categories = @( " -Encoding UTF8
        $r3 = Import-ToolboxCatalog -Path (Join-Path $tmp 'broken.psd1')
        Test-Assertion 'A syntactically broken catalog is a fatal error' ([bool]$r3.Fatal)
        $r4 = Import-ToolboxCatalog -Path (Join-Path $tmp 'missing.psd1')
        Test-Assertion 'A missing catalog file is a fatal error' ([bool]$r4.Fatal)

        # Unsupported SchemaVersion, duplicate labels (2.6.5)
        $schemaResults = @(foreach ($v in "3", "0", "'abc'") {
            Set-Content -Path (Join-Path $tmp 'schema.psd1') -Value "@{ SchemaVersion = $v; Categories = @() }" -Encoding UTF8
            try { [bool]((Import-ToolboxCatalog -Path (Join-Path $tmp 'schema.psd1')).Fatal -like '*unsupported SchemaVersion*') } catch { $false }
        })
        Test-Assertion 'An unknown or non-numeric SchemaVersion is a fatal error, never an exception' ($schemaResults.Count -eq 3 -and $schemaResults -notcontains $false) ($schemaResults -join ', ')

        $names = 'commandGroups', 'itemsById', 'labelToId', 'sensitiveTitles', 'catalogProblems', 'seenLabels'
        $backup = @{}; foreach ($n in $names) { $backup[$n] = Get-Variable -Name $n -Scope Global -ValueOnly -ErrorAction SilentlyContinue }
        try {
            $global:commandGroups = [ordered]@{}; $global:itemsById = @{}; $global:labelToId = @{}; $global:seenLabels = @{}
            $global:sensitiveTitles = New-Object 'System.Collections.Generic.HashSet[string]'
            $global:catalogProblems = New-Object System.Collections.Generic.List[string]
            Set-Content -Path (Join-Path $tmp 'dup.psd1') -Encoding UTF8 -Value "@{ SchemaVersion = 2; Categories = @( @{ Name = 'D'; Commands = @( @{ Id = 'first'; Label = 'Same'; Cmd = 'ver' }, @{ Id = 'second'; Label = 'same'; Cmd = 'ver' } ) } ) }"
            Add-CatalogToGroups -Catalog (Import-ToolboxCatalog -Path (Join-Path $tmp 'dup.psd1'))
            Test-Assertion 'A duplicate Label is reported, both commands kept, the first keeps the label' ($global:itemsById.Count -eq 2 -and $global:labelToId['Same'] -eq 'first' -and @($global:catalogProblems | Where-Object { $_ -like 'Duplicate Label*' }).Count -eq 1)
        } finally {
            foreach ($n in $names) { Set-Variable -Name $n -Scope Global -Value $backup[$n] }
        }

        # ---------------------------------------------------------------- 5. Helpers
        Write-Host "`n--- Helper functions ---" -ForegroundColor Cyan
        $t = ConvertTo-CmdTitle 'A & B | C > D < E % F ^ G "H"'
        Test-Assertion 'ConvertTo-CmdTitle removes every cmd.exe special character' ($t -notmatch '[&|<>^%"]' -and $t -match 'A' -and $t -match 'H') $t
        Test-Assertion 'ConvertTo-CmdTitle keeps parentheses' ((ConvertTo-CmdTitle 'CHKDSK (read-only)') -eq 'CHKDSK (read-only)')

        $spec = New-ConsoleLaunchSpec -Title 'A & B (x)' -Launch 'sfc /scannow'
        Test-Assertion 'Console launch: cmd /d /k title ... && command, special characters removed from the title' ($spec.Arguments -eq '/d /k title A B (x) && sfc /scannow' -and $spec.FilePath -match 'cmd(\.exe)?$') $spec.Arguments
        Test-Assertion 'Console launch: neutral working directory (System32) when Windows is present, never the current folder' (($null -eq $spec.WorkingDirectory) -or ($spec.WorkingDirectory -like '*System32')) "$($spec.WorkingDirectory)"

        $rc = Resolve-ToolboxCommand -Script "Write-Host 'a'`nWrite-Host 'b'"
        $dec = Resolve-DisplayCommand $rc.Launch
        Test-Assertion 'Script -> Launch (-EncodedCommand) -> Display round-trips exactly' ($dec -eq "Write-Host 'a'`nWrite-Host 'b' (decoded from -EncodedCommand)") $dec
        Test-Assertion 'A Script launch line starts with -NoProfile' ($rc.Launch -match '^(?:"[^"]+powershell\.exe"|[^\s"]*powershell(?:\.exe)?) -NoProfile -NoExit -EncodedCommand ')
        # A Windows folder whose path contains a space: the launch line must quote the powershell.exe path
        $spaceRoot = Join-Path $tmp 'Win dows'
        New-Item -ItemType Directory -Path (Join-Path $spaceRoot 'System32/WindowsPowerShell/v1.0') -Force | Out-Null
        New-Item -ItemType File -Path (Join-Path $spaceRoot 'System32/WindowsPowerShell/v1.0/powershell.exe') -Force | Out-Null
        $savedRoot = $env:SystemRoot
        try { $env:SystemRoot = $spaceRoot; $spaced = Resolve-ToolboxCommand -Script 'Get-Date' } finally { $env:SystemRoot = $savedRoot }
        Test-Assertion 'A powershell.exe path containing a space is quoted in the launch line' ($spaced.Launch -match '^"[^"]+Win dows[^"]+powershell\.exe" -NoProfile -NoExit -EncodedCommand ') $spaced.Launch.Substring(0, [Math]::Min(120, $spaced.Launch.Length))
        $quoted = 'powershell -NoProfile -NoExit -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('Get-Date'))
        $withPath = '"C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NoExit -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('Get-Date'))
        Test-Assertion 'Resolve-DisplayCommand decodes the quoted full-path form too' ((Resolve-DisplayCommand $withPath) -like 'Get-Date*' -and (Resolve-DisplayCommand $quoted) -like 'Get-Date*')
        Test-Assertion 'A Cmd is launched unchanged' ((Resolve-ToolboxCommand -Cmd 'sfc /scannow').Launch -eq 'sfc /scannow')
        $variant = 'powershell -NoProfile -NoExit -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes('Get-Date'))
        Test-Assertion 'Resolve-DisplayCommand decodes the -NoProfile variant too' ((Resolve-DisplayCommand $variant) -like 'Get-Date*')
        Test-Assertion 'Resolve-DisplayCommand leaves an invalid Base64 untouched' ((Resolve-DisplayCommand 'powershell -EncodedCommand !!!') -eq 'powershell -EncodedCommand !!!')
        Test-Assertion 'ConvertTo-SingleLine removes every line break' ((ConvertTo-SingleLine "a`r`nb`n`n  c ") -eq 'a; b; c')

        # Log timestamp must not depend on the machine's culture
        $oldCulture = [System.Threading.Thread]::CurrentThread.CurrentCulture
        try {
            [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::GetCultureInfo('de-DE')
            $stamp = Get-LogTimestamp
        } finally { [System.Threading.Thread]::CurrentThread.CurrentCulture = $oldCulture }
        Test-Assertion 'Log timestamp is culture-independent (yyyy-MM-dd HH:mm:ss)' ($stamp -match '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$') $stamp
        Test-Assertion 'Desktop path is resolved' (-not [string]::IsNullOrWhiteSpace((Get-DesktopPath)))

        # ---------------------------------------------------------------- 6. History log (isolated temp folder)
        Write-Host "`n--- History log, exports, favorites (temporary folder) ---" -ForegroundColor Cyan
        $global:logDir = Join-Path $tmp 'logs'; $global:logFile = Join-Path $global:logDir 'History.log'
        $global:favFile = Join-Path $global:logDir 'Favorites.txt'; $global:errorFile = Join-Path $global:logDir 'Errors.log'
        $okLog = Write-CommandLog -Title 'Weird -> title <b>&' -Command "Get-Date`r`nGet-Date" -ProcessId 4242 -Sensitive $true
        $rows = @(Get-HistoryEntries)
        Test-Assertion 'Write-CommandLog writes one line per launch even for a multi-line command' ($okLog -and @(Get-Content $global:logFile).Count -eq 1 -and $rows.Count -eq 1)
        Test-Assertion 'Round trip keeps the title (" -> " neutralized), PID, Sens flag and date key' ($rows[0].Title -eq 'Weird - title <b>&' -and $rows[0].PID -eq '4242' -and $rows[0].Sens -eq $true -and $rows[0].DateKey -match '^\d{4}-\d{2}-\d{2}$') ($rows[0] | Out-String)
        Test-Assertion 'Multi-line command is stored on one line' ($rows[0].Cmd -eq 'Get-Date; Get-Date') $rows[0].Cmd

        $legacy = @(
            '[15/12/2026 10:30:00] PC=OLD1 | User=u | Win=Windows 11 | PID=100 | Legacy one -> echo 1'
            '[15.12.2026 10.31.05] PC=OLD2 | User=u | Win=Windows 11 | PID=101 | Legacy dotted -> echo 2'
            '[14/12/2026 09:00:00] PC=OLD1 | User=u | Win=Windows 11 | Legacy no pid -> echo 3'
            '[13/12/2026 08:00:00] PC=OLD1 | User=u | Win=Windows 11 | PID=7 | CHKDSK C: /f /r (on reboot) -> chkdsk C: /f /r'
            'this line is not a history entry'
        )
        Add-Content -Path $global:logFile -Value $legacy -Encoding UTF8
        $rows = @(Get-HistoryEntries)
        $leg = @($rows | Where-Object { $_.PC -like 'OLD*' -and $_.Title -notlike 'CHKDSK*' })
        $oldChk = @($rows | Where-Object { $_.Title -like 'CHKDSK C:*' })
        Test-Assertion 'A legacy line logged under a former label is still flagged sensitive (OldLabels)' ($oldChk.Count -eq 1 -and $oldChk[0].Sens -eq $true) ($oldChk | Out-String)
        # @() around every pipeline result: a lone object has no reliable .Count in Windows PowerShell 5.1
        $key15 = @($leg | Where-Object { $_.DateKey -eq '2026-12-15' }).Count
        $key14 = @($leg | Where-Object { $_.DateKey -eq '2026-12-14' }).Count
        Test-Assertion 'Legacy lines (dd/MM/yyyy, dotted separators, no PID) are read' ($leg.Count -eq 3 -and $key15 -eq 2 -and $key14 -eq 1) ("legacy rows = $($leg.Count), date keys = " + (($leg | ForEach-Object { $_.DateKey }) -join ', '))
        Test-Assertion 'An unreadable line is counted, not silently dropped' ($global:lastHistorySkipped -eq 1)

        # Id, UTC offset, date validation (2.6.4)
        $v4Log = Join-Path $global:logDir 'v264.log'
        $savedLog = $global:logFile; $global:logFile = $v4Log
        try {
            [void](Write-CommandLog -Title 'With id' -Command 'ver' -ProcessId 5 -Id 'sys-sfc-verifyonly')
            Add-Content -Path $v4Log -Encoding UTF8 -Value @(
                '[2026-12-20 10:00:00] PC=A | User=u | Win=W | Sens=0 | PID=6 | Before 2.6.4 -> ver'
                '[2026-19-45 10:00:00] PC=A | User=u | Win=W | Sens=0 | PID=7 | Impossible ISO date -> ver'
                '[31/02/2026 10:00:00] PC=A | User=u | Win=W | PID=8 | Impossible legacy date -> ver'
            )
            $v4 = @(Get-HistoryEntries)
        } finally { $global:logFile = $savedLog }
        Test-Assertion 'A new log line round-trips its Id and UTC offset' ($v4.Count -eq 4 -and $v4[0].Id -eq 'sys-sfc-verifyonly' -and $v4[0].Title -eq 'With id' -and $v4[0].Offset -match '^[+-]\d{2}:\d{2}$' -and $v4[0].DateKey -ne 'Unknown')
        Test-Assertion 'A line without Id or offset is still read (both empty)' ($v4[1].Title -eq 'Before 2.6.4' -and $v4[1].Id -eq '' -and $v4[1].Offset -eq '' -and $v4[1].DateKey -eq '2026-12-20')
        Test-Assertion 'An impossible date is kept as Unknown, not accepted' ($v4[2].DateKey -eq 'Unknown' -and $v4[3].DateKey -eq 'Unknown')

        # HTML report
        $evil = @([PSCustomObject]@{ Date = '2026-12-15 10:00:00'; DateKey = '2026-12-15'; PC = '<PC>'; User = 'u&v'; Win = 'W"11'; PID = '1'; Title = '<script>alert(1)</script>'; Sens = $false; Cmd = '<img src=x onerror=alert(2)>' })
        $html = New-HistoryHtml -Rows $evil
        Test-Assertion 'HTML report escapes titles, PC, user, Windows and command' ($html -notmatch '<script>alert\(1\)' -and $html -notmatch '<img src=x' -and $html -match '&lt;script&gt;alert\(1\)' -and $html -match '&lt;PC&gt;')
        $oneDay = 1..8 | ForEach-Object { [PSCustomObject]@{ Date = "2026-12-15 10:0${_}:00"; DateKey = '2026-12-15'; PC = 'A'; User = 'u'; Win = 'W'; PID = "$_"; Title = "T$_"; Sens = ($_ -eq 1); Cmd = 'x' } }
        $html1 = New-HistoryHtml -Rows $oneDay
        Test-Assertion 'A history that fits on one day gives exactly one day header (no phantom rows)' (([regex]::Matches($html1, 'class="daysep')).Count -eq 1 -and ([regex]::Matches($html1, 'class="row')).Count -eq 8)
        $twoDays = @($oneDay[0]) + @([PSCustomObject]@{ Date = '2026-12-14 08:00:00'; DateKey = '2026-12-14'; PC = 'B'; User = 'u'; Win = 'W'; PID = '9'; Title = 'Other'; Sens = $false; Cmd = 'y' })
        $html2 = New-HistoryHtml -Rows $twoDays
        Test-Assertion 'Two days, two machines: two headers, newest first, PC column shown' (([regex]::Matches($html2, 'class="daysep')).Count -eq 2 -and $html2.IndexOf('2026-12-15') -lt $html2.IndexOf('2026-12-14') -and $html2 -match '<th class="pc">PC</th>' -and $html2 -match 'Machines: <b>A, B</b>')
        Test-Assertion 'Report with a single machine has no PC column' ($html1 -notmatch '<th class="pc">')
        $twoUsers = @($oneDay[0]) + @([PSCustomObject]@{ Date = '2026-12-15 11:00:00'; DateKey = '2026-12-15'; PC = 'A'; User = 'other'; Win = 'W'; PID = '9'; Title = 'Other'; Sens = $false; Cmd = 'y' })
        $html3 = New-HistoryHtml -Rows $twoUsers
        Test-Assertion 'User column only when several users are present' ($html3 -match '<th class="user">User</th>' -and $html3 -match '<td class="user">other</td>' -and $html3 -match 'colspan="5"' -and $html1 -notmatch '<th class="user">')
        Test-Assertion 'The report counts "Confirmed commands"' ($html1 -match '>Confirmed commands<' -and $html1 -notmatch 'Sensitive commands')
        Test-Assertion 'No placeholder is left in the report' ($html1 -notmatch '%%\w+%%')
        $json = ConvertTo-HistoryJson -Rows $rows
        # ConvertFrom-Json returns the array as ONE object in Windows PowerShell 5.1: enumerate it explicitly
        $parsedCount = @(ConvertFrom-Json -InputObject $json | ForEach-Object { $_ }).Count
        Test-Assertion 'JSON export is valid and complete' ($parsedCount -eq $rows.Count) "rows = $($rows.Count), parsed = $parsedCount"
        $jsonOne = ConvertTo-HistoryJson -Rows @($rows[0])
        Test-Assertion 'JSON export of a single row is still a JSON array' ($jsonOne.TrimStart().StartsWith('[')) $jsonOne.Substring(0, [Math]::Min(40, $jsonOne.Length))

        # Error dialog text, single-instance mutex, export completeness (2.6.5)
        $goodError = $global:errorFile
        Write-ToolboxError -Where 'T' -ErrorRecord 'boom'
        $okText = [string]$global:lastErrorText
        $global:errorFile = $global:logDir   # a folder: cannot be written as a file
        try { Write-ToolboxError -Where 'T' -ErrorRecord 'boom'; $koText = [string]$global:lastErrorText } finally { $global:errorFile = $goodError }
        Test-Assertion 'The error message points to Errors.log only when it was really written' ($okText -like '*Details are in Errors.log*' -and $koText -like '*could not be written*' -and $koText -notlike '*Details are in*' -and $koText -like '*boom*')

        $mutexName = 'Local\ToolboxSelfTest-' + [guid]::NewGuid().ToString('N')
        $savedMutex = $global:instanceMutex
        try {
            $first = $false; $global:instanceMutex = New-Object System.Threading.Mutex($true, $mutexName, [ref]$first)
            Close-InstanceMutex
            $again = $false; $probe = New-Object System.Threading.Mutex($false, $mutexName, [ref]$again); $probe.Dispose()
        } finally { $global:instanceMutex = $savedMutex }
        Test-Assertion 'Closing the instance mutex frees its name for a later start' ($first -and $again)

        $fields = @((ConvertFrom-Json -InputObject (ConvertTo-HistoryJson -Rows @($rows[0])) | ForEach-Object { $_ } | Select-Object -First 1).PSObject.Properties.Name)
        $missing = @('Date', 'DateKey', 'Offset', 'PC', 'User', 'Win', 'PID', 'Id', 'Title', 'Sens', 'Cmd' | Where-Object { $fields -notcontains $_ })
        Test-Assertion 'JSON export keeps every field of a history row' ($missing.Count -eq 0) ($missing -join ', ')
        Test-Assertion 'The report marks exactly the confirmed rows' (([regex]::Matches($html1, 'class="row sensible"')).Count -eq 1 -and ([regex]::Matches($html1, 'class="label-sensible">T1<')).Count -eq 1)

        # Folder protection (2.7.0), on synthetic permissions
        $admins = 'S-1-5-32-544'; $system = 'S-1-5-18'; $user = 'S-1-5-21-1-2-3-1001'; $users = 'S-1-5-32-545'
        function New-TestRule { param($Sid, $Rights, [switch]$InheritOnly, [switch]$Deny) [PSCustomObject]@{ Sid = $Sid; Rights = $Rights; Allow = -not $Deny; InheritOnly = [bool]$InheritOnly } }
        $protected = @((New-TestRule $system 0x1F01FF), (New-TestRule $admins 0x1F01FF), (New-TestRule $users 0x1200A9), (New-TestRule 'S-1-3-0' 0x10000000 -InheritOnly))
        $aclCases = @(
            @('protected file',               0, $admins, $protected, 'File'),
            @('protected folder',             0, $admins, $protected, 'Folder'),
            @('owned by the user',            1, $user,   $protected, 'File'),
            @('Users may modify',             1, $admins, @(New-TestRule $users 0x1301BF), 'File'),
            @('Users may add a file',         1, $admins, @(New-TestRule $users 0x2), 'Folder'),
            @('inherit-only rule ignored',    0, $admins, @(New-TestRule $users 0x1301BF -InheritOnly), 'Folder'),
            @('deny rule is not a grant',     0, $admins, @(New-TestRule $users 0x1301BF -Deny), 'File'),
            @('creating folders in a parent', 0, $admins, @(New-TestRule $users 0x4), 'Ancestor'),
            @('deleting a child of a parent', 1, $admins, @(New-TestRule $users 0x40), 'Ancestor'),
            @('generic all',                  1, $admins, @(New-TestRule $users 0x10000000), 'File')
        )
        $wrong = @($aclCases | Where-Object { @(Get-UntrustedWriters -Owner $_[2] -Rules $_[3] -Kind $_[4]).Count -ne $_[1] } | ForEach-Object { $_[0] })
        Test-Assertion "Permission rules tell protected from writable ($($aclCases.Count) cases)" ($wrong.Count -eq 0) ($wrong -join ', ')
        $gone = Get-FolderExposure -Folder (Join-Path $tmp 'no-such-folder') -Files @()
        Test-Assertion 'A folder that cannot be checked is never reported as safe' ($gone.State -ne 'Safe') $gone.State
        if ($env:OS -eq 'Windows_NT') {
            $real = Get-FolderExposure -Folder ([Environment]::SystemDirectory) -Files @()
            Test-Assertion 'System32 is reported as protected (real permissions)' ($real.State -eq 'Safe') (($real.Findings + $real.Failures) -join ' | ')
        }

        # Control characters in a Label (D4)
        Set-Content -Path (Join-Path $tmp 'ctl.psd1') -Encoding UTF8 -Value ("@{ SchemaVersion = 2; Categories = @( @{ Name = 'C'; Commands = @( @{ Id = 'bad'; Label = 'A" + [char]9 + "B'; Cmd = 'ver' }, @{ Id = 'good'; Label = 'Accentu" + [char]0xE9 + " - ok'; Cmd = 'ver' } ) } ) }")
        $ctl = Import-ToolboxCatalog -Path (Join-Path $tmp 'ctl.psd1')
        $ctlIds = @($ctl.Categories | ForEach-Object { $_.Items } | ForEach-Object { $_.Id })
        Test-Assertion 'A Label with a control character is skipped and reported, accents are kept' ($ctlIds.Count -eq 1 -and $ctlIds[0] -eq 'good' -and @($ctl.Problems | Where-Object { $_ -like '*control character*' }).Count -eq 1)

        # Should the hidden console be shown again on close?
        $cases = @(
            @($false, @('powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\t\Toolbox.ps1')),
            @($false, @('powershell.exe', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'Bypass', '-File', 'C:\t\Toolbox.ps1')),
            @($false, @('powershell.exe', '-File', 'C:\t\Toolbox.ps1', '-NoExit')),
            @($false, @('powershell.exe', '-ex', 'Bypass', '-f', 'x.ps1')),
            @($false, @('powershell.exe', 'C:\t\Toolbox.ps1')),
            @($false, @('powershell.exe', '-Command', '& x.ps1')),
            @($true,  @('powershell.exe')),
            @($true,  @('powershell.exe', '-NoLogo', '-ExecutionPolicy', 'Bypass')),
            @($true,  @('powershell.exe', '-NoExit', '-File', 'x.ps1')),
            @($true,  @('powershell.exe', '-noe', '-Command', 'cd C:\'))
        )
        $wrong = @($cases | Where-Object { (Test-ConsoleStaysOpen $_[1]) -ne $_[0] } | ForEach-Object { $_[1] -join ' ' })
        Test-Assertion "The console is shown again only when it outlives the script ($($cases.Count) command lines)" ($wrong.Count -eq 0) ($wrong -join ' | ')

        # Favorites migration (Label -> Id) and persistence
        Initialize-LogDir
        Set-Content -Path $global:favFile -Value @('SFC /scannow', 'sys-sfc-verifyonly', 'Unknown thing') -Encoding UTF8
        $known = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($k in $global:itemsById.Keys) { [void]$known.Add([string]$k) }
        $imp = Import-Favorites -Path $global:favFile -LabelToId $global:labelToId -KnownIds $known
        Test-Assertion 'Favorites saved by Label are migrated to Id, unknown entries are kept' ($imp.Changed -and $imp.Set.Contains('sys-sfc-scannow') -and $imp.Set.Contains('sys-sfc-verifyonly') -and $imp.Set.Contains('Unknown thing') -and -not $imp.Set.Contains('SFC /scannow'))
        $dirAsFile = Join-Path $global:logDir 'FavoritesIsADirectory'
        New-Item -ItemType Directory -Path $dirAsFile -Force | Out-Null
        $bad = Import-Favorites -Path $dirAsFile -LabelToId @{} -KnownIds $known
        Test-Assertion 'An unreadable favorites file is reported (Error set) instead of being silently treated as empty' ([bool]$bad.Error -and $bad.Set.Count -eq 0)
        Set-Content -Path $global:favFile -Value 'keep-me' -Encoding UTF8
        $savedFav = $global:favorites
        $global:favoritesReadError = 'simulated read failure'
        $global:favorites = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        Save-Favorites
        $global:favoritesReadError = $null
        Test-Assertion 'After a failed read, Save-Favorites refuses to overwrite the existing file' ((@(Get-Content $global:favFile) -join ',') -eq 'keep-me')
        $global:favorites = $savedFav
        $savedFav = $global:favorites
        $global:favorites = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        Save-Favorites
        Test-Assertion 'Saving an empty favorites set empties the file' (@(Get-Content $global:favFile | Where-Object { $_ }).Count -eq 0)
        [void]$global:favorites.Add('b-id'); [void]$global:favorites.Add('a-id'); Save-Favorites
        Test-Assertion 'Favorites are written sorted, one Id per line' ((@(Get-Content $global:favFile) -join ',') -eq 'a-id,b-id')
        $global:favorites = $savedFav
    } finally {
        $global:logDir = $saved.logDir; $global:logFile = $saved.logFile; $global:favFile = $saved.favFile; $global:errorFile = $saved.errorFile
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }

    # ---------------------------------------------------------------- Summary
    Write-Host ''
    $color = if ($script:testFailed -eq 0) { 'Green' } else { 'Red' }
    Write-Host ("=== {0} checks, {1} failed, {2} warning(s) ===" -f $script:testTotal, $script:testFailed, $script:testWarned) -ForegroundColor $color
    Write-Host 'Not covered here: the window itself, the elevation prompt and the commands'' real effect on Windows.' -ForegroundColor DarkGray
    if ($script:testFailed -eq 0) { exit 0 } else { exit 1 }
}

# ============================================================
# Startup checks (GUI mode only)
# ============================================================
if ($global:catalogFatal) {
    [void](Show-ToolboxMessage -Text "$($global:catalogFatal)`n`nThe toolbox cannot start without its command catalog." -Icon Error)
    Close-InstanceMutex
    Restore-HiddenConsole
    exit 1
}

# Errors raised inside event handlers would otherwise vanish (the console is hidden): route them to the log.
try {
    [System.Windows.Forms.Application]::SetUnhandledExceptionMode([System.Windows.Forms.UnhandledExceptionMode]::CatchException)
    [System.Windows.Forms.Application]::add_ThreadException({
        param($sender, $e)
        Write-ToolboxError -Where 'Unhandled UI error' -ErrorRecord $e.Exception
    })
} catch { }

# ============================================================
# Building the interface
# ============================================================
$form = New-Object System.Windows.Forms.Form
$form.Text          = "$($global:ToolboxTitle) - $($global:ToolboxBrand)"
$formHeight = 780
try {
    $workHeight = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height
    if ($workHeight -gt 300 -and $workHeight -lt $formHeight) { $formHeight = $workHeight }
} catch { }
$form.Size          = New-Object System.Drawing.Size(470, $formHeight)
$form.StartPosition = "CenterScreen"
$form.BackColor     = [System.Drawing.Color]::FromArgb(24,24,27)
$form.ForeColor     = [System.Drawing.Color]::White
$form.Font          = New-Object System.Drawing.Font("Segoe UI", 9)
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox   = $false

# KeyPreview = $true: the window receives keyboard events before child controls,
# needed to intercept Ctrl+F regardless of where focus is.
$form.KeyPreview = $true
$form.Add_KeyDown({
    param($sender, $e)
    if ($e.Control -and $e.KeyCode -eq [System.Windows.Forms.Keys]::F) {
        $global:searchBox.Focus()
        $global:searchBox.SelectAll()
        $e.SuppressKeyPress = $true
    }
    elseif ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape -and $global:searchBox.Text) {
        $global:searchBox.Text = ''
        $e.SuppressKeyPress = $true
    }
})

# Tooltip = first sentence only: the description panel already shows the whole text.
function global:Get-ShortTip {
    param([string]$Text)
    $first = ([string]$Text -split "`r?`n")[0].Trim()
    $first = ($first -split '(?<!\be\.g\.)(?<!\bi\.e\.)(?<=[.!?])\s+(?=[A-Z])')[0]
    if ($first.Length -gt 120) { $first = $first.Substring(0, 117).TrimEnd() + '...' }
    return $first
}

# Fonts are created once and shared by every row (a Font owns a GDI handle).
$fontNormal = New-Object System.Drawing.Font("Segoe UI", 9)
$fontStar   = New-Object System.Drawing.Font("Segoe UI", 10)
$fontHelp   = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)

# ------------------------------------------------------------
# Top bar: search + export + favorites filter
# In its own Dock=Top panel so it is never covered by the list (Dock=Fill).
# ------------------------------------------------------------
$topBar = New-Object System.Windows.Forms.Panel
$topBar.Dock = "Top"
$topBar.Height = 78
$topBar.BackColor = [System.Drawing.Color]::FromArgb(24,24,27)
$form.Controls.Add($topBar)

$global:searchBox = New-Object System.Windows.Forms.TextBox
$global:searchBox.Location = New-Object System.Drawing.Point(10, 8)
$global:searchBox.Width = 210
$global:searchBox.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
$global:searchBox.ForeColor = [System.Drawing.Color]::White
$global:searchBox.BorderStyle = "FixedSingle"
$global:searchBox.Font = $fontNormal
$topBar.Controls.Add($global:searchBox)

$searchHint = New-Object System.Windows.Forms.Label
$searchHint.Text = "Search for a command..."
$searchHint.ForeColor = [System.Drawing.Color]::FromArgb(120,120,125)
$searchHint.Font = $fontNormal
$searchHint.Location = New-Object System.Drawing.Point(14, 11)
$searchHint.AutoSize = $true
$searchHint.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
$topBar.Controls.Add($searchHint)
$searchHint.BringToFront()

$global:searchBox.Add_GotFocus({ $searchHint.Visible = $false })
$global:searchBox.Add_LostFocus({ if ($global:searchBox.Text -eq "") { $searchHint.Visible = $true } })
# The hint label sits on top of the text box: a click on it must give the focus to the text box.
$searchHint.Add_Click({ $global:searchBox.Focus() })

$exportJsonBtn = New-Object System.Windows.Forms.Button
$exportJsonBtn.Text = "Export JSON"
$exportJsonBtn.Location = New-Object System.Drawing.Point(228, 7)
$exportJsonBtn.Width = 90
$exportJsonBtn.Height = 24
$exportJsonBtn.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
$exportJsonBtn.ForeColor = [System.Drawing.Color]::FromArgb(0,200,255)
$exportJsonBtn.FlatStyle = "Flat"
$exportJsonBtn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60,60,65)
$exportJsonBtn.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$exportJsonBtn.Add_Click({ Export-HistoryJson })
$topBar.Controls.Add($exportJsonBtn)

$exportBtn = New-Object System.Windows.Forms.Button
$exportBtn.Text = "Export HTML"
$exportBtn.Location = New-Object System.Drawing.Point(322, 7)
$exportBtn.Width = 100
$exportBtn.Height = 24
$exportBtn.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
$exportBtn.ForeColor = [System.Drawing.Color]::FromArgb(0,200,255)
$exportBtn.FlatStyle = "Flat"
$exportBtn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60,60,65)
$exportBtn.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$exportBtn.Add_Click({ Export-History })
$topBar.Controls.Add($exportBtn)

$global:favOnlyCheck = New-Object System.Windows.Forms.CheckBox
$global:favOnlyCheck.Text = "Favorites only"
$global:favOnlyCheck.Location = New-Object System.Drawing.Point(10, 42)
$global:favOnlyCheck.AutoSize = $true
$global:favOnlyCheck.ForeColor = [System.Drawing.Color]::FromArgb(255,190,90)
$global:favOnlyCheck.Add_CheckedChanged({
    try { Update-Visibility } catch { Write-ToolboxError -Where 'Favorites filter' -ErrorRecord $_ }
})
$topBar.Controls.Add($global:favOnlyCheck)

$catHint = New-Object System.Windows.Forms.Label
$catHint.Text = "Click a category to collapse it"
$catHint.ForeColor = [System.Drawing.Color]::FromArgb(120,120,125)
$catHint.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Italic)
$catHint.Location = New-Object System.Drawing.Point(180, 44)
$catHint.AutoSize = $true
$topBar.Controls.Add($catHint)

# Discreet reminder, only when the toolbox files can be changed without administrator rights
# (or when that could not be checked). Click for details. No startup popup.
$global:folderWarning = New-Object System.Windows.Forms.Label
$global:folderWarning.Location = New-Object System.Drawing.Point(10, 68)
$global:folderWarning.AutoSize = $true
$global:folderWarning.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$global:folderWarning.ForeColor = [System.Drawing.Color]::FromArgb(255,190,90)
$global:folderWarning.Cursor = [System.Windows.Forms.Cursors]::Hand
$global:folderWarning.Visible = $false
$global:folderWarning.Add_Click({
    try { [void](Show-ToolboxMessage -Text $global:folderWarningText -Title 'Toolbox folder protection' -Icon Warning) }
    catch { Write-ToolboxError -Where 'Folder warning' -ErrorRecord $_ }
})
$topBar.Controls.Add($global:folderWarning)

function global:Set-FolderWarning {
    param($Exposure)
    if ($Exposure.State -eq 'Safe') { return }
    if ($Exposure.State -eq 'Exposed') {
        $global:folderWarning.Text = 'Warning: toolbox files are writable without admin rights (details)'
        $intro = "A program running without administrator rights could change the toolbox files. The change would then run as administrator at the next start."
        $list = $Exposure.Findings
    } else {
        $global:folderWarning.Text = 'Folder protection could not be checked (details)'
        $intro = "The permissions of the toolbox files could not be read, so they may or may not be protected."
        $list = $Exposure.Failures
    }
    $shown = @($list | Select-Object -First 6) -join "`n"
    if (@($list).Count -gt 6) { $shown += "`n... and $(@($list).Count - 6) more" }
    $global:folderWarningText = "$intro`n`n$shown`n`nTo protect them: COPY the folder (do not move it, a move keeps the old permissions) into C:\Program Files, delete the old copy and update your shortcut. Your history stays where it is. Editing the catalogs will then require administrator rights."
    $global:folderWarning.Visible = $true
    $topBar.Height = 90
}
try {
    Set-FolderWarning (Get-FolderExposure -Folder $global:toolboxRoot -Files @($(if ($PSCommandPath) { $PSCommandPath }), $global:catalogPath, $global:personalCatalogPath | Where-Object { $_ }))
} catch { Write-ToolboxError -Where 'Folder check' -ErrorRecord $_ }

# ------------------------------------------------------------
# Fixed description panel at the bottom (updates on hover). A read-only text box (not a label) so
# that a long description can be scrolled instead of being cut off.
# ------------------------------------------------------------
$descPanel = New-Object System.Windows.Forms.Panel
$descPanel.Dock = "Bottom"
$descPanel.Height = 130
$descPanel.BackColor = [System.Drawing.Color]::FromArgb(18,18,20)
$form.Controls.Add($descPanel)

$descTitle = New-Object System.Windows.Forms.Label
$descTitle.Text = "Hover over a command..."
$descTitle.ForeColor = [System.Drawing.Color]::FromArgb(0,200,255)
$descTitle.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$descTitle.Location = New-Object System.Drawing.Point(10, 6)
$descTitle.AutoSize = $true
$descPanel.Controls.Add($descTitle)

$descLabel = New-Object System.Windows.Forms.TextBox
$descLabel.Multiline = $true
$descLabel.ReadOnly = $true
$descLabel.WordWrap = $true
$descLabel.ScrollBars = "Vertical"
$descLabel.BorderStyle = "None"
$descLabel.TabStop = $false
$descLabel.BackColor = [System.Drawing.Color]::FromArgb(18,18,20)
$descLabel.ForeColor = [System.Drawing.Color]::FromArgb(210,210,215)
$descLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$descLabel.Location = New-Object System.Drawing.Point(10, 26)
$descLabel.Size = New-Object System.Drawing.Size(445, 95)
$descLabel.Text = "Each command's explanation is displayed here."
$descPanel.Controls.Add($descLabel)

# Native tooltip as a fallback (useful for keyboard/Tab navigation)
$toolTip = New-Object System.Windows.Forms.ToolTip
$toolTip.AutoPopDelay = 15000
$toolTip.InitialDelay = 400
$toolTip.ReshowDelay  = 200

# ------------------------------------------------------------
# Command list: FlowLayoutPanel (automatic stacking, natively handles hiding filtered elements without
# leaving gaps)
# ------------------------------------------------------------
$global:flowPanel = New-Object System.Windows.Forms.FlowLayoutPanel
$flowPanel = $global:flowPanel
$flowPanel.Dock = "Fill"
$flowPanel.FlowDirection = "TopDown"
$flowPanel.WrapContents = $false
$flowPanel.AutoScroll = $true
$flowPanel.BackColor = [System.Drawing.Color]::FromArgb(24,24,27)
$flowPanel.Padding = New-Object System.Windows.Forms.Padding(6)
$form.Controls.Add($flowPanel)
$flowPanel.BringToFront()

# Lookup table for filtering: each entry = {Control, Group, Search, Type, Label, Id, Shown}
$global:layoutItems = New-Object System.Collections.Generic.List[object]

# SuspendLayout/ResumeLayout: a single layout pass for the whole list instead of one per added control.
$flowPanel.SuspendLayout()

foreach ($group in $global:commandGroups.Keys) {
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = "[-] $group"
    $lbl.ForeColor = [System.Drawing.Color]::FromArgb(0,200,255)
    $lbl.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $lbl.AutoSize = $true
    $lbl.Margin = New-Object System.Windows.Forms.Padding(4,10,4,4)
    $lbl.Cursor = [System.Windows.Forms.Cursors]::Hand
    $flowPanel.Controls.Add($lbl)

    $groupNameCopy = $group
    $lbl.Add_Click({
        try {
            if (-not $global:collapsedGroups.ContainsKey($groupNameCopy)) {
                $global:collapsedGroups[$groupNameCopy] = $false
            }
            $global:collapsedGroups[$groupNameCopy] = -not $global:collapsedGroups[$groupNameCopy]
            Update-Visibility
        } catch { Write-ToolboxError -Where 'Category toggle' -ErrorRecord $_ }
    }.GetNewClosure())

    $global:layoutItems.Add([PSCustomObject]@{
        Type    = "Header"
        Control = $lbl
        Group   = $group
        Search  = $null
        Label   = $null
        Id      = $null
        Shown   = $null
    })

    foreach ($item in $global:commandGroups[$group]) {
        # Row = small horizontal panel containing [star] + [command button] + [?]
        $row = New-Object System.Windows.Forms.FlowLayoutPanel
        $row.FlowDirection = "LeftToRight"
        $row.WrapContents = $false
        $row.AutoSize = $true
        $row.AutoSizeMode = "GrowAndShrink"
        $row.Margin = New-Object System.Windows.Forms.Padding(4,2,4,2)
        $row.BackColor = [System.Drawing.Color]::FromArgb(24,24,27)

        $idCopy      = $item.Id
        $labelCopy   = $item.Label
        $launchCopy  = $item.Launch
        $displayCopy = $item.Display
        $descCopy    = $item.Desc
        $descBoxCopy = ($item.Desc -replace "`r?`n", "`r`n")   # a TextBox needs CRLF line breaks
        $confirmCopy = [bool]$item.Confirm
        $helpCopy    = $item.Help

        $starBtn = New-Object System.Windows.Forms.Button
        $starBtn.Width = 28
        $starBtn.Height = 32
        $starBtn.Margin = New-Object System.Windows.Forms.Padding(0,0,4,0)
        $starBtn.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
        $starBtn.FlatStyle = "Flat"
        $starBtn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60,60,65)
        $starBtn.Font = $fontStar
        if ($global:favorites.Contains($idCopy)) {
            $starBtn.Text = "*"
            $starBtn.ForeColor = [System.Drawing.Color]::FromArgb(255,190,90)
        } else {
            $starBtn.Text = "o"
            $starBtn.ForeColor = [System.Drawing.Color]::FromArgb(110,110,115)
        }
        $toolTip.SetToolTip($starBtn, "Add/remove from favorites")
        $starBtn.Add_Click({
            try {
                if ($global:favorites.Contains($idCopy)) {
                    [void]$global:favorites.Remove($idCopy)
                    $starBtn.Text = "o"
                    $starBtn.ForeColor = [System.Drawing.Color]::FromArgb(110,110,115)
                } else {
                    [void]$global:favorites.Add($idCopy)
                    $starBtn.Text = "*"
                    $starBtn.ForeColor = [System.Drawing.Color]::FromArgb(255,190,90)
                }
                Save-Favorites
                Update-Visibility
            } catch { Write-ToolboxError -Where 'Favorites' -ErrorRecord $_ }
        }.GetNewClosure())
        $row.Controls.Add($starBtn)

        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = $item.Label
        $btn.Width = 334
        $btn.Height = 32
        $btn.Margin = New-Object System.Windows.Forms.Padding(0)
        $btn.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
        $btn.ForeColor = [System.Drawing.Color]::White
        $btn.FlatStyle = "Flat"
        $btn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60,60,65)
        $btn.TextAlign = "MiddleLeft"
        $btn.Padding = New-Object System.Windows.Forms.Padding(10,0,0,0)
        # AutoEllipsis: the longest labels exceed the button width; without it WinForms cuts the text
        # off abruptly. The full label stays visible in the description panel on hover.
        $btn.AutoEllipsis = $true

        # Visual warning if confirmation is required
        if ($item.Confirm) {
            $btn.ForeColor = [System.Drawing.Color]::FromArgb(255,190,90)
        }

        $btn.Add_Click({
            try {
                Invoke-ConsoleCommand -Id $idCopy -Title $labelCopy -Launch $launchCopy -Display $displayCopy -Desc $descCopy -RequireConfirm $confirmCopy -Sensitive $confirmCopy
            } catch { Write-ToolboxError -Where "Command '$labelCopy'" -ErrorRecord $_ }
        }.GetNewClosure())

        # Updates the fixed description panel on hover and on keyboard focus (Tab)
        $showDesc = {
            $descTitle.Text = $labelCopy
            $descLabel.Text = $descBoxCopy
            $btn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(0,200,255)
            $btn.FlatAppearance.BorderSize = 2
        }.GetNewClosure()
        $hideFrame = {
            $btn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60,60,65)
            $btn.FlatAppearance.BorderSize = 1
        }.GetNewClosure()
        $btn.Add_MouseEnter($showDesc)
        $btn.Add_GotFocus($showDesc)
        $btn.Add_MouseLeave($hideFrame)
        $btn.Add_LostFocus($hideFrame)

        # Native tooltip as a fallback (keyboard focus / accessibility)
        $toolTip.SetToolTip($btn, (Get-ShortTip $descCopy))

        # Right-click: copy the command, or view it. For a Script the READABLE source is used.
        $copyMenu = New-Object System.Windows.Forms.ContextMenuStrip
        $copyItem = New-Object System.Windows.Forms.ToolStripMenuItem "Copy command"
        $copyItem.Add_Click({
            try { [System.Windows.Forms.Clipboard]::SetText($displayCopy) } catch { Write-ToolboxError -Where 'Copy command' -ErrorRecord $_ }
        }.GetNewClosure())
        [void]$copyMenu.Items.Add($copyItem)
        $viewItem = New-Object System.Windows.Forms.ToolStripMenuItem "View command"
        $viewItem.Add_Click({
            try {
                [void](Show-ToolboxMessage -Text $displayCopy -Title $labelCopy)
            } catch { Write-ToolboxError -Where 'View command' -ErrorRecord $_ }
        }.GetNewClosure())
        [void]$copyMenu.Items.Add($viewItem)
        $btn.ContextMenuStrip = $copyMenu

        $row.Controls.Add($btn)

        # Optional help button ("?"): reserved on EVERY row to keep consistent alignment across the list,
        # but active/bright only if the command has a Help field in the catalog.
        $helpBtn = New-Object System.Windows.Forms.Button
        $helpBtn.Text = "?"
        $helpBtn.Width = 28
        $helpBtn.Height = 32
        $helpBtn.Margin = New-Object System.Windows.Forms.Padding(4,0,0,0)
        $helpBtn.FlatStyle = "Flat"
        $helpBtn.Font = $fontHelp
        if ($helpCopy) {
            $helpBtn.BackColor = [System.Drawing.Color]::FromArgb(38,38,42)
            $helpBtn.ForeColor = [System.Drawing.Color]::FromArgb(40,220,255)
            $helpBtn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(60,60,65)
            $toolTip.SetToolTip($helpBtn, "More explanation")
            $helpBtn.Add_Click({
                try {
                    [void](Show-ToolboxMessage -Text $helpCopy -Title $labelCopy)
                } catch { Write-ToolboxError -Where 'Help' -ErrorRecord $_ }
            }.GetNewClosure())
        } else {
            # No detailed help: dimmer button that opens the description.
            $helpBtn.BackColor = [System.Drawing.Color]::FromArgb(32,32,36)
            $helpBtn.ForeColor = [System.Drawing.Color]::FromArgb(150,150,155)
            $helpBtn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(45,45,50)
            # Enabled stays $true: a disabled WinForms button ignores ForeColor.
            if ($descCopy) {
                $toolTip.SetToolTip($helpBtn, "Description")
                $helpBtn.Add_Click({
                    try {
                        [void](Show-ToolboxMessage -Text $descCopy -Title $labelCopy)
                    } catch { Write-ToolboxError -Where 'Help' -ErrorRecord $_ }
                }.GetNewClosure())
            }
        }
        $row.Controls.Add($helpBtn)

        $flowPanel.Controls.Add($row)

        $global:layoutItems.Add([PSCustomObject]@{
            Type    = "Button"
            Control = $row
            Group   = $group
            Search  = ("$labelCopy $descCopy $helpCopy").ToLowerInvariant()
            Label   = $labelCopy
            Id      = $idCopy
            Shown   = $null
        })
    }
}

$flowPanel.ResumeLayout()

# Filter once the typing pauses (200 ms), not at every key. Clearing the box applies at once.
$global:searchTimer = New-Object System.Windows.Forms.Timer
$global:searchTimer.Interval = 200
$global:searchTimer.Add_Tick({
    $global:searchTimer.Stop()
    try { Update-Visibility } catch { Write-ToolboxError -Where 'Search' -ErrorRecord $_ }
})
$global:searchBox.Add_TextChanged({
    try {
        $global:searchTimer.Stop()
        if ($global:searchBox.Text) { $global:searchTimer.Start() } else { Update-Visibility }
    } catch { Write-ToolboxError -Where 'Search' -ErrorRecord $_ }
})

Update-Visibility

# Messages that need the window to be on screen first
$form.Add_Shown({
    try {
        if ($global:catalogProblems.Count -gt 0) {
            $shown = @($global:catalogProblems | Select-Object -First 8)
            $more  = $global:catalogProblems.Count - $shown.Count
            $text  = "The command catalog has $($global:catalogProblems.Count) issue(s):`n`n- " + ($shown -join "`n- ")
            if ($more -gt 0) { $text += "`n... and $more more." }
            [void](Show-ToolboxMessage -Text $text -Title $global:ToolboxTitle -Icon Warning)
        }
        if ($global:startupWarnings.Count -gt 0) {
            [void](Show-ToolboxMessage -Text ($global:startupWarnings -join "`n`n") -Title $global:ToolboxTitle -Icon Warning)
        }
        $other = Test-ElevatedAsDifferentUser
        if ($other) {
            [void](Show-ToolboxMessage -Icon Warning -Title $global:ToolboxTitle -Text ("The toolbox runs as '$($other.Elevated)' but '$($other.SignedIn)' is signed in.`n`nCommands that change per-user (HKCU) settings will apply to '$($other.Elevated)', and reports are saved to that account's Desktop. Start the toolbox from the signed-in account with 'Run as administrator' to avoid this."))
        }
    } catch { Write-ToolboxError -Where 'Startup checks' -ErrorRecord $_ }
})

try {
    [System.Windows.Forms.Application]::Run($form)
} catch {
    Write-ToolboxError -Where 'Main window' -ErrorRecord $_
} finally {
    Close-InstanceMutex
    Restore-HiddenConsole
}

# SIG # Begin signature block
# MIIFwgYJKoZIhvcNAQcCoIIFszCCBa8CAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCCBSI07cqflfdxO
# AnKLxYMgvkJydVAgx1/4CztkxyjiVKCCAygwggMkMIICDKADAgECAhB6X4r8AlBU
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
# ARUwLwYJKoZIhvcNAQkEMSIEINDiXSp+RF2l1qY4GlhuPF5k3jyeikxwq+xrOL3h
# 5LqRMA0GCSqGSIb3DQEBAQUABIIBALhXsYIA8BG9cnaQvadOCt9/iIJImy7QKLPE
# CsCzhTpX4X089Fn5PMrVk4Ddc1va7CL8XCt6LWEFhGPGRv20f3g1ffO2aUsd2d04
# 8rIouyE34M3ewGB1zhlHseatzhdFfFcwwOXsWG0En6+ncSP6OEbGrOlVgCrnssUP
# 99BHRGFHE2pSI+oKk2uVW+2Tun2gx9vGrUVq5dBbFxC0OMnwWhGyVgErjCbt0J7/
# 2J8+LGK2XWWD9eKzem3bMXMBNngVXHP9MlRorlbP9NLUuRHsDi8zIPlmvok2w5Yl
# Pj2sgQWzD4ErwsW4lj0wl7oyRWwWJ4gBYTsHd4DGrKkZl/TX/BM=
# SIG # End signature block
