# iPhone IPA Installer

Install a signed iOS app package (`.ipa`) on a physical iPhone from Terminal or Finder. The installer uses Xcode’s `devicectl`, waits if the iPhone is locked, and verifies the installed version and build on the device.

## Requirements

- macOS with Xcode selected as the active developer directory and `devicectl` available.
- `jq` available in Terminal.
- A connected iPhone that trusts this Mac and an IPA signed and provisioned for that device. Enable Developer Mode on the iPhone if the build requires it.

## Terminal

Run these commands from the project directory.

```sh
./iphone-ipa-installer --list
./iphone-ipa-installer --check "/path/to/My App.ipa"
./iphone-ipa-installer "/path/to/My App.ipa"
./iphone-ipa-installer --device UDID "/path/to/My App.ipa"
```

With no `--device`, the installer uses the only connected iPhone. If none are connected, it uses the only known iPhone. Run `--help` for all options.

## Finder

Build the app bundle into an existing directory. The destination app must not already exist.

```sh
./build.sh "$HOME/Applications/iPhone IPA Installer.app"
```

In Finder, right-click an IPA and choose **Open With → iPhone IPA Installer**. Use **Other…** to locate the app if Finder does not list it. Allow the app to control Terminal if macOS asks. Terminal closes the installation window after success and leaves it open if the installation fails.

## Logs

Each run writes diagnostics to `~/Library/Logs/iPhone IPA Installer/`. Installation and validation runs keep a copy of the IPA and its extracted app in that directory. Delete the run directory when you no longer need it.
