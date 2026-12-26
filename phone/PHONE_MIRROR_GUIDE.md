# Phone Mirror Guide — Samsung Galaxy A24 on Ubuntu PC

This PC mirrors and controls the Samsung Galaxy A24 (`SM-A245F`) using **scrcpy** through USB or Wi-Fi.

Installed parts:

- **Mirror service:** `phone-mirror.service` (auto-reconnect)
- **Keyboard navigation service:** `phone-nav.service` (arrows, Esc, Home, Windows/Super=Recent apps, Alt shortcuts, F9/F10)
- **Launcher:** `phone-mirror`
- **Wireless reconnect helper:** `phone-wireless`
- **Pause / resume (battery saving):** `phone-pause`, `phone-resume`
- **Unlock helper:** `phone-unlock`
- **Screen helper:** `phone-screen off|on|toggle`
- **Window title:** `Phone (Galaxy A24)`
- **scrcpy:** `~/.local/opt/scrcpy-v5.1/scrcpy`
- **ADB:** `~/Android/Sdk/platform-tools/adb`
- **Scripts:** `~/.local/bin/phone-*`
- **Services:** `~/.config/systemd/user/phone-mirror.service`, `phone-nav.service`
- **Remote access:** Chrome Remote Desktop host (`chrome-remote-desktop@hayredin.service`);
  GNOME Remote Desktop (RDP, port 3389) and RustDesk are also configured — see
  [`../system/remote-access/README.md`](../system/remote-access/README.md).
- **Stay-awake service:** `phone-gateway-awake.service` — optional; blocks suspend/lid-close for remote gateway use. **Disabled by default for battery life**; enable only while needed.
- **Wi-Fi/NetworkManager polkit rule:** `/etc/polkit-1/rules.d/50-hayredin-wifi-no-prompt.rules` (no password prompt for Wi-Fi scan/control/network settings/secrets)
- **Saved phone IPs:** `~/.local/state/phone-mirror/last_ip`, `known_ips`
  - Current hotspot (SSID `<HOTSPOT_SSID>`): `<HOTSPOT_IP>` (PC gateway while connected to hotspot)
  - Campus Wi-Fi (AAU-CNCS-Staff): `<PHONE_WIFI_IP>`
  - ADB TCP port: `5555`

**Current working setup:** USB cable connected (`<PHONE_SERIAL>`), phone mirror and remote mirror running over USB. PC Wi-Fi is on campus Wi-Fi; the phone hotspot (`<HOTSPOT_SSID>`) and same-network Wi-Fi still work as fallbacks. Over USB the mirror uses `--max-size=1024`; over Wi-Fi/hotspot it uses `960` / `6M` / `30 fps`.

**Lock screen:** Swipe only (no pattern/PIN/password). Fingerprints were removed when switched to Swipe.

---

## 1. Normal use (automatic)

1. Connect the phone in any supported way: USB to the PC, phone hotspot + PC on that hotspot, or both on the same Wi-Fi.
2. Log in to Ubuntu (or leave the PC as the remote gateway). `phone-mirror.service` and `phone-nav.service` start automatically.
3. The **Phone (Galaxy A24)** window opens on the PC.
4. Control the phone with the PC mouse and keyboard.
5. If the lock screen appears, drag up with the mouse or run `phone-unlock` (F10 works in the mirror window).

The daemon automatically tries USB first, then an already-connected wireless device, then known phone IPs, then the PC's default gateway (phone hotspot). It reopens the window after disconnect/reconnect, phone reboot, or window close.

If the window is hidden or off-screen, run:

```bash
phone-mirror
```

That restarts the mirror service and puts the window back at the visible position.

> **Tip:** with the phone on a charger, keep the hotspot or Wi-Fi on. If neither is on and USB is not connected, the PC cannot reach the phone.

---

## 2. Keyboard and mouse controls

### Built-in scrcpy shortcuts (Alt = left Alt or left Super)

