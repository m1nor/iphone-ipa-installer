# iPhone IPA Installer

Install a signed iOS app package (`.ipa`) on a physical iPhone from Terminal or Finder. The installer uses Xcode’s `devicectl`, waits for a locked iPhone to be unlocked, and verifies the installed version and build on the device.

## Requirements

- macOS with Xcode selected as the active developer directory and `devicectl` available.
- `jq` available in Terminal.
- An iPhone that trusts this Mac and an IPA signed and provisioned for that device. Enable Developer Mode if the build requires it.

## Install

Download the DMG or standalone CLI from [GitHub Releases](https://github.com/m1nor/iphone-ipa-installer/releases/latest). Compare `shasum -a 256 FILE` with the corresponding entry in the release’s `SHA256SUMS`.

### Finder

Open `iphone-ipa-installer-macos.dmg`, drag **iPhone IPA Installer** onto **Applications**, and eject the disk image. The app is ad hoc signed. If Gatekeeper blocks the downloaded copy, build it locally using the source instructions below.

### Terminal

Install the downloaded `iphone-ipa-installer` file into a directory on your `PATH`.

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

## Usage

```sh
iphone-ipa-installer --list
iphone-ipa-installer --check "/path/to/My App.ipa"
iphone-ipa-installer "/path/to/My App.ipa"
iphone-ipa-installer --device UDID "/path/to/My App.ipa"
```

With no `--device`, the installer uses the only connected iPhone. If none are connected, it uses the only known iPhone. Run `--help` for all options.

In Finder, right-click an IPA and choose **Open With → iPhone IPA Installer**. Use **Other…** to locate the app if needed. Allow the app to control Terminal if macOS asks. Terminal closes the installation window after success and leaves it open if the installation fails.

Diagnostics go to `~/Library/Logs/iPhone IPA Installer/`. Each installation or validation keeps a copy of the IPA and its extracted app there.

## Build

Run `make check` to build and verify the Finder app or `make package` to create the release DMG, standalone CLI, and checksums in `dist/`. GitHub Actions runs the package and installation checks on macOS and publishes releases from tags in the form `vMAJOR.MINOR.PATCH`.
