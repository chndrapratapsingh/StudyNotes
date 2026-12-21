# StudyNotes

**Your plans. Your desktop.**

StudyNotes is a Windows desktop productivity planner designed to keep your schedules and goals visible, without opening a separate full-screen task manager. It started as a personal tool for GATE preparation and now supports independent boards for any kind of project or study schedule.

**Version:** 1.0.0 RC2 · **Platform:** Windows 10/11 (testing pending) · **Architecture:** PowerShell 5.1 + WPF

## Preview
![StudyNotes Desktop Preview](./Screenshot%202026-12-21%20181000.png)

## Features

- Multiple independent, translucent desktop boards with custom titles and date ranges.
- Interactive circular checkboxes, progress bars and completion tracking.
- Smart deadline countdown, pending task count and required daily target.
- Upcoming, active, due-today, overdue and completed schedule states.
- Resizable panels, modern scrollbars, and saved window sizes and positions.
- Custom fonts, text/background colors, accent color and opacity.
- Add, edit and remove tasks; close, reopen and delete individual boards.
- Optional auto-start via the installer, with no account or network requirement.

## Quick start

1. Download or clone this repository and keep the files together.
2. Exit any running StudyNotes instance.
3. On Windows, double-click `Launch.vbs` to open StudyNotes.

Windows PowerShell 5.1, WPF and Windows Script Host must be available. The front end does not require Electron, Node.js or Python.

> StudyNotes is a transparent desktop widget, not an Explorer-integrated wallpaper. Other applications can cover it. The current launcher uses process-scoped PowerShell ExecutionPolicy Bypass to run the local script; review the source before running. No system-wide policy is changed.

## How to use

| Action | What it does |
| --- | --- |
| + in the header | Create another board |
| Grid button | Manage and reopen boards |
| Settings | Change title, dates, fonts, colors and opacity; delete a board |
| Circular checkbox | Complete or reopen a task |
| Right-click a task | Edit or remove a task |
| Drag an edge or corner | Resize a board |
| Right-click the header | Lock position/size or exit the application |
| X | Close the selected board without deleting its notes |

### Smart schedule tracking

Each board calculates the required daily target from the pending tasks and the available calendar days. The deadline is included; future boards start counting on their start date.

For example: 13 total tasks, 1 completed, and 3 available days = **4 tasks/day**.

Targets update on task and date changes, and open boards refresh their calendar status every minute. Overdue boards display a warning instead of an invalid daily target. Without an end date, no target is calculated. The calculation assumes tasks are equally weighted and includes weekends.

## Build the Windows installer

1. Install [Inno Setup 6](https://jrsoftware.org/isinfo.php).
2. Open `StudyNotes.iss` in Inno Setup Compiler.
3. Choose **Build → Compile**.
4. The expected output is `dist/StudyNotes-Setup.exe`.

The installer recipe includes Start Menu integration, optional desktop and startup shortcuts, and uninstall support. The installer has not yet been compiled or tested on Windows in this release package. Code signing is also pending.

## Development

```text
StudyNotes/
├── Tracker.ps1                # WPF user interface, application state and board management
├── Schedule.ps1               # Pure date and daily-target calculations
├── Test-Schedule.ps1          # 12 calculation checks
├── Launch.vbs                 # Hidden PowerShell launcher
├── Debug.cmd                  # Visible diagnostic launcher
├── StudyNotes.iss             # Inno Setup installer source
├── StudyNotes.ico             # Application icon
├── CHANGELOG.md               # Release history
├── PRIVACY.md                 # Local data handling
├── RELEASE-CHECKLIST.md       # Manual release checks
└── .github/workflows/test.yml # Windows CI syntax and calculation checks
```

Run the calculation tests from the repository root using Windows PowerShell:

```powershell
powershell.exe -NoProfile -File .\Test-Schedule.ps1
```

The included GitHub Actions workflow checks PowerShell syntax and XML well-formedness and runs the scheduling tests on a Windows runner when enabled. It does not test the interactive WPF UI or verify installer behavior.

Run `Debug.cmd` for a visible console if the application fails to launch.

## Data and privacy

Saved boards, appearance, backups, and logs live in `%LOCALAPPDATA%\GateDesktopTracker`. The app does not include analytics, accounts or a network service. Data is not encrypted by StudyNotes. Uninstalling preserves notes. See [PRIVACY.md](PRIVACY.md).

Never upload your local saved boards or diagnostic logs to the repository without checking them for private information.

## Release status

**Release candidate:** Source is included; manual Windows runtime, upgrade, installer and performance testing are still required. No numeric RAM or startup-speed claims have been verified. See [RELEASE-CHECKLIST.md](RELEASE-CHECKLIST.md).

## Feedback

Suggestions for study workflows, new board features, usability and bugs are welcome. For bug reports, include the Windows version, steps to reproduce, expected behavior and actual behavior. Review screenshots and diagnostic logs before sharing.

## License

A public distribution license has not been selected yet. The repository owner should add a license before granting reuse or modification rights.
