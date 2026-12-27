# Remote access to HayreX (Ubuntu 24.04, GNOME on Xorg)

Three remote desktop options are configured. Credentials and passwords are not
stored in plaintext in this repository.

| Option | Best for | Transport | Works from | Credentials (local only) |
| --- | --- | --- | --- | --- |
| **GNOME Remote Desktop (RDP)** | Native Windows/macOS/Linux/phone RDP clients on the same LAN | RDP over TLS, port `3389` | Same network (or a VPN you add later) | `~/.local/state/remote-access/rdp-credentials.txt` |
| **RustDesk** | Zero-config access from anywhere (NAT traversal via RustDesk relay) | RustDesk protocol | Any network, Windows/macOS/Linux/Android | `~/.local/state/remote-access/rustdesk-credentials.txt` |
| **AnyDesk** (system-wide service) | Unattended access from anywhere, including before login | AnyDesk protocol | Any network, Windows/macOS/Linux/Android | Password was set locally (only its hash is stored under `/etc/anydesk/`); read ID with `/usr/bin/anydesk --get-id` |

GNOME RDP and RustDesk attach to the **logged-in graphical session**. AnyDesk
runs as a root service and the desktop tray autostarts at login. On Linux,
AnyDesk incoming sessions require an **X11** desktop session, so this machine's
default session has been switched to **Ubuntu on Xorg** (`ubuntu-xorg`) with
GDM autologin enabled; see section 3. Keep the PC awake while you need remote
access (see section 4).

## 1. GNOME Remote Desktop (RDP) — primary LAN option

Already configured on this machine:

- Service: `gnome-remote-desktop.service` (user unit, enabled at GNOME login)
- Port: `3389`, TLS enabled with a self-signed certificate
- Certificate/key: `~/.local/share/gnome-remote-desktop/tls.{crt,key}`
- Username/password: `~/.local/state/remote-access/rdp-credentials.txt` (mode `600`)
- View-only: disabled; RDP: enabled

Connect from another device on the same network using any RDP client:

- Windows: **Remote Desktop Connection** (`mstsc`)
- macOS: **Windows App** (formerly Microsoft Remote Desktop)
- Linux: `remmina` (already installed) or `xfreerdp`
- Phone: an RDP client from the app store

