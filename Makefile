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
IN_SOURCE := $(wildcard desk/workspace.blood)
FONT_FILES := $(if $(IN_SOURCE),$(patsubst assets/%,build/%,$(wildcard assets/fonts/*)),$(wildcard build/fonts/*))
PICTURE_FILES := $(if $(IN_SOURCE),$(patsubst assets/%,build/%,$(wildcard assets/pictures/*)),$(wildcard build/pictures/*))
LIBRARY := build/libwgpu_native.so
UPDATER_FILES := build/art/cartridge.png build/art/disc.png build/art/lens.png
WGPU_VERSION := v29.0.1.1
WGPU_SHA256_x86_64 := 95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
WGPU_SHA256_aarch64 := 015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a
WGPU_ARCH := $(shell uname -m)
WGPU_FOLDER := build/wgpu-$(WGPU_VERSION)
WGPU_FETCHED := $(if $(WGPU_NATIVE),,$(WGPU_FOLDER)/lib/libwgpu_native.so)
WGPU_NATIVE := $(or $(WGPU_NATIVE),$(CURDIR)/$(WGPU_FOLDER))
export WGPU_NATIVE
WAYLAND_INPUT := $(CURDIR)/build/wayland
export WAYLAND_INPUT
TEXT_INPUT_XML = $(shell pkg-config --variable=pkgdatadir wayland-protocols)/unstable/text-input/text-input-unstable-v3.xml
TEXT_INPUT := $(WAYLAND_INPUT)/third_party/text-input-unstable-v3
TEXT_INPUT_FILES := $(TEXT_INPUT)-client-protocol.h $(TEXT_INPUT)-protocol.c
PROGRAMS := build/nazorashi-engine build/nazorashi-catalog build/nazorashi-transfer build/nazorashi
COMMANDS := $(notdir $(PROGRAMS))
PACKAGES := catalog engine
DESK_BLOOD := cd desk && BLOOD_TOOLCHAIN=0.0.22 BLOOD_CC="$(CURDIR)/desk/wgpu-cc" "$(BLOOD)"
TRANSFER_BLOOD := cd transfer && BLOOD_TOOLCHAIN=0.0.19 "$(BLOOD)"
.PHONY: all check test smoke wine-test wine-fixture install install-files uninstall clean package FORCE
.NOTPARALLEL:
all: $(PROGRAMS) $(LIBRARY) $(FONT_FILES) $(PICTURE_FILES)

ifneq ($(IN_SOURCE),)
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

$(WGPU_FOLDER)/lib/libwgpu_native.so: | build
	test -n "$(WGPU_SHA256_$(WGPU_ARCH))" || { echo "Set WGPU_NATIVE to a wgpu-native $(WGPU_VERSION) build for $(WGPU_ARCH)" >&2; exit 1; }
	curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 -o build/wgpu.zip "https://github.com/gfx-rs/wgpu-native/releases/download/$(WGPU_VERSION)/wgpu-linux-$(WGPU_ARCH)-release.zip"
	echo "$(WGPU_SHA256_$(WGPU_ARCH))  build/wgpu.zip" | sha256sum -c -
	mkdir -p "$(WGPU_FOLDER)"
	bsdtar -xmf build/wgpu.zip -C "$(WGPU_FOLDER)"
	rm build/wgpu.zip

$(LIBRARY): FORCE $(WGPU_FETCHED) | build
	install -m644 "$(WGPU_NATIVE)/lib/libwgpu_native.so" $@

build/fonts/%: assets/fonts/%
	install -Dm644 $< $@

build/pictures/%: assets/pictures/%
	install -Dm644 $< $@

$(TEXT_INPUT)-client-protocol.h:
	mkdir -p $(@D)
	wayland-scanner client-header "$(TEXT_INPUT_XML)" $@

$(TEXT_INPUT)-protocol.c:
	mkdir -p $(@D)
	wayland-scanner private-code "$(TEXT_INPUT_XML)" $@

build/nazorashi: FORCE $(TEXT_INPUT_FILES) $(LIBRARY) $(FONT_FILES) $(PICTURE_FILES) | build
	$(DESK_BLOOD) build desk.main -o ../$@
endif

$(UPDATER_FILES):
	mkdir -p $(@D)
	echo 'Nazorashi 0.2.1 looks for this file before it updates.' > $@

build/rules: FORCE | build
	cd tests/rules && "$(BLOOD)" build -o ../../$@

check: transfer-deps $(WGPU_FETCHED) $(TEXT_INPUT_FILES) build/rules
	build/rules .
	@set -e; for pkg in $(PACKAGES) tests/rules packaging/sign; do (cd "$$pkg" && "$(BLOOD)" check && "$(BLOOD)" lint); done
	$(DESK_BLOOD) check app
	$(DESK_BLOOD) lint app
	$(TRANSFER_BLOOD) check transfer.main
	$(TRANSFER_BLOOD) check loopback.main
	desktop-file-validate packaging/$(APP_ID).desktop

test: $(WGPU_FETCHED) $(TEXT_INPUT_FILES)
	@set -e; for pkg in $(PACKAGES) tests/rules; do (cd "$$pkg" && "$(BLOOD)" test); done
	export WGPU_RUN_PATH="$(WGPU_NATIVE)/lib" && $(DESK_BLOOD) test app

smoke: all
	sh tests/catalog.sh
	sh tests/storage.sh
	sh tests/install-checks.sh
	printf '%s\n' tests/install-result.sh tests/stop.sh tests/steam-play.sh tests/heroic-play.sh | xargs -n1 -P4 sh
	sh tests/smoke.sh
	sh tests/launch.sh
	sh tests/uninstall.sh
	sh tests/library.sh
	sh tests/discovery.sh
	sh tests/wide-discovery.sh
	sh tests/source-layouts.sh
	sh tests/runtime.sh
	sh tests/runner-choice.sh
	BLOOD="$(BLOOD)" sh tests/runner-install.sh
	sh tests/maintenance.sh
	sh tests/cross-move.sh
	sh tests/direct.sh
	BLOOD="$(BLOOD)" sh tests/updates.sh

.PHONY: transfer-test
transfer-test: build/nazorashi-transfer build/loopback
	sh tests/transfer.sh

wine-fixture:
	BLOOD="$(BLOOD)" sh tests/build-fixture.sh

wine-test: all wine-fixture
	xvfb-run -a -s "-screen 0 1440x960x24" sh tests/wine.sh

.PHONY: fitgirl-fixture
fitgirl-fixture: all wine-fixture build/loopback
	sh tests/fitgirl-fixture/prepare.sh

install: all install-files
install-files:
	@for cmd in $(COMMANDS); do \
		dst="$(BIN_DIR)/$$cmd"; \
		if test -e "$$dst" || test -L "$$dst"; then \
			test "$$(readlink "$$dst")" = "../lib/nazorashi/$$cmd" || { echo "Another program already uses $$dst" >&2; exit 1; }; \
		fi; \
	done
	install -d "$(LICENSE_DIR)" "$(APP_DIR)" "$(BIN_DIR)" "$(DESKTOP_DIR)" "$(ICON_DIR)"
	install -m644 $(NOTICES) "$(LICENSE_DIR)/"
	install -m644 LICENSE "$(LICENSE_DIR)/NAZORASHI-LICENSE"
	rm -rf "$(APP_DIR)/art" "$(APP_DIR)/fonts" "$(APP_DIR)/pictures"
	$(if $(FONT_FILES),install -Dm644 -t "$(APP_DIR)/fonts" $(FONT_FILES))
	$(if $(PICTURE_FILES),install -Dm644 -t "$(APP_DIR)/pictures" $(PICTURE_FILES))
	install -m644 $(LIBRARY) "$(APP_DIR)/"
	install -m755 $(PROGRAMS) "$(APP_DIR)/"
	set -e; for cmd in $(COMMANDS); do ln -sfn "../lib/nazorashi/$$cmd" "$(BIN_DIR)/$$cmd"; done
	install -m644 assets/icon.svg "$(ICON_DIR)/$(APP_ID).svg"
	sed 's|^Exec=nazorashi$$|Exec="$(PREFIX)/bin/nazorashi"|' packaging/$(APP_ID).desktop > "$(DESKTOP_DIR)/$(APP_ID).desktop"

uninstall:
	for cmd in $(COMMANDS); do \
		dst="$(BIN_DIR)/$$cmd"; \
		if test "$$(readlink "$$dst")" = "../lib/nazorashi/$$cmd"; then rm -f "$$dst"; fi; \
	done
	rm -f $(foreach file,$(notdir $(NOTICES)) NAZORASHI-LICENSE,"$(LICENSE_DIR)/$(file)")
	rm -f "$(DESKTOP_DIR)/$(APP_ID).desktop" "$(ICON_DIR)/$(APP_ID).svg"
	rm -f $(foreach file,$(notdir $(PROGRAMS) $(LIBRARY)),"$(APP_DIR)/$(file)")
	rm -rf "$(APP_DIR)/art" "$(APP_DIR)/fonts" "$(APP_DIR)/pictures"
	-rmdir "$(APP_DIR)" "$(LICENSE_DIR)"

package: all $(UPDATER_FILES)
	mkdir -p dist
	tar -czf "dist/$(ARCHIVE).tar.gz" --transform="s,^,$(ARCHIVE)/," $(LIBRARY) $(PROGRAMS) $(FONT_FILES) $(PICTURE_FILES) $(UPDATER_FILES) assets/icon.svg packaging/$(APP_ID).desktop $(NOTICES) docs/light-library.png docs/dark-library.png README.md LICENSE Makefile
	cd dist && sha256sum "$(ARCHIVE).tar.gz" > "$(ARCHIVE).tar.gz.sha256"
	version=$$(build/nazorashi-engine update-version) && \
		test "$$version" = "$$(sed -n 's/^pkgver=//p' packaging/PKGBUILD.in)" && \
		test "$$version-1" = "$$(sed -n 's/^Version: //p' packaging/debian.control)" && \
		sed -e "s/@VERSION@/$$version/g" -e "s/@SHA256@/$$(cut -d ' ' -f 1 dist/$(ARCHIVE).tar.gz.sha256)/g" packaging/install.sh.in > dist/install.sh
	chmod +x dist/install.sh
	cd dist && sha256sum install.sh > install.sh.sha256

clean:
	rm -rf build dist

.PHONY: window-test
window-test:
	sh tests/window.sh

build/sign: FORCE | build
	cd packaging/sign && "$(BLOOD)" build -o ../../$@

.PHONY: sign
sign: build/sign
	version=$$(build/nazorashi-engine update-version) && \
		build/sign archive "dist/$(ARCHIVE).tar.gz" "$$version" && \
		build/nazorashi-engine update-signed "dist/$(ARCHIVE).tar.gz" "$$version"

.PHONY: arch-package
arch-package: package
	mkdir -p build/arch
	cp "dist/$(ARCHIVE).tar.gz" build/arch/
	sed -e "s/@ARCH@/$$(uname -m)/g" -e "s/@SHA256@/$$(cut -d ' ' -f 1 dist/$(ARCHIVE).tar.gz.sha256)/g" packaging/PKGBUILD.in > build/arch/PKGBUILD
	cd build/arch && PKGDEST="$(CURDIR)/dist" makepkg --cleanbuild --force --clean --noconfirm
	cd dist && for file in nazorashi-*-$(shell uname -m).pkg.tar.zst; do sha256sum "$$file" > "$$file.sha256"; done

.PHONY: deb-package
deb-package: all $(UPDATER_FILES)
	sh packaging/debian.sh
