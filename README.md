# Owl

**Go to sleep. Your Mac keeps working.**

Owl is a small macOS menu bar app for people who leave their Mac running overnight (builds, downloads, AI agents) and want the screens dark while they sleep.

- **Click the owl** and every screen goes black: the Mac's own display and every external monitor. The Mac stays awake.
- **Move the mouse or press any key** and the screens come back.
- **Keep Awake** stops your Mac from sleeping, for as long as you want or for a set time. It is on by default.

The owl's eyes are open while Keep Awake is on, and closed while it is off.

## Install

**Download:** get `Owl-x.y.z.zip` from [Releases](https://github.com/roirevach/owl/releases/latest), unzip, and move `Owl.app` to `/Applications`.

**Homebrew:**

```sh
brew install --cask roirevach/tap/owl
```

Owl is not signed by Apple. The first time you open a downloaded copy, macOS blocks it. Open **System Settings › Privacy & Security** and click **Open Anyway**. Or run:

```sh
xattr -dr com.apple.quarantine /Applications/Owl.app
```

Requires macOS 12 or later.

## Use

| Action | What it does |
|---|---|
| Click the owl | Black out all screens |
| Right-click (or ⌥/⌃-click) the owl | Menu: Keep Awake on/off, Keep Awake for a set time, Settings, Quit |
| ⌃⌥⌘B | Black out all screens, from any app |
| ⌃⌥⌘A | Keep Awake on/off, from any app |

Change both shortcuts in **Settings › Shortcuts**.

While the screens are black, Owl keeps the Mac awake even if Keep Awake is off. Once the screens come back, Keep Awake returns to the state it was in.

## Keep Awake settings

Keep Awake is [KeepingYouAwake](https://github.com/newmarcel/KeepingYouAwake), so it has all of KeepingYouAwake's settings:

- Durations from 5 minutes to 5 hours, your own durations, and a default
- Start at login, and activate on launch (on by default in Owl)
- Turn off below a battery level, or when Low Power Mode is on
- Allow the display to sleep while the Mac stays awake
- Turn on when an external display connects
- Turn off when you switch users, quit when the timer ends, and get a notification when it ends

## Automation

```sh
open owl:///blackout              # black out all screens
open owl:///activate              # Keep Awake on, for the default duration
open owl:///activate?minutes=90   # Keep Awake on for 90 minutes (also seconds= / hours=)
open owl:///deactivate            # Keep Awake off
open owl:///toggle                # Keep Awake on/off
```

## Build

You need Xcode.

```sh
./build-owl.sh   # → dist/Owl.app and dist/Owl-<version>.zip
```

The Owl code lives in `KeepingYouAwake/OWLBlackout/`, plus a few hooks in `KYAAppController.m`. Everything else is KeepingYouAwake. The Xcode project keeps its original names so upstream fixes merge cleanly.

## Credits

Owl is a fork of [KeepingYouAwake](https://github.com/newmarcel/KeepingYouAwake) by Marcel Dierkes and its contributors, used under the MIT License. Owl uses its own name and icon, as KeepingYouAwake asks of forks. The original README is in [README-KeepingYouAwake.md](README-KeepingYouAwake.md).

MIT License. See [LICENSE](LICENSE).