Address: `HayreX:3389` (or the laptop's LAN IP). Accept the self-signed
certificate on first connect. The current TLS fingerprint can be read with
`grdctl status`.

### Reproduce / reconfigure

```bash
bash system/remote-access/setup-rdp.sh
```

The script is idempotent: it reuses the existing certificate and password files
if present, otherwise generates strong random credentials.

### Check status

```bash
grdctl status
systemctl --user status gnome-remote-desktop.service
ss -ltnp | grep ':3389'
```

### Notes

- RDP listens on all interfaces; use it on trusted LANs or put it behind a VPN.
  Do not port-forward `3389` directly to the internet.
- The self-signed certificate is expected; verify the fingerprint out-of-band
  if you need stronger assurance.
- `gnome-remote-desktop` is GNOME's own implementation and works with either
  the Xorg or Wayland session. On this machine the default session is Xorg so
  AnyDesk also supports incoming connections. A standard X11 RDP server (xrdp)
  is intentionally not used.

## 2. RustDesk — access from anywhere

Installed for the current user without `sudo`:

- App files: `~/.local/opt/rustdesk/`
- Launcher: `~/.local/bin/rustdesk`
- Desktop entry/icon: `~/.local/share/applications/rustdesk.desktop`
- User service: `rustdesk.service` (enabled at GNOME login, runs `rustdesk --server`)
- Config: `~/.config/rustdesk/RustDesk.toml` (permanent password stored encrypted)
- Local credentials file: `~/.local/state/remote-access/rustdesk-credentials.txt`
  (contains the RustDesk ID and permanent password; mode `600`)
- Android app: `~/Downloads/remote-access/rustdesk-1.5.5-aarch64-signed.apk`
  (also installed on the Galaxy A24 as `com.carriez.flutter_hbb`)

On the controlling device, install RustDesk, enter the laptop's ID
(`rustdesk --get-id`), and use the permanent password from the local
credentials file. The ID is not published in this repository; read it locally.

### Check status

```bash
rustdesk --get-id
rustdesk --version
systemctl --user status rustdesk.service
journalctl --user -u rustdesk.service -n 30 --no-pager
```

### Reinstall

```bash
bash system/remote-access/install-rustdesk-user.sh
# or, if GitHub download is slow:
# RUSTDESK_DEB=~/Downloads/remote-access/rustdesk-1.5.5-x86_64.deb \
#   bash system/remote-access/install-rustdesk-user.sh
```

The installer verifies the official release SHA-256 before extracting the
`.deb` into `~/.local/opt/rustdesk`. It does not set a password; set one in
the RustDesk GUI (Settings → Security) or, with root, `sudo rustdesk --password
'<strong-password>'`. On this machine the password was already set directly in
the config using RustDesk's own storage format.

### Notes

- RustDesk's `--password` CLI requires the app to be "installed" under `/usr`
  and to run as root; this user-level install avoids that requirement. The
  permanent password was written in RustDesk's encrypted `01` storage format
  using the machine key, matching `src/config/permanent_password.rs` in
  RustDesk 1.5.5.
- RustDesk on Wayland may need a portal prompt or may capture through XWayland;
  test the screen capture after first connecting. On the default Xorg session
  it can capture the desktop directly. GNOME RDP also remains available as a
  fallback.
- The Android APK hash is
  `44070174170b24618cb8539355173fa2e5bb158835a408a751ac52c58baea67f`.
  Android may require allowing "install unknown apps" if sideloading manually;
  it was installed via ADB here.

## 3. AnyDesk — system-wide service (unattended access)

AnyDesk 8.1.1 is installed system-wide from the official `.deb` and runs as a
root service:

- Binary: `/usr/bin/anydesk`
- Root service: `/etc/systemd/system/anydesk.service` (enabled, runs as root)
- Config: `/etc/anydesk/` (the unattended password is stored there as a hash;
  never print or commit it)
- Desktop tray autostart: `/etc/xdg/autostart/anydesk_global_tray.desktop`
  (`/usr/bin/anydesk --tray`)
- AnyDesk ID: read locally with `/usr/bin/anydesk --get-id` (not published here)

The old user-level install under `~/.local/opt/anydesk` and
`anydesk-tray.service` has been removed. The old
`install-anydesk-user.sh` script and `anydesk-tray.service` file are retained
only as a reference for an outgoing-only user-level setup.

### X11 requirement and the Wayland error

AnyDesk's Linux incoming sessions require an X11 desktop. If the desktop is
running GNOME Wayland, an incoming connection fails with:

```text
Remote display server is not supported (e.g. Wayland)
```

That is a desktop-session limitation, not a wrong password or an AnyDesk
network problem. The fix is already configured on this machine:

- Default session for `hayredin`: `ubuntu-xorg` in AccountsService
  (`XSession=ubuntu-xorg`) and `~/.dmrc` (`[Desktop]` / `Session=ubuntu-xorg`)
- GDM autologin for `hayredin` in `/etc/gdm3/custom.conf`
  (`AutomaticLoginEnable=True`, `AutomaticLogin=hayredin`)
- The Xorg session appears as **Ubuntu on Xorg** on the login screen if manual
  selection is ever needed

The change takes effect in a **new graphical session**: log out of Wayland and
log back in, or reboot. Logging out closes all open apps, so do it when you can
restart them. Verify the active session and AnyDesk with:

```bash
echo "$XDG_SESSION_TYPE"          # should print: x11
loginctl show-session "$XDG_SESSION_ID" -p Type -p Active
/usr/bin/anydesk --get-id; echo
/usr/bin/anydesk --get-status; echo
systemctl is-active anydesk.service
```

### Check status

```bash
systemctl status anydesk.service --no-pager
/usr/bin/anydesk --get-id; echo
/usr/bin/anydesk --get-status; echo
pgrep -a anydesk
```

### Reinstall system-wide

Keep the verified package at `~/Downloads/remote-access/anydesk_8.1.1-1_amd64.deb`
(or use another path to the same `.deb`). Stop any user-level tray first so it
does not conflict with the root service on port 7070:

```bash
systemctl --user disable --now anydesk-tray.service 2>/dev/null || true
rm -f ~/.local/bin/anydesk ~/.local/share/applications/anydesk.desktop
rm -f ~/.config/systemd/user/anydesk-tray.service
rm -rf ~/.local/opt/anydesk
systemctl --user daemon-reload
hash -r

sudo -v
cd ~/Downloads/remote-access
sudo apt install ./anydesk_8.1.1-1_amd64.deb
sudo systemctl enable --now anydesk.service
```

The package installs the root service and desktop tray autostart. If you need
to set or reset the unattended password, run this **single line by itself**,
type the password at the hidden prompt, and press Enter. Do not paste
additional commands with it: pasted lines can be consumed as the password by
`read`.

```bash
read -rs -p "New AnyDesk password: " ADPW; echo; [ -n "$ADPW" ] && printf '%s\n' "$ADPW" | sudo /usr/bin/anydesk --set-password; unset ADPW
```

Then restart the service and verify that a password hash is stored without
printing it:

```bash
sudo systemctl restart anydesk.service
sudo grep -qE '^ad\.(anynet\.pwd_hash|security\.permission_profiles\.[^.]+\.pwd)' \
  /etc/anydesk/service.conf /etc/anydesk/system.conf \
  && echo "Password stored OK" || echo "Password NOT stored"
systemctl status anydesk.service --no-pager
```

A reinstall may assign a new AnyDesk ID; use the value printed by
`/usr/bin/anydesk --get-id` when connecting from the phone.

### Notes and limitations

- Incoming AnyDesk connections require X11, so keep the default session set to
  `ubuntu-xorg` as described above.
- The unattended password was already set on this machine; it is stored as a
  hash under `/etc/anydesk/`, not in this repository.
- For LAN-only connections where AnyDesk cannot connect, use GNOME RDP (port
  `3389`) or RustDesk.

## 4. Keeping the laptop reachable with the lid closed

Remote access stops if the laptop suspends. Two related tools solve that:

```bash
keepawake status
keepawake on    # block suspend/lid-close suspend; guard restores Wi-Fi after HP lid glitch
keepawake off
```

For a permanent fix to the HP lid/airplane-mode scancode bug:

```bash
keepawake install-lid-fix   # asks for sudo password; installs hp-lid-keycodes.service
```

See `../keepawake/README.md` for details and current status.

## 5. Security checklist

- Do not commit `~/.local/state/remote-access/*`, `~/.config/rustdesk/*`,
  `~/.anydesk/*`, `/etc/anydesk/*`, or TLS private keys. They remain outside
  the repository; local credential files should be mode `600`/`700`.
- Change the RDP or RustDesk password if either local file is exposed.
- RDP is LAN-only by default; RustDesk works through relay servers, so its
  password is the main protection — use the generated 24-character password.
- Disable a service when not needed:
  `systemctl --user disable --now rustdesk.service`,
  `systemctl --user disable --now gnome-remote-desktop.service`, or
  `sudo systemctl disable --now anydesk.service`.
