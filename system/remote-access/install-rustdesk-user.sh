#!/usr/bin/env bash
# Install RustDesk without root into ~/.local/opt/rustdesk.
# Supports x86_64 Linux (deb package) for the current user only.
set -euo pipefail

VERSION="${RUSTDESK_VERSION:-1.5.5}"
ASSET="rustdesk-${VERSION}-x86_64.deb"
URL="https://github.com/rustdesk/rustdesk/releases/download/${VERSION}/${ASSET}"
SHA256="${RUSTDESK_SHA256:-351ad84e10042e061170287ef5332c9fd8d2c8a41596441ea1fefbc452f4f26f}"

HOME_DIR="${HOME:?HOME is not set}"
OPT_DIR="$HOME_DIR/.local/opt/rustdesk"
BIN_LINK="$HOME_DIR/.local/bin/rustdesk"
APPS_DIR="$HOME_DIR/.local/share/applications"
ICON_DIR="$HOME_DIR/.local/share/icons/hicolor"
UNIT_DIR="$HOME_DIR/.config/systemd/user"
UNIT_SRC="$(cd "$(dirname "$0")" && pwd)/rustdesk.service"

for cmd in curl sha256sum dpkg-deb systemctl; do
	if ! command -v "$cmd" >/dev/null 2>&1; then
		echo "install-rustdesk-user: missing required command: $cmd" >&2
		exit 1
	fi
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/rustdesk-install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

DEB="$TMP/$ASSET"
if [ -n "${RUSTDESK_DEB:-}" ] && [ -f "$RUSTDESK_DEB" ]; then
	cp "$RUSTDESK_DEB" "$DEB"
else
	echo "Downloading $ASSET ..."
	if ! curl -fL --retry 4 --retry-delay 2 -C - -o "$DEB" "$URL"; then
		echo "install-rustdesk-user: download failed: $URL" >&2
		echo "  You can download it on another machine and rerun with RUSTDESK_DEB=/path/to/$ASSET" >&2
		exit 1
	fi
fi

if [ "$(sha256sum "$DEB" | awk '{print $1}')" != "$SHA256" ]; then
	echo "install-rustdesk-user: SHA256 mismatch for $ASSET" >&2
	echo "  expected: $SHA256" >&2
	echo "  actual:   $(sha256sum "$DEB" | awk '{print $1}')" >&2
	exit 1
fi

mkdir -p "$TMP/extract"
dpkg-deb -x "$DEB" "$TMP/extract"
rm -rf "$OPT_DIR"
mkdir -p "$OPT_DIR"
cp -a "$TMP/extract/usr/share/rustdesk/." "$OPT_DIR/"
chmod 755 "$OPT_DIR/rustdesk"

mkdir -p "$HOME_DIR/.local/bin"
ln -sfn "$OPT_DIR/rustdesk" "$BIN_LINK"

mkdir -p "$APPS_DIR" "$ICON_DIR/256x256/apps" "$ICON_DIR/scalable/apps"
if [ -f "$TMP/extract/usr/share/applications/rustdesk.desktop" ]; then
	sed "s|^Exec=rustdesk|Exec=$OPT_DIR/rustdesk|" \
		"$TMP/extract/usr/share/applications/rustdesk.desktop" >"$APPS_DIR/rustdesk.desktop"
fi
if [ -f "$TMP/extract/usr/share/icons/hicolor/256x256/apps/rustdesk.png" ]; then
	cp -f "$TMP/extract/usr/share/icons/hicolor/256x256/apps/rustdesk.png" "$ICON_DIR/256x256/apps/rustdesk.png"
fi
if [ -f "$TMP/extract/usr/share/icons/hicolor/scalable/apps/rustdesk.svg" ]; then
	cp -f "$TMP/extract/usr/share/icons/hicolor/scalable/apps/rustdesk.svg" "$ICON_DIR/scalable/apps/rustdesk.svg"
fi
if command -v update-desktop-database >/dev/null 2>&1; then
	update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
fi

mkdir -p "$UNIT_DIR"
cp -f "$UNIT_SRC" "$UNIT_DIR/rustdesk.service"
systemctl --user daemon-reload
systemctl --user enable rustdesk.service
systemctl --user restart rustdesk.service

echo "RustDesk $VERSION installed."
echo "  binary:  $BIN_LINK"
echo "  service: $(systemctl --user is-active rustdesk.service) (enabled: $(systemctl --user is-enabled rustdesk.service))"
echo "  ID:      $("$BIN_LINK" --get-id 2>/dev/null | tail -n 1)"
echo
echo "Security: set a permanent password in the RustDesk GUI (Settings -> Security),"
echo "or use the admin CLI: sudo rustdesk --password '<strong-password>'."
echo "Credentials are not stored by this installer."
