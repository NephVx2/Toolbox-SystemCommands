# Toolbox-SystemCommands

🇫🇷 [Version française](README_FRENCH.md)

A dark-themed WinForms launcher for Windows 11 system commands. One click runs a diagnostic or maintenance command in its own console window — no more hunting for the right `DISM`/`SFC`/`netsh` incantation or retyping it from memory every time.

> Version 2.7.2: 159 commands across 9 categories, each with a plain-language description, confirmation prompts on anything that changes the system, a launch history, and a built-in self-test that never needs admin rights or opens the UI.

---

## Table of contents

- [Overview](#overview)
- [Folder structure: EN vs FRENCH](#folder-structure-en-vs-french)
- [Screenshots](#screenshots)
- [Interface features](#interface-features)
- [Command catalog](#command-catalog)
- [Command safety model](#command-safety-model)
- [Prerequisites](#prerequisites)
- [First run](#first-run-step-by-step)
- [Where to put the toolbox](#where-to-put-the-toolbox)
- [Desktop shortcut](#desktop-shortcut)
- [Command-line parameters](#command-line-parameters)
- [Files written by the script](#files-written-by-the-script)
- [Extending the catalog](#extending-the-catalog)
- [Multi-machine deployment](#multi-machine-deployment)
- [Troubleshooting](#troubleshooting)

---

## Overview

`Toolbox-SystemCommands.ps1` is a graphical launcher (WinForms, dark theme) for the day-to-day PowerShell/cmd commands used to diagnose and maintain a Windows 11 machine: disk health, network resets, Windows Update repairs, driver checks, security posture, privacy/telemetry settings, and more.

Each command runs in **its own console window** (`cmd.exe /k`), so you see the raw output. The toolbox does not capture or reinterpret it.

The app **self-elevates on launch**: elevation happens once, and every console it opens inherits it. Only one instance can run at a time.

**`Commands.psd1`**, the command catalog, must stay in the same folder as the script. An optional **`Commands.Personnel.psd1`** in that folder adds your own commands.

---

## Folder structure: EN vs FRENCH

This repository has one folder per language:

| Folder | Contents |
|---|---|
| **`Toolbox-SystemCommands-EN/`** | `Toolbox-SystemCommands.ps1` + `Commands.psd1`, **version 2.7.2**, documented here |
| **`Toolbox-SystemCommands-FRENCH/`** | `Toolbox-SystemCommands-FRENCH.ps1` + `Commands-FRENCH.psd1`, **version 2.7.2**: same commands and behavior, in French |

Copy the two files of **one** folder together; never mix a script and a catalog from different folders.

---

## Screenshots

<p float="left">
  <img src="https://raw.githubusercontent.com/NephVx2/Toolbox-SystemCommands/main/screenshots-ENGLISH/01-system-integrity.png" width="48%" />
  <img src="https://raw.githubusercontent.com/NephVx2/Toolbox-SystemCommands/main/screenshots-ENGLISH/10-html-preview.png" width="48%" />
</p>

Left: the main window (System integrity category expanded, favorites/search/export bar, fixed description panel) with the Full Integrity Pack's help popup open. Right: the exported HTML history report.

More screenshots (Disk, Windows Update, Performance, Quick security, Privacy/Telemetry, a live virtualization-state check, a live telemetry-services check, and Miscellaneous) are in the [`screenshots-ENGLISH`](https://github.com/NephVx2/Toolbox-SystemCommands/tree/main/screenshots-ENGLISH) folder.

---

## Interface features

| Feature | Detail |
|---|---|
| **Collapsible categories** | Click a category header to fold or unfold it |
| **Favorites** | Click the star next to a command. Saved by command Id in `Favorites.txt`, so renaming a button keeps the favorite. "Favorites only" filter available |
| **Search** | `Ctrl+F` jumps to the search box, `Esc` clears it. Matches the label, description and help text |
| **Help button (`?`)** | Cyan: opens the detailed help (96 of 159 commands). Dimmed: opens the short description |
| **Keyboard** | `Tab` moves between buttons; the description panel follows the focus |
| **Right-click** | **Copy command** or **View command**: the readable command or script behind the button |
| **Confirmation prompts** | Commands that change the system ask Yes/No first (see [Command safety model](#command-safety-model)) |
| **History** | Each launch records date and UTC offset, machine, user, Windows version, process PID and command Id |
| **HTML export** | Dark report grouped by day, with a live filter, stat cards, and confirmed commands highlighted in orange. A User column appears when several users are present |
| **JSON export** | The same history as machine-readable JSON. Exports are selected in Explorer, not opened with administrator rights |
| **Folder protection reminder** | An orange line appears if the toolbox files can be changed without administrator rights (see [Where to put the toolbox](#where-to-put-the-toolbox)) |

<img src="https://raw.githubusercontent.com/NephVx2/Toolbox-SystemCommands/main/screenshots-ENGLISH/08-check-telemetry-service.png" width="70%" />

*The `?` button's help popup, open on "Check telemetry services".*

---

## Command catalog

**159 commands** across **9 categories**. Full plain-language description and (for many) an extended help text are shown directly in the app — this table is a map, not a substitute for it.

| Category | Count | Examples |
|---|---|---|
| **System integrity** | 12 | SFC /scannow, DISM CheckHealth/ScanHealth/RestoreHealth, combined CHKDSK+DISM+SFC pack, restore points |
| **Disk** | 11 | CHKDSK on the system drive (read-only and repair variants), SMART status, TRIM verification, real-time disk latency, disk error history |
| **Network** | 17 | DNS flush, Winsock/TCP-IP reset, IP lease renewal, Wi-Fi networks/speed, public IP, multi-level connectivity diagnostic, `hosts` file contents |
| **Windows Update** | 9 | Component reset, forced scan, Microsoft Store reset, update history, SoftwareDistribution cache size, pending-reboot check |
| **Performance** | 16 | Startup apps (including scheduled-task-based ones), boot time breakdown, WinSAT score, HVCI/VBS toggles, top RAM/CPU processes, Windows Search service |
| **Drivers / Hardware** | 12 | Devices in error state, NVIDIA GPU status, BIOS/motherboard info, installed RAM, recently installed drivers, disabled devices |
| **Quick security** | 37 | Defender status, SMBv1 check, firewall verification, Secure Boot/TPM, BitLocker, failed logon attempts, ASR rules, UAC, Credential Guard, Controlled Folder Access, automatic IPv6 tunnels (Teredo / 6to4 / ISATAP), legacy name resolution (LLMNR / NetBIOS / mDNS), Defender in depth (exclusions, Tamper Protection) and threat history, PowerShell hardening (v2, logging), remote-access services, stored credentials and autologon — most with a read-only check and, where a safe fix exists, a matching disable command |
| **Privacy / Telemetry** | 28 | Telemetry level, camera/mic/location access, Advertising ID, Windows Recall, Start menu web search & sponsored suggestions, Copilot, Delivery Optimization, WER, OneDrive sync — most as paired "check status" / "disable" commands |
| **Miscellaneous** | 17 | Battery report, power diagnostics, DirectX report, Windows activation status, unexpected shutdown history, time sync, installed printers |

---

## Command safety model

- **Each command declares a risk level**: `ReadOnly`, `Maintenance`, `Modify` or `Disruptive`.
- **35 commands ask for confirmation.** `Modify` and `Disruptive` commands always do, even if the catalog says otherwise. A missing or invalid `Confirm` value means "ask".
- **Undoing a change** often returns to Windows defaults or fixed values, not necessarily to what you had before. Check the current state first, and read the `?` help.
- **The self-test checks the catalog**: unique Ids and labels, no `wmic`, no hard-coded `C:`, every script parses and avoids syntax that Windows PowerShell 5.1 lacks, and state-changing cmdlets do not silence their errors (one declared exception for a temporary file).
- **Scripts are stored as readable text** in the catalog and encoded only at launch.

---

## Prerequisites

- Windows 10 or 11.
- Windows PowerShell 5.1 (built into Windows).
- Administrator rights (UAC prompt at launch). `-SelfTest` needs none.
- `Commands.psd1` in the same folder as the script. If it is missing or invalid, the toolbox shows an error and does not start.
- If your execution policy requires signed scripts (`AllSigned`), the signing certificate must be trusted on the machine.

---

## First run (step by step)

1. Copy **both** `Toolbox-SystemCommands.ps1` **and** `Commands.psd1` into the same folder. See [Where to put the toolbox](#where-to-put-the-toolbox).

2. Open a PowerShell terminal, then go to the folder that contains both files (adjust the path; keep the quotes if it contains spaces):

   ```powershell
   cd "$HOME\Downloads"
   ```

3. **Unblock both files** if you downloaded them from the Internet. Windows flags downloaded files, and PowerShell's execution policy (`RemoteSigned`, for example) refuses to run a flagged script:

   ```powershell
   Unblock-File .\Toolbox-SystemCommands.ps1
   Unblock-File .\Commands.psd1
   ```

   If PowerShell says instead that running scripts is disabled on this system (the Windows default policy is `Restricted`), allow scripts for the current account first (the change applies to this account only, not to the whole machine):

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
   ```

   Still blocked? See the [step-by-step guide](https://github.com/NephVx2/Script-blocked-Look-at-this).

4. Validate the catalog and internal functions **without opening the UI and without admin rights**:

   ```powershell
   .\Toolbox-SystemCommands.ps1 -SelfTest
   ```

   It checks the catalog, command launching, history and exports, favorites and folder permissions. Version 2.7.2 runs 89 checks on Windows (90 with a personal catalog). Exit code `0` means all passed, `1` means at least one failure. Warnings about a personal catalog do not make it fail.

5. Launch the toolbox normally (accept the UAC prompt):

   ```powershell
   .\Toolbox-SystemCommands.ps1
   ```

6. Browse by category, or press `Ctrl+F` and search for what you need (e.g. "DNS", "BitLocker", "telemetry").

7. Click a command. If it changes the system, confirm the Yes/No prompt. A console window opens and runs it — read its output directly there.

8. Star (⭐) the commands you use often — they'll be quickly filterable afterward without hunting through categories.

9. When you want to review what's been run, use the HTML or JSON export button in the top bar.

---

## Where to put the toolbox

The toolbox runs as administrator. If a program without administrator rights can change the script or a catalog, its change runs as administrator at the next launch. This is the case in your Desktop or Downloads folder, even with an administrator account.

- **Recommended:** **copy** the folder into `C:\Program Files`, then delete the old one and update your shortcut. Do not move it: a move keeps the old permissions.
- Your history and favorites stay where they are.
- Updating the script or editing a catalog then requires administrator rights.

The toolbox only warns (orange line, details on click). It never changes permissions and never blocks the launch. Deny rules are not evaluated, so it may warn when not needed.

---

## Desktop shortcut

A desktop shortcut gives you a double-click launcher.

1. Right-click the Desktop → **New → Shortcut**.

2. For the location, enter (adjust the script path to wherever you placed it) — pick whichever variant matches what's installed on the machine:

   **Windows PowerShell 5.1** (built into every Windows install, always available):

   ```
   powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Program Files\Toolbox-SystemCommands\Toolbox-SystemCommands.ps1"
   ```

   **PowerShell 7+** (only if installed separately):

   ```
   pwsh.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Program Files\Toolbox-SystemCommands\Toolbox-SystemCommands.ps1"
   ```

   | Flag | Why |
   |---|---|
   | `-NoProfile` | Skips loading your PowerShell profile script, so the toolbox starts faster and isn't affected by anything custom in your profile |
   | `-ExecutionPolicy Bypass` | Applies only to this one process — lets the script run even if the system's default execution policy would otherwise block it, without changing that policy machine-wide |
   | `-WindowStyle Hidden` | Suppresses the launching process's own console window, so only the toolbox's own GUI appears |

   Both variants end up behaving identically: the toolbox self-elevates on launch via `Start-Process powershell.exe -Verb RunAs` (see the script's auto-elevation block), which always relaunches under Windows PowerShell 5.1 once you accept the UAC prompt — regardless of whether the shortcut itself started with `powershell.exe` or `pwsh.exe`. The choice between the two only affects that first, brief, non-elevated moment before UAC fires; pick whichever engine you actually have installed.

3. Name the shortcut (e.g. "Toolbox System Commands"), then finish.

4. *(Optional)* Right-click the new shortcut → **Properties** → **Change Icon...** to pick something more recognizable than the default PowerShell icon.

5. *(Optional)* On the same **Properties** tab, set **Run** to **Minimized** as an extra safeguard — with `-WindowStyle Hidden` already in the command this is normally unnecessary, but it's a harmless belt-and-suspenders option on systems where a security tool intercepts and overrides `-WindowStyle`.

The UAC elevation prompt still appears on launch — `-WindowStyle Hidden` only hides the console window, it doesn't (and shouldn't) suppress the administrator confirmation.

---

## Command-line parameters

| Parameter | Description |
|---|---|
| `-SelfTest` | Runs the built-in checks and exits. No admin rights, no window. Exit code `0` = all passed, `1` = at least one failure |

There is no parameter to launch a specific command.

---

## Files written by the script

All files are in `Desktop\Maintenance_Reports\ToolboxCommands\` (the Desktop may be redirected, for example to OneDrive).

| File | Content |
|---|---|
| `History.log` | One line per launch. Lines written by older versions are still read |
| `Favorites.txt` | One command Id per line. Favorites saved by label are converted |
| `Errors.log` | Internal errors, created only when one occurs |
| `History.html` | Visual report, on demand |
| `History.json` | Same data as JSON, on demand |

The log records *what* was launched, not its output. Some commands also write their own reports under `Maintenance_Reports`.

---

## Extending the catalog

Put your own commands in **`Commands.Personnel.psd1`** next to the script, so that an update of `Commands.psd1` does not overwrite them.

```powershell
@{
    SchemaVersion = 2
    Categories = @(
        @{
            Name = 'My commands'
            Commands = @(
                @{ Id      = 'my-ip-config'
                   Label   = "My IP configuration"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'ipconfig /all'
                   Desc    = "Shown in the description panel." }
            )
        }
    )
}
```

- Use `Cmd` for a native command (cmd.exe syntax, no double quotes), or `Script` for PowerShell 5.1 code in a single-quoted here-string (`@' ... '@`). Exactly one of the two.
- `Desc` and `Help` are double-quoted: write a literal `$` as `` `$ ``.
- Never change an `Id` once used. To rename a button, add `OldLabels = @('old text')`.
- A label with a control character (tab, line break) is skipped and reported.
- `SchemaVersion` must be 1 or 2.
- Run `-SelfTest` after editing. It reports problems in your catalog as warnings.

---

## Multi-machine deployment

1. Copy the script and `Commands.psd1` together (plus your personal catalog if you use one), preferably under `C:\Program Files`.
2. Trust the signing certificate if your execution policy requires it.
3. Run `-SelfTest` on each machine.
4. It is an interactive tool, not meant for unattended scheduled tasks.

---

## Troubleshooting

<details>
<summary><strong>"Already running", but no window is visible</strong></summary>

Another PowerShell process still holds the toolbox, possibly one left by a version older than 2.6.5. Close your PowerShell consoles, or find the process with `Get-Process powershell, pwsh`.
</details>

<details>
<summary><strong>The toolbox does not start</strong></summary>

Read the error message: a missing or invalid `Commands.psd1` stops the launch. Run `-SelfTest` for details.
</details>

<details>
<summary><strong>-SelfTest reports a FAIL</strong></summary>

The check name and its detail point to the command or file concerned. Fix it, then run `-SelfTest` again.
</details>

<details>
<summary><strong>A command is missing, or a catalog warning appears at startup</strong></summary>

The message names the rejected entry and the reason (duplicate Id, both `Cmd` and `Script`, control character in the label...).
</details>

<details>
<summary><strong>The history does not show what a command printed</strong></summary>

By design: each command runs in its own console and its output is not captured.
</details>

---

<sub>Toolbox-SystemCommands 2.7.2: WinForms launcher with confirmation on system changes, launch history and built-in self-test.</sub>
