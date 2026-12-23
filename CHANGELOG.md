# Changelog

The version number lives in one file, [`app/VERSION`](app/VERSION), and appears at the bottom of the sidebar.

## 1.0.1

The tools that change something on this computer were run for real on temporary Windows machines, with a check before and after. The Active Directory tools, joining a domain, the Windows upgrade and signing users off were checked with substitutes only. Creating a restore point was not checked, because the temporary machines do not support it. These are the problems that turned up.

### Security
- **Clear temporary files** no longer follows a link. A user could replace their own temporary folder with a link to another place, and the tool, running as administrator, cleaned that place.
- **Clear temporary files** handles names with `[` and `]` literally. An old file named `[ab].log` could delete the new files `a.log` and `b.log`.
- **Reset Teams cache** does not rename anything through a link to another place either.

### Fixed
- **Windows upgrade:** any value other than `11`, such as `Windows 11` or `12`, started an upgrade to Windows 10. Now only 10 and 11 are accepted.
- **Join a domain:** a computer that is already in another domain got "no change". Now it says that the computer was not moved.
- **System file repair:** newer Windows versions word the log differently (seen on Windows Server 2025), so a real repair was reported as "No problems found". Repairs from earlier runs are no longer counted.
- **Add a network printer:** "done" is shown only when Windows registered the printer. A name Windows cannot connect to gets a warning, and so does a printer whose connection could not be checked. The tool stops waiting after 90 seconds.
- **Daily report schedule:** an hour that is not valid is refused. Before, it was replaced with 07:30, or reported as partly done although no task was created.
- **Update software:** an application that is already up to date is no longer reported as failed.
- **Reset Teams cache:** says so when there is nothing to reset. This tool and **Reset Windows Update** can run twice within the same minute.

## 1.0.0

First packaged release: a ZIP with an installer, a SHA-256 file and instructions in Hebrew and English.

### Security
- **One-time code instead of a token in the address.** The browser gets a code that works once and expires after 60 seconds, and exchanges it for the session token. The token no longer appears in the browser's command line. Using a code twice closes the server.
- **File access is checked on the full path.** `/api/open` and the static files resolve the path first, then compare it with the allowed folder. Only `.html` and `.csv` reports open.
- **Installer.** The program goes to `Program Files`, where only administrators can change it. Settings, logs and reports go to `ProgramData`, writable by administrators only. A portable run still works and shows a warning.
- **Excel formulas are neutralised** in CSV files and in copied tables. Negative numbers stay numbers.
- **The log cannot be forged:** line breaks and `|` are removed from every logged value.
- Content-Security-Policy, `nosniff`, `no-referrer` and a frame ban on every response.
- Sensitive results are erased from memory after five minutes, or as soon as you leave the screen.
- Reports and the browser open with normal user rights, not as administrator.

### Added
- English interface next to Hebrew, with a switch that is remembered: all 67 tools, their fields, warnings, messages and reports.
- First-run setup in three steps, with a connection test. Mistakes are marked on the exact field.
- "System check" screen: what is missing on this computer and how to fix it.
- Favourites, run history with "Run again", and a Windows notification when a long tool finishes in the background.
- A "Partial" result, in the screen, the log and the report, when only some of the work succeeded.
- `THIRD-PARTY-NOTICES.txt`: the licences of the libraries and fonts inside the interface, in the ZIP and in the installed copy. The UI build writes it.
- Automated tests (Pester), PSScriptAnalyzer and a UI build on GitHub Actions, including a real install and uninstall.

### Changed
- Row status is a code (`ok`, `warn`, `crit`…) and no longer depends on Hebrew text.
- CSV and HTML include every column, also when a column is missing from the first row.
- Full keyboard use, screen-reader labels and WCAG AA contrast in light and dark.
- Search ignores hyphens, so "Wi-Fi" finds "WiFi".

### Fixed
- Standalone scripts: errors that were silently ignored are now reported, helper functions that change something support `-WhatIf` themselves, and `Set-OutlookRegistryFixes.ps1` stops if its registry backup fails.
