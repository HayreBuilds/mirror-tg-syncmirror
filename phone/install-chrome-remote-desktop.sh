#!/usr/bin/env bash
# One-time install of Chrome Remote Desktop on this PC. Needs your sudo password.
set -e
DEB="$HOME/Downloads/chrome-remote-desktop_current_amd64.deb"
if [ ! -f "$DEB" ]; then
  echo "Missing $DEB"
  echo "Download: https://dl.google.com/linux/direct/chrome-remote-desktop_current_amd64.deb"
  exit 1
fi
sudo apt-get update
sudo apt-get install -y "$DEB"
echo
echo "Installed. Next: open https://remotedesktop.google.com/headless in Edge/Chrome,"
echo "sign in with your Google account, choose 'Set up via SSH' / 'Begin', copy the"
echo "command shown and run it in a terminal. When it asks, set a PIN (6+ digits)."
echo "Then open https://remotedesktop.google.com/access from any device."