| Action | Keyboard / mouse |
|---|---|
| **Back (real Android Back)** | **Esc**, **Alt + B**, or **Alt + Backspace** |
| Right-click | Forwarded to Android (context menu / selection; Shift+right-click too) |
| Home | **Alt + H**, **Home key**, or middle-click |
| Recent apps | **Alt + S**, **Windows/Super key**, or 4th mouse click |
| Notifications | **Alt + N** or 5th mouse click |
| Fullscreen | **F11** |
| Rotate display left/right | **Alt + Left** / **Alt + Right** |
| Rotate phone screen | **Alt + R** |
| Power on/off | **Alt + P** |
| Turn phone screen off (mirroring continues) | **Alt + O** |
| Turn phone screen on | **Alt + Shift + O** |
| Resize window to fit | **Alt + W** |
| Resize to 1:1 | **Alt + G** |
| Copy / paste clipboard | **Alt + C** / **Alt + V** |
| Quit scrcpy | **Alt + Q** |

### Extra keyboard controls (when mirror window is focused)

`phone-nav.service` adds these only while **Phone (Galaxy A24)** has focus:

| Key | Action |
|---|---|
| **Up / Down** | Swipe to scroll up / down |
| **Left / Right** | Swipe to navigate left / right (previous / next) |
| **Esc** / **Alt + B** | Real Android **Back** (`KEYCODE_BACK`) — one page back at a time |
| **Home key** / **Alt + H** | Android Home |
| **Windows/Super key** / **Alt + S** | Recent apps |
| **Alt + N** | Notifications |
| **Alt + O** | Turn phone screen off |
| **Alt + Shift + O** | Wake phone and swipe-unlock (screen on) |
| **F9** | Turn phone screen off (if F-keys are not media keys) |
| **F10** | Wake phone and swipe-unlock (if F-keys are not media keys) |

Notes:

- **Esc** and the other keys are only intercepted when the mirror window is focused, so typing in other PC apps is unaffected.
- The **Windows/Super key** is temporarily remapped to Recent apps only while the mirror window is focused; it is restored to normal when you switch away.
- All previous scrcpy shortcuts remain intact (Alt+B, Alt+H, Alt+S, F11, Alt+O, etc.).
- Right-click is sent to Android as a secondary click (context menu / selection). Use **Esc**, **Alt + B**, or **Alt + Backspace** for Back.
- In Telegram, right-click a message → left-click **Select** → left-click items while scrolling to select multiple media. Android/Telegram does not support PC-style click-and-drag rectangle selection or Shift-click range selection.
- On laptops where **F9/F10** are media keys, press **Fn + F9** / **Fn + F10**, or use **Alt + O** / **Alt + Shift + O**. The phone's own double-tap-to-wake/sleep gesture is not triggered by scrcpy clicks.
- Middle-click / 4th-click / 5th-click are **mouse buttons**, not keyboard keys. Keyboard equivalents are **Alt + H**, **Alt + S**, and **Alt + N** (or the **Home** and **Windows/Super** keys).
- Back goes **one page back**. If the current app has no previous page, Android exits to the Home screen — that is normal smartphone Back behavior. The edge-swipe back gesture does the same thing.
- Mouse wheel over the mirror window also scrolls in many apps; drag with the mouse for touch scrolling.
- `Alt + Q` closes the window, but the service reopens it after a few seconds. To stop it, stop the service.

---

## 3. Service commands

```bash
# Status
systemctl --user status phone-mirror.service --no-pager
systemctl --user status phone-nav.service --no-pager

# Restart / reconnect mirror
systemctl --user restart phone-mirror.service
# or
phone-mirror

# Stop / start mirror
systemctl --user stop phone-mirror.service
systemctl --user start phone-mirror.service

# Disable / enable auto-start at login
systemctl --user disable phone-mirror.service
systemctl --user enable --now phone-mirror.service

# Restart keyboard navigation
systemctl --user restart phone-nav.service

# Logs
journalctl --user -u phone-mirror.service -f
journalctl --user -u phone-nav.service -n 30 --no-pager
```

