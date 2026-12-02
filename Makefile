PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
APPDIR ?= $(HOME)/Applications
VERSION ?= 0.1.5

APP := iPhone IPA Installer.app
DMG := iphone-ipa-installer-macos.dmg
BUILD_APP := build/$(APP)

.PHONY: all build check install install-app package clean

all: build

build:
	mkdir -p build
	rm -rf "$(BUILD_APP)"
	VERSION="$(VERSION)" ./build.sh "$(BUILD_APP)"

check: build
	/bin/bash -n build.sh
	/bin/bash -n iphone-ipa-installer
	./iphone-ipa-installer --help
	/usr/bin/cmp iphone-ipa-installer "$(BUILD_APP)/Contents/Resources/iphone-ipa-installer"
	/usr/bin/cmp assets/AppIcon.icns "$(BUILD_APP)/Contents/Resources/AppIcon.icns"
	test "$$(/usr/bin/plutil -extract CFBundleIconFile raw -o - "$(BUILD_APP)/Contents/Info.plist")" = AppIcon.icns
	/usr/bin/codesign --verify --deep --strict "$(BUILD_APP)"

install:
	/usr/bin/install -d "$(DESTDIR)$(BINDIR)"
	/usr/bin/install -m 755 iphone-ipa-installer "$(DESTDIR)$(BINDIR)/iphone-ipa-installer"

install-app: build
	/usr/bin/install -d "$(DESTDIR)$(APPDIR)"
	test ! -e "$(DESTDIR)$(APPDIR)/$(APP)" && test ! -L "$(DESTDIR)$(APPDIR)/$(APP)" || { printf '%s\n' 'The app already exists. Move it out of the installation directory before reinstalling.' >&2; exit 1; }
	/usr/bin/ditto "$(BUILD_APP)" "$(DESTDIR)$(APPDIR)/$(APP)"
	/usr/bin/codesign --verify --deep --strict "$(DESTDIR)$(APPDIR)/$(APP)"

package: check
	rm -rf build/dmg
	mkdir -p dist build/dmg
	/usr/bin/ditto "$(BUILD_APP)" "build/dmg/$(APP)"
	ln -s /Applications build/dmg/Applications
	/usr/bin/hdiutil create -ov -volname "iPhone IPA Installer" -srcfolder build/dmg -fs HFS+ -format UDZO "dist/$(DMG)"
	/usr/bin/install -m 755 iphone-ipa-installer dist/iphone-ipa-installer
	cd dist && /usr/bin/shasum -a 256 "$(DMG)" iphone-ipa-installer > SHA256SUMS

clean:
	rm -rf build dist
