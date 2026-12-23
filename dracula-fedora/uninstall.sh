#!/bin/bash
# Removes Dracula. Any sleep block ends with it, so the computer sleeps as usual again.
set -uo pipefail

UUID=dracula-awake@local
EXT_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$UUID

dracula stop >/dev/null 2>&1
gnome-extensions disable "$UUID" 2>/dev/null
current=$(gsettings get org.gnome.shell enabled-extensions)
gsettings set org.gnome.shell enabled-extensions "$(echo "$current" | sed -E "s/'$UUID'(, )?//; s/, \]/]/")"
rm -rf "$EXT_DIR" "$HOME/.local/bin/dracula" "${XDG_CONFIG_HOME:-$HOME/.config}/dracula-awake"
echo "Dracula is removed. If its icon is still in the top bar, log out and back in."
