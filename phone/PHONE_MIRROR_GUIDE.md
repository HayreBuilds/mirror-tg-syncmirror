# Phone Mirror Guide — Samsung Galaxy A24 on Ubuntu PC

This PC mirrors and controls the Samsung Galaxy A24 (`SM-A245F`) using **scrcpy** through USB or Wi-Fi.

Installed parts:

- **Mirror service:** `phone-mirror.service` (auto-reconnect)
- **Keyboard navigation service:** `phone-nav.service` (arrows, Esc, F9/F10)
- **Launcher:** `phone-mirror`
- **Wireless reconnect helper:** `phone-wireless`
- **Unlock helper:** `phone-unlock`
- **Screen helper:** `phone-screen off|on|toggle`
- **Window title:** `Phone (Galaxy A24)`
- **scrcpy:** `~/.local/opt/scrcpy-v5.1/scrcpy`
- **ADB:** `~/Android/Sdk/platform-tools/adb`
- **Scripts:** `~/.local/bin/phone-*`
- **Services:** `~/.config/systemd/user/phone-mirror.service`, `phone-nav.service`
- **Remote access:** Chrome Remote Desktop host (`chrome-remote-desktop@hayredin.service`)
- **Stay-awake service:** `phone-gateway-awake.service` (blocks suspend and lid-close suspend)
- **Saved Wi-Fi IP:** `~/.local/state/phone-mirror/last_ip`

**Lock screen:** Swipe only (no pattern/PIN/password). Fingerprints were removed when switched to Swipe.

---

## 1. Normal use (automatic)

1. Keep the USB cable connected if possible.
2. Log in to Ubuntu. `phone-mirror.service` and `phone-nav.service` start automatically.
3. The **Phone (Galaxy A24)** window opens on the PC.
4. Control the phone with the PC mouse and keyboard.
5. If the Swipe lock screen appears, drag up with the mouse or run `phone-unlock`.

If the phone is disconnected/reconnected or reboots while USB is connected, the service automatically reconnects and reopens the window.

If the window is hidden or off-screen, run:

```bash
phone-mirror
```

That restarts the mirror service and puts the window back at the visible position.

---

## 2. Keyboard and mouse controls

### Built-in scrcpy shortcuts (Alt = left Alt or left Super)

| Action | Keyboard / mouse |
|---|---|
| **Back (real Android Back)** | **Esc**, **Alt + B**, **Alt + Backspace**, or **right-click** |
| Home | **Alt + H** or middle-click |
| Recent apps | **Alt + S** or 4th mouse click |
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
| **Esc** | Real Android **Back** (`KEYCODE_BACK`) — one page back at a time |
| **F9** | Turn phone screen off |
| **F10** | Wake phone and swipe-unlock |
| **Alt + O** / **Alt + Shift + O** | scrcpy screen off / on (still works) |

Notes:

- **Esc** and the other keys are only intercepted when the mirror window is focused, so typing in other PC apps is unaffected.
- All previous scrcpy shortcuts remain intact (Alt+B, Alt+H, Alt+S, F11, Alt+O, etc.).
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

The goal is to keep access even if one method fails.

### 4.1 USB (primary, most reliable)

- Plug USB cable; `phone-mirror.service` opens the window.
- After a phone reboot, USB debugging remains authorized if it was previously allowed.
- If the cable is loose, unplug/replug fully; the service reconnects automatically.

### 4.2 Wi-Fi on the same network

When USB is connected, the daemon sets ADB over TCP port `5555` and saves the phone's Wi-Fi IP. If you unplug USB while the phone stays powered on and on reachable Wi-Fi, scrcpy reconnects over Wi-Fi automatically.

```bash
# Check devices
adb devices -l

# Check phone IP
adb -s <PHONE_SERIAL> shell 'ip -4 addr show wlan0 | grep inet'

# Reconnect/restart mirror over Wi-Fi
phone-wireless
```

Notes:

- Phone Wi-Fi and PC Wi-Fi must be on networks that can reach each other (campus network works from this PC when reachable).
- If the phone IP changed, run `phone-wireless` while USB is connected; it reads and saves the new IP.
- `svc wifi enable` sometimes does not stick; use:
  ```bash
  adb -s <PHONE_SERIAL> shell cmd wifi set-wifi-enabled enabled
  adb -s <PHONE_SERIAL> shell cmd wifi set-wifi-enabled disabled
  ```
- Wi-Fi can be slow on campus; USB is preferred for large transfers.

### 4.3 Phone hotspot (no shared Wi-Fi needed)

If the phone has mobile data and you have no cable/Wi-Fi:

