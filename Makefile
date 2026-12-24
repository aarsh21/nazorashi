BLOOD ?= $(if $(wildcard $(HOME)/.blood/bin/blood),$(HOME)/.blood/bin/blood,blood)
export BLOOD_CPU ?= generic
PREFIX ?= $(HOME)/.local
APP_ID := io.github.nazorashi.Nazorashi
APP_DIR := $(DESTDIR)$(PREFIX)/lib/nazorashi
BIN_DIR := $(DESTDIR)$(PREFIX)/bin
DESKTOP_DIR := $(DESTDIR)$(PREFIX)/share/applications
ICON_DIR := $(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps
LICENSE_DIR := $(DESTDIR)$(PREFIX)/share/licenses/nazorashi
NOTICES := $(wildcard packaging/notices/*)
ARCHIVE := nazorashi-linux-$(shell uname -m)
ART_FILES := build/art/cartridge.png build/art/disc.png build/art/lens.png
PROGRAMS := build/nazorashi-engine build/nazorashi-catalog build/nazorashi-transfer build/nazorashi
COMMANDS := $(notdir $(PROGRAMS))
PACKAGES := catalog engine gui
TRANSFER_BLOOD := cd transfer && BLOOD_TOOLCHAIN=0.0.19 "$(BLOOD)"
.PHONY: all check test smoke wine-test installer-test wine-fixture install install-files uninstall clean package FORCE
.NOTPARALLEL:
all: $(PROGRAMS)

ifneq ($(wildcard gui/package.blood),)
build:
	mkdir -p $@

build/nazorashi-engine: FORCE | build
	cd engine && "$(BLOOD)" build -o ../$@

build/nazorashi-catalog: FORCE | build
	cd catalog && "$(BLOOD)" build -o ../$@

.PHONY: transfer-deps
transfer-deps:
	$(TRANSFER_BLOOD) pkg fetch

build/nazorashi-transfer: FORCE transfer-deps | build
	$(TRANSFER_BLOOD) build transfer.main -o ../$@

build/loopback: FORCE transfer-deps | build
	$(TRANSFER_BLOOD) build loopback.main -o ../$@

build/art/%.png: assets/%.png | build
	install -Dm644 $< $@

build/nazorashi: FORCE $(ART_FILES) | build
	cd gui && "$(BLOOD)" build -o ../$@
endif

check: transfer-deps
	@set -e; for pkg in $(PACKAGES); do (cd "$$pkg" && "$(BLOOD)" check && "$(BLOOD)" lint); done
	$(TRANSFER_BLOOD) check transfer.main
	$(TRANSFER_BLOOD) check loopback.main
	desktop-file-validate packaging/$(APP_ID).desktop

test:
	@set -e; for pkg in $(PACKAGES); do (cd "$$pkg" && "$(BLOOD)" test); done

smoke: all
	sh tests/catalog.sh
	sh tests/storage.sh
	sh tests/install-checks.sh
	sh tests/install-result.sh
	sh tests/smoke.sh
	sh tests/launch.sh
	sh tests/uninstall.sh
	sh tests/library.sh
	sh tests/discovery.sh
	sh tests/wide-discovery.sh
	sh tests/source-layouts.sh
	sh tests/runtime.sh
	sh tests/runner-choice.sh
	sh tests/runner-install.sh
	sh tests/maintenance.sh
	sh tests/cross-move.sh
	sh tests/stop.sh
	sh tests/steam-play.sh
	sh tests/direct.sh
	BLOOD="$(BLOOD)" sh tests/updates.sh

.PHONY: transfer-test
transfer-test: build/nazorashi-transfer build/loopback
	sh tests/transfer.sh

wine-fixture:
	BLOOD="$(BLOOD)" sh tests/build-fixture.sh

wine-test: all wine-fixture
	xvfb-run -a -s "-screen 0 1440x960x24" sh tests/wine.sh

installer-test: all wine-fixture
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/installer-window.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/match.sh wine

install: all install-files
install-files:
	@for cmd in $(COMMANDS); do \
		dst="$(BIN_DIR)/$$cmd"; \
		if test -e "$$dst" || test -L "$$dst"; then \
			test "$$(readlink "$$dst")" = "../lib/nazorashi/$$cmd" || { echo "Another program already uses $$dst" >&2; exit 1; }; \
		fi; \
	done
	install -d "$(LICENSE_DIR)" "$(APP_DIR)/art" "$(BIN_DIR)" "$(DESKTOP_DIR)" "$(ICON_DIR)"
	install -m644 $(NOTICES) "$(LICENSE_DIR)/"
	install -m644 $(ART_FILES) "$(APP_DIR)/art/"
	install -m755 $(PROGRAMS) "$(APP_DIR)/"
	set -e; for cmd in $(COMMANDS); do ln -sfn "../lib/nazorashi/$$cmd" "$(BIN_DIR)/$$cmd"; done
	install -m644 assets/icon.svg "$(ICON_DIR)/$(APP_ID).svg"
	sed 's|^Exec=nazorashi$$|Exec="$(PREFIX)/bin/nazorashi"|' packaging/$(APP_ID).desktop > "$(DESKTOP_DIR)/$(APP_ID).desktop"

uninstall:
	for cmd in $(COMMANDS); do \
		dst="$(BIN_DIR)/$$cmd"; \
		if test "$$(readlink "$$dst")" = "../lib/nazorashi/$$cmd"; then rm -f "$$dst"; fi; \
	done
	rm -f $(foreach file,$(notdir $(NOTICES)),"$(LICENSE_DIR)/$(file)")
	rm -f "$(DESKTOP_DIR)/$(APP_ID).desktop" "$(ICON_DIR)/$(APP_ID).svg"
	rm -f $(foreach file,$(notdir $(PROGRAMS)),"$(APP_DIR)/$(file)")
	rm -f $(foreach file,$(notdir $(ART_FILES)),"$(APP_DIR)/art/$(file)")
	-rmdir "$(APP_DIR)/art" "$(APP_DIR)" "$(LICENSE_DIR)"

package: all
	mkdir -p dist
	tar -czf "dist/$(ARCHIVE).tar.gz" --transform="s,^,$(ARCHIVE)/," $(PROGRAMS) assets/icon.svg packaging/$(APP_ID).desktop $(NOTICES) $(ART_FILES) docs/light-library.png docs/dark-library.png README.md Makefile
	cd dist && sha256sum "$(ARCHIVE).tar.gz" > "$(ARCHIVE).tar.gz.sha256"
	version=$$(build/nazorashi-engine update-version) && \
		test "$$version" = "$$(sed -n 's/^pkgver=//p' packaging/PKGBUILD.in)" && \
		test "$$version-1" = "$$(sed -n 's/^Version: //p' packaging/debian.control)" && \
		sed -e "s/@VERSION@/$$version/g" -e "s/@SHA256@/$$(cut -d ' ' -f 1 dist/$(ARCHIVE).tar.gz.sha256)/g" packaging/install.sh.in > dist/install.sh
	chmod +x dist/install.sh
	cd dist && sha256sum install.sh > install.sh.sha256

clean:
	rm -rf build dist

export WGPU_NATIVE
.PHONY: desk
desk: build/nazorashi-engine build/nazorashi-catalog
	cd desk && BLOOD_TOOLCHAIN=0.0.22 BLOOD_CC="$(CURDIR)/desk/wgpu-cc" "$(BLOOD)" build desk.main -o ../build/nazorashi-desk

.PHONY: window-test
window-test: all
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/window.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/game-actions.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/stop-window.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/match.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/match.sh bare
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/discover.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/downloads-window.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/steam.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/desktop-features.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/discovery-window.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/updates-window.sh
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/settings-window.sh

.PHONY: download-test
download-test: all wine-fixture build/loopback
	xvfb-run -a -s "-screen 0 1440x960x24" dbus-run-session -- sh tests/discover.sh download

.PHONY: wayland-test
wayland-test: all
	WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 dbus-run-session -- cage -- sh tests/wayland.sh

.PHONY: arch-package
arch-package: package
	mkdir -p build/arch
	cp "dist/$(ARCHIVE).tar.gz" build/arch/
	sed -e "s/@ARCH@/$$(uname -m)/g" -e "s/@SHA256@/$$(cut -d ' ' -f 1 dist/$(ARCHIVE).tar.gz.sha256)/g" packaging/PKGBUILD.in > build/arch/PKGBUILD
	cd build/arch && PKGDEST="$(CURDIR)/dist" makepkg --cleanbuild --force --clean --noconfirm
	cd dist && for file in nazorashi-*-$(shell uname -m).pkg.tar.zst; do sha256sum "$$file" > "$$file.sha256"; done

.PHONY: deb-package
deb-package: all
	sh packaging/debian.sh