---

## 4. Connection methods and fallbacks

There are three practical ways to connect. Use whichever is convenient; the PC daemon handles the switch automatically.

| Method | Phone side | PC side | Notes |
|---|---|---|---|
| **USB cable to PC** | USB cable to PC, USB debugging allowed | automatic | Fastest and most reliable; phone charges from PC |
| **Phone hotspot (current)** | Mobile hotspot **ON** (SSID `<HOTSPOT_SSID>`), phone on charger | PC Wi-Fi connected to **<HOTSPOT_SSID>** | Works without shared Wi-Fi; PC internet uses phone mobile data |
| **Same Wi-Fi network** | Phone Wi-Fi ON, e.g. **AAU-CNCS-Staff** | PC on the same Wi-Fi | IP can change; campus network may isolate clients |
| **Wireless debugging** | Developer options → Wireless debugging ON | `adb pair` then `adb connect` | Needed if `adb tcpip 5555` was reset |

### 4.1 USB cable to the PC (most reliable)

1. Plug the phone into the PC with a data USB cable.
2. If the phone shows **Allow USB debugging?**, tap **Allow** (check “Always allow”).
3. The daemon detects USB, sets ADB TCP port `5555` if needed, records the phone's Wi-Fi IP, and opens the mirror automatically.

```bash
adb devices -l          # should list the serial, e.g. <PHONE_SERIAL>
phone-mirror            # restart/reopen the mirror if needed
```

- Unplugging stops the mirror; plugging back in reopens it automatically.
- After a phone reboot, USB debugging stays authorized.

### 4.2 Phone hotspot (current wireless setup)

Use this when the phone is on a charger and you do not want a USB cable to the PC.

**On the phone:**
1. **Settings → Connections → Mobile hotspot and tethering → Mobile hotspot → ON**.
2. Keep the hotspot name/password (currently SSID `<HOTSPOT_SSID>`).

**On the PC:**
1. Connect Wi-Fi to **<HOTSPOT_SSID>**. The PC's default gateway becomes the phone's hotspot IP (currently `<HOTSPOT_IP>`).
2. Run:
   ```bash
   phone-resume        # or: phone-wireless
   ```
   `phone-wireless` checks the saved hotspot IP, known IPs, and the PC gateway, then restarts the mirror.
3. If it does not connect, check the current gateway and pass it explicitly:
   ```bash
   ip route | awk '$1=="default"{print $3}'
   phone-wireless <HOTSPOT_IP>:5555
   ```

Notes:
- The phone must have mobile data if the PC also needs internet while on the hotspot (Chrome Remote Desktop and Telegram need internet).
- While on the hotspot, PC internet uses the phone's mobile data. Turn the hotspot off when you do not need it to save battery/data.
- ADB TCP port `5555` must have been enabled once while USB was connected. It stays active while the phone remains powered on, but resets after a phone reboot.
- Hotspot IP can change; the daemon checks the PC's default gateway, so `phone-wireless` usually finds it automatically.

### 4.3 Same Wi-Fi network

When both the phone and PC are on the same Wi-Fi (for example **AAU-CNCS-Staff**):

```bash
# On the phone, turn Wi-Fi on (only while USB is connected):
adb -s <PHONE_SERIAL> shell cmd wifi set-wifi-enabled enabled

# Check the phone's Wi-Fi IP:
adb -s <HOTSPOT_IP>:5555 shell 'ip -4 addr show wlan0 | grep inet'

# Save/connect using the IP:
phone-wireless <PHONE_WIFI_IP>:5555
```

Notes:
- The phone IP changes between networks/sessions (last campus IP was `<PHONE_WIFI_IP>`). `phone-wireless` reads the current IP while USB is connected and saves it to `known_ips`.
- Campus Wi-Fi may block PC-to-phone connections or be slow; hotspot or USB is preferred.
- On the phone, `cmd wifi set-wifi-enabled enabled|disabled` is more reliable than `svc wifi enable`.

### 4.4 Android Wireless debugging (fallback if port 5555 is reset)

