#!/usr/bin/env bash
# Install AnyDesk without root into ~/.local/opt/anydesk and run its tray +
# user-level local-service unit. Supports x86_64 Debian-family systems.
#
# This does NOT configure the privileged root AnyDesk service, unattended
# access password, login-screen access, or reconnect-after-reboot. Those
# require a system install under /usr and /etc/anydesk with sudo.
set -euo pipefail

VERSION="${ANYDESK_VERSION:-8.1.1}"
ASSET="anydesk_${VERSION}-1_amd64.deb"
URL="https://download.anydesk.com/linux/${ASSET}"
SHA256="${ANYDESK_SHA256:-133defb9d4902f3659025e9fa3d5847a663988a2c2faacbfe18b6b3fb188a737}"

if [ "$(id -u)" -eq 0 ]; then
	echo "install-anydesk-user: run this as your normal user, not root." >&2
	exit 1
fi

HOME_DIR="${HOME:?HOME is not set}"
OPT_DIR="$HOME_DIR/.local/opt/anydesk"
BIN_LINK="$HOME_DIR/.local/bin/anydesk"
APPS_DIR="$HOME_DIR/.local/share/applications"
ICON_DIR="$HOME_DIR/.local/share/icons/hicolor"
PIXMAP_DIR="$HOME_DIR/.local/share/pixmaps"
UNIT_DIR="$HOME_DIR/.config/systemd/user"
UNIT_SRC="$(cd "$(dirname "$0")" && pwd)/anydesk-tray.service"

for cmd in curl sha256sum dpkg-deb systemctl; do
	if ! command -v "$cmd" >/dev/null 2>&1; then
		echo "install-anydesk-user: missing required command: $cmd" >&2
		exit 1
	fi
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/anydesk-install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

DEB="$TMP/$ASSET"
if [ -n "${ANYDESK_DEB:-}" ] && [ -f "$ANYDESK_DEB" ]; then
	cp "$ANYDESK_DEB" "$DEB"
else
	echo "Downloading $ASSET ..."
	if ! curl -fL --retry 4 --retry-delay 2 -C - -o "$DEB" "$URL"; then
		echo "install-anydesk-user: download failed: $URL" >&2
		echo "  Download it separately and rerun with ANYDESK_DEB=/path/to/$ASSET" >&2
		exit 1
	fi
fi

ACTUAL_SHA="$(sha256sum "$DEB" | awk '{print $1}')"
if [ "$ACTUAL_SHA" != "$SHA256" ]; then
	echo "install-anydesk-user: SHA256 mismatch for $ASSET" >&2
	echo "  expected: $SHA256" >&2
	echo "  actual:   $ACTUAL_SHA" >&2
	exit 1
fi

mkdir -p "$TMP/extract"
dpkg-deb -x "$DEB" "$TMP/extract"

rm -rf "$OPT_DIR"
mkdir -p "$OPT_DIR"
cp -a "$TMP/extract/usr/bin/anydesk" "$OPT_DIR/anydesk"
chmod 755 "$OPT_DIR/anydesk"

mkdir -p "$HOME_DIR/.local/bin"
ln -sfn "$OPT_DIR/anydesk" "$BIN_LINK"

mkdir -p "$APPS_DIR"
if [ -f "$TMP/extract/usr/share/applications/anydesk.desktop" ]; then
	sed \
		-e "s|^Exec=/usr/bin/anydesk|Exec=$OPT_DIR/anydesk|" \
		-e "s|^TryExec=anydesk|TryExec=$OPT_DIR/anydesk|" \
		"$TMP/extract/usr/share/applications/anydesk.desktop" >"$APPS_DIR/anydesk.desktop"
fi

if [ -d "$TMP/extract/usr/share/icons/hicolor" ]; then
	mkdir -p "$ICON_DIR"
	cp -a "$TMP/extract/usr/share/icons/hicolor/." "$ICON_DIR/"
fi
if [ -d "$TMP/extract/usr/share/pixmaps" ]; then
	mkdir -p "$PIXMAP_DIR"
	cp -f "$TMP/extract/usr/share/pixmaps/anydesk."* "$PIXMAP_DIR/" 2>/dev/null || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
	update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
	gtk-update-icon-cache -q -t "$HOME_DIR/.local/share/icons/hicolor" >/dev/null 2>&1 || true
fi

mkdir -p "$UNIT_DIR"
cp -f "$UNIT_SRC" "$UNIT_DIR/anydesk-tray.service"
systemctl --user daemon-reload
systemctl --user enable anydesk-tray.service
systemctl --user restart anydesk-tray.service

ID=""
STATUS=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
	sleep 1
	ID="$("$BIN_LINK" --get-id 2>/dev/null || true)"
	STATUS="$("$BIN_LINK" --get-status 2>/dev/null || true)"
	if [ -n "$ID" ] && [ -n "$STATUS" ]; then
		break
	fi
done

echo "AnyDesk $VERSION installed (user-level)."
echo "  binary:  $BIN_LINK"
echo "  service: $(systemctl --user is-active anydesk-tray.service) (enabled: $(systemctl --user is-enabled anydesk-tray.service))"
echo "  ID:      ${ID:-unavailable}"
echo "  status:  ${STATUS:-unavailable}"
echo
echo "Unattended Access requires the root service and root password setup:"
echo "  echo '<strong-password>' | sudo /usr/bin/anydesk --set-password"
echo "The user-level install above supports outgoing connections and interactive"
echo "incoming sessions while you are logged in; it cannot set an unattended"
echo "password or start before login."