1. On the phone: **Settings → Connections → Mobile hotspot and tethering → Mobile hotspot → ON**. Set a hotspot password if needed.
2. On the PC: connect Wi-Fi to the phone's hotspot SSID.
3. The PC's default gateway is now the phone's IP (usually `192.168.43.1` or similar). Run:
   ```bash
   phone-wireless
   ```
   It tries the saved IP first, then the PC default gateway.
4. Or pass the phone IP explicitly:
   ```bash
   phone-wireless 192.168.43.1:5555
   ```

Caveats: PC internet goes through the phone's mobile data while connected to the hotspot; turn hotspot off when done. ADB TCP must have been enabled once while USB was connected.

### 4.4 Android Wireless debugging (Android 11+)

If USB is unavailable and `adb tcpip 5555` is not active:

1. On the phone: **Settings → Developer options → Wireless debugging → ON**.
2. Tap **Pair device with pairing code**. Note the **IP:pairing_port** and 6-digit code.
3. On the PC:
   ```bash
   adb pair <phone-ip>:<pairing_port> <code>
   adb connect <phone-ip>:<debug_port>
   phone-wireless <phone-ip>:<debug_port>
   ```
   Use the **IP:port shown on the Wireless debugging screen** (not the pairing port) for `adb connect`.
4. `phone-wireless` verifies the device and restarts the mirror service.

Notes:

- Wireless debugging port changes; repeat pairing/connect if it changes or after reboot.
- If mDNS works on the network, `adb mdns services` may show the service; otherwise enter the IP:port manually.

### 4.5 Bluetooth

ADB/scrcpy does **not** support screen mirroring over Bluetooth on stock Android. Bluetooth is not a reliable fallback for this setup. Use USB, Wi-Fi, phone hotspot, or Wireless debugging instead.

### 4.6 Multiple fallback order used by the daemon

`phone-mirror-daemon` tries, in order:

1. USB device
2. An already-connected wireless ADB device (e.g. Wireless debugging port)
3. Saved phone Wi-Fi IP on port `5555`
4. PC default gateway on port `5555` (phone hotspot)

---

## 5. After phone restart or shutdown

### With USB connected

1. Phone boots; USB debugging stays authorized.
2. Service detects phone and reopens scrcpy.
3. If Swipe lock screen appears, swipe up with mouse or run `phone-unlock`.

### Without USB cable

- While the phone remains powered on and on reachable Wi-Fi, `phone-mirror`/`phone-wireless` reconnects using saved IP.
- **Limitation after a phone reboot with no cable:** Android resets `adb tcpip 5555` on reboot. There is no non-root way to keep it active automatically. Plug USB in once to let the daemon re-enable it, then unplug; or use Wireless debugging/hotspot as above.
- Keep the phone's Swipe lock screen visible in scrcpy; unlock from PC.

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
- Wi-Fi: verify phone Wi-Fi is on and IP is reachable (`ping <ip>`), then run `phone-wireless`.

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
- `phone-gateway-awake.service` blocks suspend for both idle and lid close, so you can close the laptop lid while leaving it as a gateway. Check it with `systemd-inhibit --list`. To allow normal sleep again: `systemctl --user stop phone-gateway-awake.service`.
- Keep the phone connected by USB for reliability (or Wi-Fi/hotspot with `phone-wireless`).
- User lingering is enabled, and `phone-mirror` / `phone-nav` services auto-start.
- The remote X11 session uses `~/.local/bin/phone-remote-session` via `~/.chrome-remote-desktop-session`; it starts Openbox, `phone-nav`, and scrcpy fullscreen automatically, and restarts them if they exit.
- After a PC reboot, the Chrome Remote Desktop host starts as a system service. You can connect without logging in locally; the session starts the phone mirror itself.
- The local and remote sessions discover the correct X authorization automatically (`phone-xauth`), so starting a remote session does not break the local `Esc`/arrow keys.
- To remove remote access later, open https://remotedesktop.google.com/access and remove/disable the computer, or change the PIN.

### Security

- Do not port-forward ADB (`5555`) or scrcpy to the internet. Use Chrome Remote Desktop's authenticated connection only.
- A person connected via Chrome Remote Desktop controls the phone session; only allow trusted people and log out on borrowed devices.

---

## 10. Notes

- Audio mirroring is disabled for stability (remove `--no-audio` to enable).
- Video uses `--max-size=1024` for smoother USB/Wi-Fi mirroring.
- `--stay-awake` keeps the phone awake while charging over USB.
- Only one PC should control the phone's ADB session at a time.
- The public repo copy of this guide uses placeholder device serial/IP; your local setup has the real values.
