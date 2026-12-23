#!/bin/bash
# Installs Dracula for the current user: the GNOME Shell extension and the `dracula` terminal command.
# Needs no admin rights.
set -euo pipefail

UUID=dracula-awake@local
HERE=$(cd "$(dirname "$0")" && pwd)
EXT_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$UUID
BIN_DIR=$HOME/.local/bin

if ! command -v gnome-shell >/dev/null; then
    echo "Dracula needs GNOME Shell, which Fedora Workstation uses." >&2
    exit 1
fi

rm -rf "$EXT_DIR"
mkdir -p "$EXT_DIR" "$BIN_DIR"
cp -r "$HERE/extension/." "$EXT_DIR/"
install -m 755 "$HERE/bin/dracula" "$BIN_DIR/dracula"
echo "Installed the extension to $EXT_DIR"
echo "Installed the command to $BIN_DIR/dracula"

# Turn the extension on. If GNOME hasn't loaded it yet, add it to the list it loads at login.
if ! gnome-extensions enable "$UUID" 2>/dev/null; then
    current=$(gsettings get org.gnome.shell enabled-extensions)
    if [[ $current != *"'$UUID'"* ]]; then
        if [[ $current == "@as []" || $current == "[]" ]]; then
            gsettings set org.gnome.shell enabled-extensions "['$UUID']"
        else
            gsettings set org.gnome.shell enabled-extensions "${current%]}, '$UUID']"
        fi
    fi
fi
if [[ $(gsettings get org.gnome.shell disable-user-extensions) == true ]]; then
    echo "Note: GNOME extensions are switched off. Turn them on in the Extensions app to use Dracula."
fi

if gnome-extensions info "$UUID" 2>/dev/null | grep -qE 'State: (ACTIVE|ENABLED)'; then
    echo "Dracula is running. Look for the coffin in the top bar."
else
    echo
    echo "Log out and back in once. GNOME on Wayland loads new extensions only at login."
    echo "Then look for the coffin in the top bar."
fi
