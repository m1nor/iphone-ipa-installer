#!/bin/bash
set -euo pipefail

[ "$#" -eq 1 ] && [[ "$1" == *.app ]] || {
    printf 'Usage: %s PATH.app\n' "$0" >&2
    exit 64
}
target=$1
[ ! -e "$target" ] && [ ! -L "$target" ] || {
    printf 'Path already exists: %s\n' "$target" >&2
    exit 1
}
source_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
stage=$(mktemp -d "$(dirname "$target")/.iphone-ipa-installer-XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/$(basename "$target")"
/bin/mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
plist="$app/Contents/Info.plist"
/bin/cp "$source_dir/Info.plist" "$plist"
/bin/cp "$source_dir/iphone-ipa-installer" "$source_dir/assets/AppIcon.icns" "$app/Contents/Resources/"
/usr/bin/plutil -insert CFBundleShortVersionString -string "${VERSION:-0.1.4}" "$plist"
/usr/bin/plutil -insert CFBundleVersion -string "${VERSION:-0.1.4}" "$plist"
sdk=$(/usr/bin/xcrun --sdk macosx --show-sdk-path)
for arch in arm64 x86_64; do
    /usr/bin/xcrun swiftc -parse-as-library -O -module-cache-path "$stage/module-cache" -sdk "$sdk" -target "$arch-apple-macos13.0" \
        "$source_dir/InstallerApp.swift" -o "$stage/Installer-$arch"
done
/usr/bin/lipo -create "$stage/Installer-arm64" "$stage/Installer-x86_64" -output "$app/Contents/MacOS/Installer"
/usr/bin/codesign --force --sign - "$app"
/usr/bin/codesign --verify --deep --strict "$app"
/bin/mv "$app" "$target"
