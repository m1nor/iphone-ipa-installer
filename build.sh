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
/usr/bin/osacompile -o "$app" "$source_dir/finder.applescript"
/bin/cp "$source_dir/iphone-ipa-installer" "$app/Contents/Resources/"
/bin/cp "$source_dir/assets/AppIcon.icns" "$app/Contents/Resources/"
plist="$app/Contents/Info.plist"
/usr/bin/plutil -remove CFBundleIconName "$plist" 2>/dev/null || true
/usr/bin/plutil -replace CFBundleIconFile -string AppIcon.icns "$plist" 2>/dev/null ||
    /usr/bin/plutil -insert CFBundleIconFile -string AppIcon.icns "$plist"
/usr/bin/plutil -replace CFBundleIdentifier -string com.m1nor.iphone-ipa-installer "$plist" 2>/dev/null ||
    /usr/bin/plutil -insert CFBundleIdentifier -string com.m1nor.iphone-ipa-installer "$plist"
/usr/bin/plutil -replace CFBundleShortVersionString -string "${VERSION:-0.1.2}" "$plist" 2>/dev/null ||
    /usr/bin/plutil -insert CFBundleShortVersionString -string "${VERSION:-0.1.2}" "$plist"
/usr/bin/plutil -replace CFBundleVersion -string "${VERSION:-0.1.2}" "$plist" 2>/dev/null ||
    /usr/bin/plutil -insert CFBundleVersion -string "${VERSION:-0.1.2}" "$plist"
/usr/bin/plutil -replace NSAppleEventsUsageDescription -string 'Open Terminal to install the selected IPA on an iPhone.' "$plist"
/usr/bin/plutil -replace CFBundleDocumentTypes -json '[{"CFBundleTypeName":"iOS App Package","CFBundleTypeRole":"Viewer","LSHandlerRank":"Alternate","CFBundleTypeExtensions":["ipa"],"LSItemContentTypes":["com.apple.itunes.ipa"]}]' "$plist"
/usr/bin/codesign --force --sign - "$app"
/usr/bin/codesign --verify --deep --strict "$app"
/bin/mv "$app" "$target"
