#!/usr/bin/env bash
# One-time install of Chrome Remote Desktop on this PC. Needs your sudo password.
set -e
DEB="$HOME/Downloads/chrome-remote-desktop_current_amd64.deb"
LIBDEB="$HOME/Downloads/libxtst6_1.2.5-1ubuntu0.1_amd64.deb"
if [ ! -f "$LIBDEB" ]; then
  echo "Missing $LIBDEB"
  exit 1
fi
if [ ! -f "$DEB" ]; then
  echo "Missing $DEB"
  echo "Download: https://dl.google.com/linux/direct/chrome-remote-desktop_current_amd64.deb"
  exit 1
fi
# Chrome Remote Desktop 159 requires libxtst6 >= 2:1.2.5; Ubuntu 24.04 ships 2:1.2.3.
# This compatible newer package is from Ubuntu 26.04 and has the same dependencies.
sudo apt-get update
sudo apt-get install -y openbox x11-utils
sudo apt-get install -y "$LIBDEB"
sudo apt-get install -y "$DEB"
echo
echo "Installed. Next: open https://remotedesktop.google.com/headless in Edge/Chrome,"
echo "sign in with your Google account, choose 'Set up via SSH' / 'Begin', copy the"
echo "command shown and run it in a terminal. When it asks, set a PIN (6+ digits)."
echo "Then open https://remotedesktop.google.com/access from any device."
