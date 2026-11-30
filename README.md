<p align="center">
  <img src="Extras/owl-icon.png" width="128" alt="Owl icon">
</p>

<h1 align="center">Owl</h1>

<p align="center"><b>Go to sleep. Your Mac keeps working.</b></p>

Owl is a small menu bar app for macOS. It turns every screen black and keeps your Mac awake, so your builds, downloads and AI agents keep running overnight in a dark room.

- **One click** turns every screen black: the Mac's own display and all external monitors.
- **Move the mouse or press any key** and the screens come back.
- **Keep Awake** stops the Mac from going to sleep. It is on when Owl starts.

The owl in your menu bar has open eyes while Keep Awake is on, and closed eyes while it is off.

## Install

### Homebrew

```sh
brew tap roirevach/tap
brew trust roirevach/tap      # newer Homebrew versions ask you to trust a tap first
brew install --cask owl
```

The first time you open Owl, macOS blocks it. See step 4 below.

### Download

1. Download `Owl-x.y.z.zip` from the [latest release](https://github.com/roirevach/owl/releases/latest).
2. Unzip it and move `Owl.app` to your `Applications` folder.
3. Open Owl. macOS blocks it the first time, because Owl is not signed by Apple.
4. Open **System Settings › Privacy & Security**, scroll down, and click **Open Anyway**.

Instead of steps 3 and 4, you can run this once in Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Owl.app
```

Owl needs macOS 12 (Monterey) or later.

## How to use it

| To do this | Do this |
|---|---|
| Black out all screens | Click the owl, or press **⌃⌥⌘B** from any app |
| Bring the screens back | Move the mouse or press any key |
| Turn Keep Awake on or off | Press **⌃⌥⌘A**, or right-click the owl and choose **Keep Awake** |
| Keep the Mac awake for a set time | Right-click the owl › **Activate for Duration** |
| Change settings and shortcuts | Right-click the owl › **Settings…** |

You can also open the menu with ⌥-click or ⌃-click on the owl.

**While the screens are black, the Mac never sleeps**, even if Keep Awake is off. When the screens come back, Keep Awake goes back to how it was.

## Settings

| Tab | What you can set |
|---|---|
| **General** | Start Owl at login. Turn Keep Awake on when Owl starts (on by default). |
| **Activation Duration** | The default duration for Keep Awake (5 minutes to 5 hours, or indefinitely). Add your own durations. |
| **Battery** | Turn Keep Awake off below a battery level, or when Low Power Mode is on. |
| **Advanced** | Let the screens sleep while the Mac stays awake. Turn Keep Awake on when an external display connects. Turn it off when you switch users. Quit Owl when a timer ends. |
| **Shortcuts** | Change the black-out and Keep Awake shortcuts. |

## Questions

**Are my monitors off while the screens are black?**
No. They show black, but they stay on. To let them really turn off, open **Settings › Advanced** and turn on **Allow the display to sleep**. Your monitors then sleep at their normal time, and the Mac stays awake.

**Does Owl change my Mac's sleep settings?**
No. Owl only holds the Mac awake while Keep Awake is on or the screens are black. Your settings in System Settings stay the same.

**Does it work with the lid closed?**
No. A MacBook with its lid closed goes to sleep, unless it runs in clamshell mode with an external display, power and a keyboard.

**Can I use Owl from a script or an AI agent?**
Yes. Use the `owl://` links:

```sh
open "owl:///blackout"              # black out all screens
open "owl:///activate"              # Keep Awake on, for the default duration
open "owl:///activate?minutes=90"   # Keep Awake on for 90 minutes (also seconds= or hours=)
open "owl:///deactivate"            # Keep Awake off
open "owl:///toggle"                # Keep Awake on or off
```

**Can I run Owl and KeepingYouAwake at the same time?**
Yes, they do not conflict. But Owl already does everything KeepingYouAwake does, so you only need one.

## Build it yourself

You need Xcode.

```sh
git clone https://github.com/roirevach/owl.git
cd owl
./build-owl.sh    # makes dist/Owl.app and dist/Owl-<version>.zip
```

Owl is a fork of KeepingYouAwake. Owl's own code is in [`KeepingYouAwake/OWLBlackout/`](KeepingYouAwake/OWLBlackout), and a few small hooks are in `KYAAppController.m`. The Xcode project keeps its original names, so fixes from KeepingYouAwake merge cleanly.

## Credits

Keep Awake is [KeepingYouAwake](https://github.com/newmarcel/KeepingYouAwake) by Marcel Dierkes, used under the MIT License. As KeepingYouAwake asks of forks, Owl has its own name and icon. The original README is in [README-KeepingYouAwake.md](README-KeepingYouAwake.md).

Owl is released under the [MIT License](LICENSE).
