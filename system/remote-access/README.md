# Remote access to HayreX (Ubuntu 24.04, GNOME 46 Wayland)

Two user-level remote desktop options are configured. Neither needs `sudo`, and
neither exposes passwords in this repository.

| Option | Best for | Transport | Works from | Credentials (local only) |
| --- | --- | --- | --- | --- |
| **GNOME Remote Desktop (RDP)** | Native Windows/macOS/Linux/phone RDP clients on the same LAN | RDP over TLS, port `3389` | Same network (or a VPN you add later) | `~/.local/state/remote-access/rdp-credentials.txt` |
| **RustDesk** | Zero-config access from anywhere (NAT traversal via RustDesk relay) | RustDesk protocol | Any network, Windows/macOS/Linux/Android | `~/.local/state/remote-access/rustdesk-credentials.txt` |

Both options attach to the **logged-in graphical session**. After a reboot, a
local login is needed unless autologin is configured. Keep the PC awake while
you need remote access (see below).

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
- `gnome-remote-desktop` is GNOME's own implementation, so the desktop session
  remains Wayland. A standard X11 RDP server (xrdp) is intentionally not used.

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
  test the screen capture after first connecting. GNOME RDP is the reliable
  choice for this Wayland desktop.
- The Android APK hash is
  `44070174170b24618cb8539355173fa2e5bb158835a408a751ac52c58baea67f`.
  Android may require allowing "install unknown apps" if sideloading manually;
  it was installed via ADB here.

## 3. Keeping the laptop reachable with the lid closed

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

## 4. Security checklist

- Do not commit `~/.local/state/remote-access/*`, `~/.config/rustdesk/*`, or
  TLS private keys. They remain outside the repository and are mode `600`/`700`.
- Change the RDP or RustDesk password if either local file is exposed.
- RDP is LAN-only by default; RustDesk works through relay servers, so its
  password is the main protection — use the generated 24-character password.
- Disable a service when not needed:
  `systemctl --user disable --now rustdesk.service` or
  `systemctl --user disable --now gnome-remote-desktop.service`.
