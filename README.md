<p align="center"><img src="docs/icon.png" width="128" height="128" alt="Clamcup icon"></p>

<h1 align="center">Clamcup</h1>

<p align="center">Keeps your Mac awake on power or on battery, even with the lid closed.</p>

<p align="center"><a href="README.ru.md">По-русски</a></p>

<p align="center">
  <img src="docs/screenshots/panel-awake-en-light.png" width="300" alt="Clamcup panel: staying awake on power">
  <img src="docs/screenshots/panel-setup-en-dark.png" width="300" alt="Clamcup panel: helper not installed yet">
</p>

## What it does

A MacBook goes to sleep when you close the lid, unless it runs in clamshell mode with an external display. Clamcup gives you two switches — for power and for battery:

- **Stay awake on power** (on by default): while plugged in, the Mac doesn't sleep, lid open or closed. Unplug it, and normal sleep comes back right away; if the lid was already closed, the Mac goes to sleep within a few seconds.
- **Stay awake on battery** (off by default): keeps the Mac awake on battery too, lid open or closed.
- Helper stopped or uninstalled: normal sleep comes back.

The menu bar icon shows the state: a steaming cup while sleep is off, an empty cup otherwise.

## Install

Requires macOS 14 Sonoma or later, Apple silicon or Intel.

1. Download `Clamcup-<version>.dmg` from [Releases](https://github.com/snaiperlfc/Clamcup/releases).
2. Open it and drag Clamcup to Applications.
3. Open Clamcup. The release isn't signed with an Apple Developer ID, so macOS blocks the first launch:
   - macOS 15 and later: open System Settings → Privacy & Security, scroll down and click **Open Anyway**.
   - macOS 14: right-click the app in Finder and choose **Open**.

   Or remove the quarantine flag in Terminal: `xattr -dr com.apple.quarantine /Applications/Clamcup.app`
4. Click the cup in the menu bar, then **Install Helper…** and enter your administrator password.

Check the SHA-256 of the DMG against the `.sha256` file next to it in the release if you want to be sure it's the same file.

## How it works

Only root can turn off lid sleep, so Clamcup has two parts:

- **The app** in the menu bar. It has no root rights. It writes the mode (`auto`, `always`, `battery` or `off`) to a file and shows the current state.
- **The helper**, a launchd daemon running as root. It watches the power source through IOKit and the mode file through kqueue, and switches `pmset disablesleep`. Every 60 seconds it re-checks, in case something else changed the setting.

The helper accepts only `off`, `battery` and `always` from the mode file and treats anything else as `auto` (stay awake on power only), so a broken file neither crashes the helper nor turns off sleep on battery.

Files the helper installs:

| Path | What |
|---|---|
| `/Library/PrivilegedHelperTools/io.github.snaiperlfc.Clamcup.helper` | helper binary |
| `/Library/LaunchDaemons/io.github.snaiperlfc.Clamcup.helper.plist` | launchd job |
| `/Library/Application Support/Clamcup/` | mode file, installed version, PID |
| `/var/log/clamcup.log` | log: each sleep switch and mode change |

## Security

The helper runs as root. Here is what it trusts:

- It reads one file, the mode file, and accepts only `off`, `battery` and `always` from it. Anything else means `auto`.
- Its binary, launchd job and folder belong to root. The installer refuses to write into the folder if it isn't a root-owned directory. If something other than a plain file sits in place of the mode file, the installer removes it instead of following it.
- Releases aren't signed with an Apple Developer ID. The installer runs from the app in Applications, and your user account can change that app. Software already running under your account could swap the helper before you enter the administrator password. Only a Developer ID signature closes this.

## Be careful

While sleep is turned off for the current power source, the Mac keeps running with the lid closed. Don't leave **Stay awake on battery** on (or leave the charger plugged in) when putting the Mac in a bag: it won't sleep and will get warm and drain the battery.

## Uninstall

In the panel, click **⋯ → Uninstall Helper…**, then move the app to the Trash. Without the app:

```bash
sudo /Applications/Clamcup.app/Contents/Resources/uninstall-helper.sh
```

## Why not the Mac App Store

App Store apps run in a sandbox and can't get root rights. Turning off lid sleep needs root.

## Build from source

You need Xcode 16 or later.

```bash
swift test                    # policy tests
swift build && Tests/helper-live-test.sh   # runs the helper without root in dry-run mode
scripts/bundle.sh             # build/Clamcup.app, universal, ad-hoc signed
scripts/dmg.sh                # build/Clamcup-<version>.dmg
```

`scripts/make-icon.sh` redraws the icon from `scripts/make-icon.swift`.

To release: update `VERSION` and `CHANGELOG.md`, then push a `vX.Y.Z` tag. GitHub Actions runs the tests, builds the DMG and publishes the release.

The helper has its own version in `HELPER_VERSION`. The app asks to update the helper, and so asks for the administrator password, only when that version differs from the installed one. If you change `Sources/ClamcupHelper`, `Sources/ClamcupCore`, `Resources/install-helper.sh`, `Package.swift` or `scripts/bundle.sh`, set `HELPER_VERSION` to the same value as `VERSION`. `scripts/check-helper-version.sh` fails CI if you forget, or if the new value differs from `VERSION` or is lower than the previous one.

## License

[MIT](LICENSE)
