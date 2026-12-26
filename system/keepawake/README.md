# keepawake — lid-closed keep-awake + HP Wi-Fi guard

`keepawake` manages a suspend inhibitor for long-running local/agent work and
works around an HP laptop firmware/hwdb quirk where opening the lid emits the
`KEY_WLAN` scancode, toggling GNOME Airplane Mode and dropping Wi-Fi.

## Commands

```bash
keepawake on       # block sleep/lid-close suspend + disable Wi-Fi power save; start lid guard
keepawake off      # stop guard, remove inhibitor, restore saved Wi-Fi power-save settings
keepawake status   # show ON/OFF, guard state, inhibitors, network state
keepawake install-lid-fix   # permanent root scancode fix (requires interactive sudo)
```

Runtime state is kept under `~/.local/state/keepawake/`. The main
`agent-keepalive.service` is an existing user unit that holds the suspend
inhibitor (`systemd-inhibit ... sleep infinity`).

## Why the lid drops Wi-Fi

- Closing emits scancode `e058`; opening emits `e057`.
- `/usr/lib/udev/hwdb.d/60-keyboard.hwdb` maps that HP scancode to `KEY_WLAN`.
- With the machine kept awake, GNOME processes the lid-open key and turns on
  Airplane Mode / disables Wi-Fi (`gsd-rfkill` soft-blocking WLAN).
- While suspended the key event is not processed, which is why it looked tied
  to `keepawake`.

## User-level guard (works without root)

`keepawake-lid-guard` is a Python stdlib daemon started/stopped by `keepawake`:

1. Polls the lid state (`/proc/acpi/button/lid/LID/state`).
2. When the lid closes, records whether Wi-Fi was enabled (`nmcli radio wifi`).
3. When the lid opens, waits a few seconds inside the phantom-toggle window.
4. Only if Wi-Fi was **enabled at lid close** and the radio got turned off,
   restores it with `nmcli radio wifi on`.

If Wi-Fi was already off when the lid closed, or the radio state did not
change, the guard leaves it alone — intentional Airplane Mode/Wi-Fi-off state
is preserved. Retries and verification use `nmcli`; logs go to the journal.

Test scaffolding lives outside the repo (`test_keepawake_guard.sh` was run
locally and passed phantom-toggle restore, Wi-Fi-off-at-close untouched,
no-change untouched, lid-closed start, and delayed-toggle cases).

## Permanent fix

```bash
keepawake install-lid-fix
```

This installs `/etc/systemd/system/hp-lid-keycodes.service` (requires sudo
password) and runs:

```text
/usr/bin/setkeycodes e057 240 e058 240
```

which remaps both lid scancodes to `KEY_UNKNOWN` (`240`) at boot, so the lid
never toggles Airplane Mode again. Once installed, the user guard becomes a
harmless no-op; it can remain enabled.

Copy of the root unit: `hp-lid-keycodes.service`.

## Install / restore on a machine

```bash
mkdir -p ~/.local/bin ~/.config/systemd/user
install -m 755 system/keepawake/keepawake ~/.local/bin/keepawake
install -m 755 system/keepawake/keepawake-lid-guard ~/.local/bin/keepawake-lid-guard
install -m 644 system/keepawake/keepawake-lid-guard.service ~/.config/systemd/user/
systemctl --user daemon-reload
# optional root fix:
sudo install -m 644 system/keepawake/hp-lid-keycodes.service /etc/systemd/system/
sudo systemctl enable --now hp-lid-keycodes.service
```

## Guard environment overrides (for testing)

`KEEPAWAKE_GUARD_LID_STATE`, `KEEPAWAKE_GUARD_NMCLI`,
`KEEPAWAKE_GUARD_POLL_INTERVAL`, `KEEPAWAKE_GUARD_WATCH_WINDOW`,
`KEEPAWAKE_GUARD_VERIFY_DELAY`, `KEEPAWAKE_GUARD_RETRY_DELAY`,
`KEEPAWAKE_GUARD_RESTORE_ATTEMPTS`.
