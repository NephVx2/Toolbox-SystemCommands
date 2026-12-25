# Changelog

All notable changes to Toolbox-SystemCommands. The French version went from 2.5.7 straight to 2.7.2 and includes everything listed up to 2.7.2.

## 2.7.2

### Security
- Exported HTML and JSON files are selected in Explorer instead of being opened with administrator rights.

### French version
- Rebuilt from 2.7.2: interface, catalog, help texts and console messages in French, with accents.
- Keeps the French report folder and file names; 2.5.7 favorites and history are reused.
- "Test NextDNS" removed from the public catalog.

## 2.7.1

### Changed
- Existing restore points: creation time shown as a readable local date.
- Driver export manifest: dates written as `yyyy-MM-dd`.
- Search filters 200 ms after typing stops; clearing the box applies at once.

## 2.7.0

### Added
- Folder protection reminder: an orange line (details on click) when the toolbox files can be changed without administrator rights, or when this cannot be checked. Warns only.

## 2.6.7

### Changed
- `?` on commands without detailed help opens the description.
- `Esc` clears the search; the description panel follows keyboard focus.
- Command tooltips show the first sentence only.
- A label containing a control character is rejected and reported.

## 2.6.6

### Fixed
- Disable OneDrive sync reports the result of each step.
- Winlogon commands no longer report "no password stored" when the read failed.
- Disable automatic IPv6 tunnels reports `netsh` failures.

### Changed
- 14 help texts state that undoing returns to Windows or fixed values, not necessarily your previous ones.
- Self-test rejects silenced errors on state-changing cmdlets.

## 2.6.5

### Fixed
- "Already running" no longer remains after the toolbox is closed from a console that stays open.
- The console hidden at startup is shown again on close when it stays open.
- An unwritable `Errors.log` is reported as such.
- An unknown or non-numeric `SchemaVersion` is refused without an unhandled error.

### Added
- Duplicate labels are reported.
- Self-test checks the personal catalog and reports problems as warnings.

## 2.6.4

### Added
- History lines record the command `Id` and the UTC offset; JSON gains `Id` and `Offset`.
- User column in the HTML report when several users are present.

### Changed
- "Sensitive commands" renamed to "Confirmed commands" in the HTML report.

### Fixed
- Impossible dates are shown as "Unknown date" instead of being accepted.

## 2.6.3

### Changed
- "Disable legacy name resolution" is now **Disable LLMNR and NetBIOS over TCP/IP**; it no longer disables mDNS.

### Added
- Re-enable LLMNR and NetBIOS over TCP/IP, Disable mDNS, Enable mDNS.

## 2.6.2

### Fixed
- Driver manifest matches each exported folder exactly (a `Match` column shows how).
- Delivery Optimization service: the actual state is shown.
- PowerShell 2.0: an incomplete feature list is treated as an error.

## 2.6.1

### Security
- Consoles start with `cmd /d`, `-NoProfile`, the full PowerShell path and `System32` as working directory.
- Only a real `$true` / `$false` is accepted for `Confirm`.

### Fixed
- Unreadable favorites are never overwritten.
- Reset WU components, PowerShell 2.0, driver export, Windows Error Reporting and telemetry services.

## 2.6.0

### Changed
- Catalog schema 2: stable `Id`, `Risk` level, readable `Script` blocks.
- Favorites stored by `Id`; older ones are converted.
- History dates in ISO format; older lines are still read.
- Self-test rewritten.

### Fixed
- HTML export failing with some regional date formats; HTML escaping.
- Commands that reported success after a failure.
- Reports folder found when the Desktop is redirected.

### Added
- Single instance, `Errors.log`, strict catalog loader.

### Removed
- NextDNS test.

## 2.5.7
- 12 security commands added (157 commands).
