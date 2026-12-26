#!/usr/bin/env bash
# Configure GNOME Remote Desktop (RDP) for the current logged-in user.
# User-level only: no sudo required. Secrets stay in ~/.local/state/remote-access.
set -euo pipefail

umask 077
export LC_ALL=C

HOME_DIR="${HOME:?HOME is not set}"
SHARE_DIR="$HOME_DIR/.local/share/gnome-remote-desktop"
STATE_DIR="$HOME_DIR/.local/state/remote-access"
CRED_FILE="$STATE_DIR/rdp-credentials.txt"
CERT="$SHARE_DIR/tls.crt"
KEY="$SHARE_DIR/tls.key"

for cmd in grdctl openssl systemctl python3; do
	if ! command -v "$cmd" >/dev/null 2>&1; then
		echo "setup-rdp: missing required command: $cmd" >&2
		exit 1
	fi
done

if ! grdctl --help >/dev/null 2>&1; then
	echo "setup-rdp: grdctl is not usable; install gnome-remote-desktop first" >&2
	exit 1
fi

mkdir -p "$SHARE_DIR" "$STATE_DIR"
chmod 700 "$SHARE_DIR" "$STATE_DIR"

if [ ! -s "$CERT" ] || [ ! -s "$KEY" ]; then
	openssl req -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes \
		-subj "/CN=$(hostname)" -keyout "$KEY" -out "$CERT" >/dev/null 2>&1
fi
chmod 600 "$KEY"
chmod 644 "$CERT"

# Reuse an existing password if present; otherwise generate a strong one.
PASSWORD="$(
	python3 - "$CRED_FILE" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
if p.exists():
    for line in p.read_text().splitlines():
        if line.startswith("Password: "):
            print(line.split("Password: ", 1)[1].strip())
            break
PY
)"
if [ -z "$PASSWORD" ]; then
	PASSWORD="$(
		python3 - <<'PY'
import secrets, string
alphabet = string.ascii_letters + string.digits
print("".join(secrets.choice(alphabet) for _ in range(24)))
PY
	)"
fi

if [ ! -s "$CRED_FILE" ]; then
	USER_NAME="$(id -un)"
	{
		echo "Service: GNOME Remote Desktop (RDP)"
		echo "Host: $(hostname)"
		echo "Port: 3389"
		echo "Username: $USER_NAME"
		echo "Password: $PASSWORD"
	} >"$CRED_FILE"
	chmod 600 "$CRED_FILE"
fi

grdctl rdp set-tls-key "$KEY" >/dev/null
grdctl rdp set-tls-cert "$CERT" >/dev/null
grdctl rdp set-credentials "$(id -un)" "$PASSWORD" >/dev/null
grdctl rdp disable-view-only >/dev/null
grdctl rdp enable >/dev/null

if ! systemctl --user is-enabled --quiet gnome-remote-desktop.service 2>/dev/null; then
	systemctl --user enable --now gnome-remote-desktop.service
elif ! systemctl --user is-active --quiet gnome-remote-desktop.service 2>/dev/null; then
	systemctl --user start gnome-remote-desktop.service
fi

echo "RDP configured:"
echo "  port: 3389 (TLS)"
echo "  credentials: $CRED_FILE"
echo "  service: $(systemctl --user is-active gnome-remote-desktop.service) (enabled: $(systemctl --user is-enabled gnome-remote-desktop.service))"
echo "  connect from another device on the same network to $(hostname).local:3389"
echo "  (use the Username/Password in the credentials file; accept the self-signed certificate)"
