# iPhone IPA Installer

Install a signed iOS `.ipa` on a physical iPhone from macOS. Open a development or ad hoc build from Finder, or deploy it with the [`iphone-ipa-installer` CLI](#cli-for-scripts-ci-and-coding-agents).

## Why use iPhone IPA Installer?

macOS’s built-in **iOS App Installer** opens an IPA for local installation on the Mac. An IPA can be correctly signed and provisioned for an iPhone yet show “its integrity could not be verified” on the Mac. The underlying error `0xe8008015` means the installer could not find a provisioning profile valid for that executable on the target device. A development IPA installed locally on an Apple silicon Mac needs a profile that includes that Mac’s provisioning UDID. [Apple’s provisioning guide](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles) · [Local IPA installation on Apple silicon](https://developer.apple.com/documentation/xcode-release-notes/xcode-12_2-release-notes)

Apple’s **Device Hub** and **Apple Configurator** can install exported IPAs on registered iPhones. iPhone IPA Installer uses Xcode’s `devicectl` to offer a direct Finder action and a scriptable CLI. It waits for the phone to be unlocked and asks the phone to confirm the installed bundle ID, version, and build. [Apple’s device installation guide](https://developer.apple.com/documentation/xcode/managing-apps-on-devices)

## Requirements

- macOS 13 or later for the Finder app, with Xcode selected as the active developer directory and `devicectl` available.
- An iPhone that trusts this Mac and an IPA signed and provisioned for that device. Enable Developer Mode if the build requires it.

## Install

Download the DMG or standalone CLI from [GitHub Releases](https://github.com/m1nor/iphone-ipa-installer/releases/latest). Compare `shasum -a 256 FILE` with the corresponding entry in the release’s `SHA256SUMS`.

### Finder

Open `iphone-ipa-installer-macos.dmg`, drag **iPhone IPA Installer** onto **Applications**, and eject the disk image. The release DMG is signed with Developer ID and notarized by Apple.

### Terminal

Install the [standalone `iphone-ipa-installer` CLI](https://github.com/m1nor/iphone-ipa-installer/releases/latest/download/iphone-ipa-installer) in a directory on your `PATH`.

```sh
mkdir -p "$HOME/.local/bin"
install -m 755 iphone-ipa-installer "$HOME/.local/bin/"
```

## Install from source

```sh
git clone https://github.com/m1nor/iphone-ipa-installer.git
cd iphone-ipa-installer
make install
make install-app
```

`make install` places the CLI in `~/.local/bin` and `make install-app` copies the Finder app to `~/Applications`. Add `$HOME/.local/bin` to your shell’s `PATH` if needed. Override `PREFIX` for the CLI or `APPDIR` for the Finder app to use another location.

## Install an IPA on an iPhone

### Finder

Open **iPhone IPA Installer** and click **Open IPA…**, or right-click the IPA in Finder and choose **Open With → iPhone IPA Installer**.

The app selects the only connected iPhone automatically. If none are connected, it can use the only iPhone known to this Mac. If several iPhones are eligible, it opens a device picker. When available, the iPhone from the last successful installation is preselected. Choose the phone and click **Continue**. If the list is empty, connect an iPhone, confirm that it trusts this Mac, and click **Refresh**.

An installation started from Finder closes the app after success. On failure, the window stays open. When you select the IPA inside the app, the result stays visible. **Show Logs** opens the diagnostics folder for the attempt.

### CLI for scripts, CI, and coding agents

To install a signed IPA on a connected iPhone, use `--list` to find the device UDID and pass it explicitly with `--device`.

```sh
iphone-ipa-installer --list
iphone-ipa-installer --device UDID --check "/path/to/My App.ipa"
iphone-ipa-installer --device UDID "/path/to/My App.ipa"
```

`--check` checks the IPA and device selection without installing. The install command exits with status `0` after the iPhone reports the expected bundle ID, version, and build. The `Results:` line gives the run directory, which contains `installed-app.json` with the device’s response after a successful install.

Without `--device`, the CLI selects the only connected iPhone or, if none are connected, the only known iPhone. When several devices are eligible, use the UDID from `--list`. Run `--help` for all options.

Diagnostics go to `~/Library/Logs/iPhone IPA Installer/`. Each installation or validation keeps a copy of the IPA and its extracted app there.

## Build

Run `make check` to build and verify the Finder app or `make package` to create the release DMG, standalone CLI, and checksums in `dist/`. GitHub Actions runs the package and installation checks on macOS. Published DMGs are signed and notarized before they are uploaded to GitHub Releases.
