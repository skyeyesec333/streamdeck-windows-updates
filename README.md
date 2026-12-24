# Stream Deck Windows Updater (with appropriate levels of panic)

An unserious interface for a completely real Windows Update workflow.

This project puts **Check updates** and **Install updates** buttons on an
Elgato Stream Deck, runs the work through elevated scheduled tasks, and adds
animated GIF popups plus Windows toast notifications. It exists because a
routine update deserves the same emotional stakes as the *Space Force*
moment where a Windows update takes 40+ minutes and leaves the staff very,
very annoyed.

The updater works. The presentation is the silly part.

> **Unofficial fan project.** This repository is not affiliated with,
> endorsed by, or associated with Netflix, *Space Force*, Microsoft, or
> Elgato. The included GIFs are used as a humorous reference; replace them
> with assets you have permission to use if you redistribute or deploy this
> outside your own setup.

## What it does

- **Check Updates** opens a small animated *Space Force*-inspired popup,
  checks Windows Update, then shows a toast with the result.
- **Install Updates** starts the installation, shows a completion GIF when
  it is done, and tells you whether Windows needs a restart.
- The update work runs through two scheduled tasks after one-time setup, so a
  press needs no UAC prompt and leaves no PowerShell window on screen.
- Every run writes a plain-text log, which is useful when the comedy has ended
  and you need to know what actually happened.

## Screens and sounds, minus the drama

| Stream Deck action | Actual work | Result |
| --- | --- | --- |
| Check Updates | Runs `Get-WindowsUpdate` | GIF popup, then a toast listing the update count/status |
| Install Updates | Runs `Install-WindowsUpdate -AcceptAll` | Start toast, completion GIF, then restart status |

No reboot is forced: installation uses `-AutoReboot:$false`.

## Repository guide

- `scripts/Setup-ScheduledTasks.ps1` — one-time setup: installs everything into Program Files and registers the two tasks
- `scripts/Check-WindowsUpdates.ps1` / `scripts/Install-WindowsUpdates.ps1` — the update work, run by the tasks as SYSTEM
- `scripts/Start-UpdateButton.ps1` — what a button press runs, with your normal rights: starts a task, then shows the result
- `scripts/Show-GifPopup.ps1` — displays a compact animated GIF popup on the left of the screen; it fades in and out after three loops
- `gif/` — GIFs displayed by the update scripts (swap these for your own if needed)
- `streamdeck/Run-CheckUpdates.bat` / `streamdeck/Run-InstallUpdates.bat` — what the Stream Deck buttons launch
- `streamdeck/Setup-Elevated.bat` — right-click > Run as administrator to run the setup script

## Setup

1. Clone or copy this repo somewhere on the Windows machine that will run it.
   Keep the folders together.

2. Right-click `streamdeck/Setup-Elevated.bat`, choose **Run as
   administrator**, and approve UAC. This copies the scripts, GIFs and two
   PowerShell modules to `C:\Program Files\StreamDeckWindowsUpdates`, and
   registers `StreamDeck-CheckUpdates` and `StreamDeck-InstallUpdates` in Task
   Scheduler.

3. In the Stream Deck app, add a **System: Open** action to a button
   and point it at `streamdeck/Run-CheckUpdates.bat`. Add a second
   button pointing at `streamdeck/Run-InstallUpdates.bat`.

4. Press each button once to test.

### Upgrading from a version before 24 December 2026

Earlier versions ran with administrator rights from a folder in your user
account, so any program running as you could edit the scripts and gain those
rights. Get the new version and run step 2 again: it replaces the old tasks.
Then delete the old scripts folder (by default
`C:\Users\<you>\StreamDeckScripts`) and check your buttons point at the `.bat`
files from this version.

## How it stays safe

- Everything that runs with full rights lives in Program Files, where only an
  administrator can change it.
- The tasks run as SYSTEM, so they ignore settings from your user account.
- Signed-in users can start the two tasks, but can't edit or delete them.
- Popups and notifications run with your normal rights.
- The two modules are installed at fixed versions, not whatever is newest.

## Requirements and notes

- Install runs use `-AutoReboot:$false`, so a reboot required by the
  updates won't happen automatically — the install toast tells you if
  one is needed.
- Requires Windows PowerShell (not PowerShell 7), a Stream Deck, and admin
  rights for the one-time setup.
- The scripts use the `PSWindowsUpdate` and `BurntToast` PowerShell modules.
- Logs are in `C:\Program Files\StreamDeckWindowsUpdates\logs`. They record
  every run, even if a toast doesn't appear.
- If Stream Deck's Open action does not accept `.bat` files directly, use the
  System: App action and point it at the same file.
- This is a personal automation script, not a substitute for your
  organisation's update policy, endpoint management, or change controls.

## Customising the level of outrage

Replace the files in `gif/` while keeping the existing filenames:

- `space-force-microsoft.gif` for the update-checking popup
- `clapping.gif` for the installation-complete popup

You can also change the toast copy and GIF timing in the PowerShell scripts.
Run `Setup-Elevated.bat` as administrator again after any change.
The actual update behaviour is in `Check-WindowsUpdates.ps1` and
`Install-WindowsUpdates.ps1`; the Stream Deck batch files only trigger the
scheduled tasks.

## License

MIT, see [LICENSE](LICENSE.txt).