If USB is unavailable and `adb tcpip 5555` is not active (for example after a phone reboot with no USB cable):

1. On the phone: **Settings → Developer options → Wireless debugging → ON**.
2. Tap **Pair device with pairing code**. Note the **IP:pairing_port** and 6-digit code.
3. On the PC:
   ```bash
   adb pair <phone-ip>:<pairing_port> <code>
   adb connect <phone-ip>:<debug_port>
   phone-wireless <phone-ip>:<debug_port>
   ```
   Use the **IP:port shown on the Wireless debugging screen** (not the pairing port) for `adb connect`.
4. Wireless debugging usually requires phone Wi-Fi (it does not work over the phone's own hotspot alone).

### 4.5 Bluetooth

ADB/scrcpy does **not** support screen mirroring over Bluetooth on stock Android. Use USB, phone hotspot, Wi-Fi, or Wireless debugging instead.

### 4.6 Automatic fallback order

`phone-mirror-daemon` tries, in order:

1. USB device
2. An already-connected wireless ADB device
3. Last used phone IP (`last_ip`), then other known IPs (`known_ips`)
4. PC default gateway on port `5555` (the phone when connected to its hotspot)

Over Wi-Fi/hotspot the mirror uses `--max-size=960 --video-bit-rate=6M --max-fps=30` for smoother video; over USB it uses `--max-size=1024`.

---

## 5. After phone restart or shutdown

### With USB connected to the PC

1. Phone boots; USB debugging stays authorized.
2. The service detects the phone and reopens scrcpy.
3. If the lock screen appears, swipe up with the mouse or run `phone-unlock`.

### On charger with hotspot / Wi-Fi

- While the phone stays powered on and its hotspot or Wi-Fi is reachable, the PC reconnects using the saved IPs/gateway.
- **Limitation after a phone reboot without USB:** Android resets `adb tcpip 5555` on reboot. Plug USB in once to let the daemon re-enable it, then unplug; or use Wireless debugging (which needs phone Wi-Fi, not just hotspot).
- If the phone is on hotspot and reboots, the PC may need to reconnect to the hotspot Wi-Fi after the phone boots.

---

## 5.1 Pause and resume to save battery

When you do not need the mirror, pause it to save phone battery and mobile data.

### Pause (disconnect)

```bash
phone-pause
```

This:
- stops the local mirror service (closes the mirror window),
- stops scrcpy in the remote Chrome Remote Desktop session,
- disconnects ADB over Wi-Fi/hotspot (USB is left alone),
- creates the `~/.local/state/phone-mirror/paused` flag so both sessions stay paused.

`phone-pause` does **not** change the phone hotspot or Wi-Fi. It only stops mirroring and disconnects wireless ADB. Keep the hotspot on if you want to resume over it.

If you also want to save the hotspot's battery/data, you can turn the hotspot off manually on the phone. In that case:
- turn it back on **on the phone** before running `phone-resume`;
- `phone-resume` cannot enable the hotspot, because ADB is disconnected while paused;
- or plug USB into the PC and enable the hotspot from the mirror window.

> **Important:** if the PC is using the phone hotspot as its internet connection, turning the hotspot off also disconnects the PC from the internet (Chrome Remote Desktop will go offline). The PC will reconnect to the hotspot when you turn it back on.

### Resume (reconnect)

1. Make sure the phone hotspot is **ON** (turn it on manually on the phone). Or connect the PC and phone to the same Wi-Fi, or plug in USB.
2. Wait for the PC to connect to **<HOTSPOT_SSID>** (or USB).
3. On the PC, run:
   ```bash
   phone-resume
   ```
   It reconnects ADB, restarts the mirror, and wakes/unlocks the phone screen.

> `phone-resume` does **not** turn on the hotspot. If the hotspot is off, there is no network path to the phone, so it must be enabled on the phone first (or via USB + the mirror).

### Even simpler: toggle the hotspot

If you do not run `phone-pause`, you can just turn the phone hotspot **OFF** and later **ON**:
- OFF → ADB drops and the mirror window closes on its own.
- ON → PC reconnects to the hotspot; the mirror service finds the gateway and reopens automatically. Wait 10–20 seconds.

This is the **remote-friendly** method: no command is needed on the PC after the hotspot returns. Use `phone-pause` only when you can run `phone-resume` locally on the PC.

The same works for USB: unplug to pause, plug in to resume. Use `phone-unlock` (or F10) if the phone screen is off after resuming.

---

## 6. File transfer

Drag and drop files onto scrcpy, or use ADB:

```bash
# PC -> phone
adb -s <PHONE_SERIAL> push /path/on/pc /sdcard/

# Phone -> PC
adb -s <PHONE_SERIAL> pull /sdcard/Download/file.pdf ~/Downloads/

# List phone storage
adb -s <PHONE_SERIAL> shell ls /sdcard
```

For Wi-Fi, replace `<PHONE_SERIAL>` with the phone's `IP:5555` (or the Wireless debugging `IP:port`).

---

## 7. Banking apps: CBE and Telebirr

These apps are **not broken mirroring** — they use Android security protections:

- **Telebirr:** the login page is visible, but the password/PIN entry screen goes black. This is Android's `FLAG_SECURE` screen-capture protection; rootless scrcpy cannot capture protected windows.
- **CBE Mobile Banking:** the app exits/refuses to run when Developer options or USB debugging is enabled, and/or protects sensitive screens with `FLAG_SECURE`.
- **Do not try to bypass banking app security.** Disabling USB debugging/Developer options would cut off scrcpy access and is not a reliable workaround.
- **Recommended:** use another device, the bank's official USSD/website/ATM/agent channel, or repair/replace the phone screen for banking. Do not enter banking credentials blindly on a black screen.

---

## 8. Troubleshooting

### Window not visible / off-screen

```bash
phone-mirror
```

or:

```bash
systemctl --user restart phone-mirror.service
```

### No device listed

```bash
adb devices -l
```

- Missing: check USB cable/reconnect; if phone rebooted, keep USB connected.
- `unauthorized`: unplug/replug; check for authorization prompt. Previously authorized keys usually persist.
- Hotspot: make sure the phone hotspot is ON and the PC Wi-Fi is connected to `<HOTSPOT_SSID>`; then run:
  ```bash
  ip route | awk '$1=="default"{print $3}'
  phone-wireless
  phone-resume
  ```
- Wi-Fi: verify phone Wi-Fi is on and the IP is reachable (`ping <ip>`), then run `phone-wireless`.
- Paused? Check and resume:
  ```bash
  ls ~/.local/state/phone-mirror/paused
  phone-resume
  ```

### Wi-Fi scan keeps asking for a password

**Symptom:** A polkit dialog “Authentication is required…” appears while using Wi-Fi settings or `nmcli` — for example “scan for Wi-Fi networks” or “System policy prevents modification of network settings for all users”. It happens especially in the Chrome Remote Desktop session because polkit treats that session as non-local/non-active, so the usual Ubuntu rule does not apply. GNOME Settings left open can also rescan repeatedly.

**Fix (already installed):**

```bash
# Repo path: phone/50-hayredin-wifi-no-prompt.rules
sudo install -m 644 phone/50-hayredin-wifi-no-prompt.rules /etc/polkit-1/rules.d/
sudo systemctl restart polkit
pkill -f 'gnome-control-center wifi' || true
```

The rule allows only user `hayredin` to perform any `org.freedesktop.NetworkManager.*` action without a password prompt, including:
- `wifi.scan` (scanning)
- `network-control` (connect/disconnect)
- `enable-disable-wifi` (Wi-Fi toggle)
- `settings.modify.system` (network settings and reading saved Wi-Fi secrets, e.g. `nmcli -s -g 802-11-wireless-security.psk ...`)

It does not store any password. After installing, GNOME Wi-Fi settings and `nmcli` work without asking for a password again.

### Arrow keys / Esc / F9 not working

Make sure the **Phone (Galaxy A24)** window is focused (click inside it), and check:

```bash
systemctl --user status phone-nav.service --no-pager
journalctl --user -u phone-nav.service -n 30 --no-pager
```

If it broke after using Chrome Remote Desktop, restart it (it auto-detects the right X authorization):

```bash
systemctl --user restart phone-nav.service
```

### Remote session is black, green, or windowed

- Wait 5–10 seconds for the private X session to start.
- The session runs its own Openbox and restarts scrcpy; check `/tmp/phone-remote-session.log` and `/tmp/phone-nav-remote.log`.
- A **green rectangle** means scrcpy used hardware decoding on the virtual X server. The session now forces `--hwdec=disabled` automatically; if you edit the script, keep that flag.
- If the phone image is windowed instead of fullscreen, disconnect and reconnect once so the session starts after Openbox.
- If needed, restart the host (this disconnects the current remote viewer; a polkit password prompt may appear):

```bash
sudo systemctl restart chrome-remote-desktop@hayredin.service
```

### Service keeps restarting or no window

```bash
journalctl --user -u phone-mirror.service -n 80 --no-pager
```

### Laptop battery drains with lid closed / overheating

**Main cause:** `phone-gateway-awake.service` uses `systemd-inhibit` to block both idle suspend and lid-close suspend (`handle-lid-switch`). If it is enabled, closing the lid does **not** sleep the laptop, so it keeps running and drains the battery.

Check and disable it for normal use:

```bash
systemd-inhibit --list | grep -i phone-remote
systemctl --user disable --now phone-gateway-awake.service
```

Enable it only when you actually need the PC to stay awake as a remote gateway:

```bash
systemctl --user enable --now phone-gateway-awake.service
```

Other battery/CPU notes:

- Closing the scrcpy window does **not** stop `phone-mirror.service`; it reopens the mirror. Use `phone-pause` (or `systemctl --user stop phone-mirror.service`) when not mirroring.
- Right after boot, `gnome-software`, `tracker-miner-fs-3`, and `packagekitd` may use CPU for a few minutes while indexing/checking updates; they normally settle.
- The OpenCode agent/terminal also uses noticeable CPU while active; close it when finished.
- Check the top CPU users with:
  ```bash
  ps -eo pid,pcpu,pmem,args --sort=-pcpu | head -n 15
  ```

### Restart ADB server

```bash
adb kill-server
adb start-server
systemctl --user restart phone-mirror.service
```

### Phone screen is locked

Swipe only: drag mouse up on the lock screen, or run:

```bash
phone-unlock
```

### Screen off/on from terminal

```bash
phone-screen off
phone-screen on
phone-screen toggle
```

### Avoid accidental actions

- Do **not** tap **Report** if a “Bug report” dialog appears; tap **Cancel** or press **Esc**/**Alt+B**.
- Do not change settings that warn “Restart phone?” unless intended.
- Do not run a second scrcpy session while the service is active; use `phone-mirror`.
- Keep USB debugging authorization enabled.

---

## 9. Access from any other phone or PC (Chrome Remote Desktop)

Leave this PC powered on and online as a gateway; then open the phone mirror from any browser or the Chrome Remote Desktop mobile app. The remote session is a dedicated X11 session that runs only the phone mirror, not your local desktop.

### One-time installation (requires sudo)

In a terminal on this PC, run:

```bash
bash /home/hayredin/Music/tg-syncmirror/phone/install-chrome-remote-desktop.sh
```

Enter your Ubuntu password when prompted. The `.deb` is already saved at `~/Downloads/chrome-remote-desktop_current_amd64.deb`.

### Authorize your Google account

1. Open **https://remotedesktop.google.com/headless** in Edge/Chrome on this PC.
2. Sign in with your Google account and follow **Set up via SSH / Begin**.
3. Copy the command shown and run it in a terminal on this PC.
4. When prompted, set a **PIN (6+ digits)** and keep it private.
5. The host registers this PC as a remote computer.

> The setup command contains a one-time authorization code. Do not paste it into chat or share it.

### Use it from any friend's phone or PC

- Browser: open **https://remotedesktop.google.com/access**, sign in with your Google account, select this PC, enter the PIN.
- Or install the **Chrome Remote Desktop** app on the friend's phone and sign in.
- Use **Incognito/private browsing** on a borrowed device and log out afterward.
- The remote session opens fullscreen with the phone mirror; the same keyboard controls work there (`Esc`, arrows, `F9/F10`, etc.).
- The first connection can show a black screen for about 5–10 seconds while the private X session starts. Wait, or disconnect/reconnect once.
- If the browser window is small, use the browser's fullscreen (F11) for more room. The remote desktop resolution is fixed by Chrome Remote Desktop; the phone image keeps its aspect ratio.
- Only one person should control the phone at a time. Two viewers can connect, but they will both send touch/key input.

### Keep the gateway working

- Keep the PC plugged in and online; AC suspend is already disabled (`sleep-inactive-ac-type = nothing`).
- `phone-gateway-awake.service` blocks suspend for both idle and lid close, so you can close the laptop lid while leaving it as a gateway. It is **disabled now** for battery life; enable it only while remote access is needed: `systemctl --user enable --now phone-gateway-awake.service`. Check with `systemd-inhibit --list`; disable again with `systemctl --user disable --now phone-gateway-awake.service`.
- Current remote-access setup uses the phone's hotspot (`<HOTSPOT_SSID>`) for both phone ADB and PC internet. Keep the phone hotspot ON and the phone on a charger while you need remote access.
- For remote access, the PC's wifi should stay connected to `<HOTSPOT_SSID>` (or another network with internet). If the PC is on campus Wi-Fi instead, connect the phone to the same Wi-Fi and run `phone-wireless`.
- User lingering is enabled, and `phone-mirror` / `phone-nav` services auto-start.
- The remote X11 session uses `~/.local/bin/phone-remote-session` via `~/.chrome-remote-desktop-session`; it starts Openbox, `phone-nav`, and scrcpy fullscreen automatically, and restarts them if they exit.
- The remote session forces `--hwdec=disabled` because the Chrome Remote Desktop X server renders a green rectangle with VA-API hardware decoding.
- The remote session uses the same Wi-Fi-tuned video settings (`960` / `6M` / `30 fps`) and reconnects over hotspot/Wi-Fi automatically.
- After a PC reboot, the Chrome Remote Desktop host starts as a system service. You can connect without logging in locally; the session starts the phone mirror itself.
- The local and remote sessions discover the correct X authorization automatically (`phone-xauth`), so starting a remote session does not break the local `Esc`/arrow keys.
- `phone-pause` also pauses the remote mirror; `phone-resume` (run locally on the PC) brings both back. If you only turn the phone hotspot off/on, the remote session reconnects by itself.
- To remove remote access later, open https://remotedesktop.google.com/access and remove/disable the computer, or change the PIN.

### Security

- Do not port-forward ADB (`5555`) or scrcpy to the internet. Use Chrome Remote Desktop's authenticated connection only.
- A person connected via Chrome Remote Desktop controls the phone session; only allow trusted people and log out on borrowed devices.

---

## 10. Notes

- Audio mirroring is disabled for stability (remove `--no-audio` to enable).
- USB video uses `--max-size=1024`; Wi-Fi/hotspot uses `--max-size=960 --video-bit-rate=6M --max-fps=30` for smoother mirroring.
- `--stay-awake` keeps the phone awake while charging (AC or USB). If the screen was off during a pause, run `phone-unlock`/F10 or `phone-resume` wakes it.
- Only one PC should control the phone's ADB session at a time.
- `known_ips` currently contains `<HOTSPOT_IP>` (hotspot gateway) and `<PHONE_WIFI_IP>` (campus Wi-Fi).
- The public repo copy of this guide uses placeholder device serial/IP; your local setup has the real values.
