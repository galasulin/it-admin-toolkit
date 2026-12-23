# IT Toolkit

One window with 67 tools for daily IT work: workstation checks and fixes, new computers and upgrades, printers, servers and SQL backups, Active Directory, Office 365, security, network and reports. In English and Hebrew.

[עברית](README.md)

## Install

1. Download `IT-Toolkit-1.0.1.zip` and extract it.
2. Double-click `Install.cmd` and approve the administrator prompt.
3. Open **IT Toolkit** from the Start menu. The first time, a three-step setup asks for your organisation, servers and backups.

**Check the download:** `Get-FileHash .\IT-Toolkit-1.0.1.zip` must return the value in `IT-Toolkit-1.0.1.zip.sha256`.

| What | Where |
|---|---|
| Program | `C:\Program Files\IT-Toolkit`. Only administrators can change it |
| Settings, logs and reports | `C:\ProgramData\IT-Toolkit`. Only administrators can change them; the user who installed can read them |

- **Upgrade:** run `Install.cmd` from the new ZIP. Settings and reports stay.
- **Move from an older portable copy:** `Install.cmd -ImportFrom "C:\IT-Toolkit"` copies its settings, logs and reports.
- **Remove:** from "Installed apps" in Windows. Settings and reports stay, unless you type `DELETE` when it asks.

## Run without installing

Double-click `Run.cmd` and approve the prompt. Everything is then kept in the folder itself, and the app shows a warning: another program of the same user can change files that run as administrator. This suits a trial or a USB drive.

**If nothing opens:** `Run-Classic.cmd` starts the classic WPF window with the same tools.

## Requirements

Windows 10, 11 or Server with Windows PowerShell 5.1. Microsoft Edge for the app window (without it, the default browser opens). Remote computers need WinRM. The "System check" screen shows what is missing and how to fix it.

## What each tool may do

| Mark | Type | What happens |
|---|---|---|
| Grey | Read only | Changes nothing. Runs at once |
| Orange | Makes a change | Shows exactly what will happen, where, and with which values. Runs only after you confirm |
| Purple | Sensitive data | Asks before showing, and again before saving to a file |

The full documentation is in the [repository README](https://github.com/galasulin/it-admin-toolkit#readme).
