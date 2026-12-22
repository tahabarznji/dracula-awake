#!/bin/sh
# Runs as root, after macOS asks for an admin password.
#   install.sh install <user>     install.sh remove
set -eu
LABEL=io.github.tahabarznji.dracula-lid
TOOL=/Library/PrivilegedHelperTools/dracula-lid
PLIST=/Library/LaunchDaemons/$LABEL.plist
DIR="/Library/Application Support/Dracula"

# Stopping the helper also restores normal sleep.
launchctl bootout "system/$LABEL" 2>/dev/null || true

case ${1:-} in
install)
  id -u "$2" >/dev/null
  mkdir -p /Library/PrivilegedHelperTools "$DIR"
  chown root:wheel "$DIR"; chmod 755 "$DIR"
  # Only the lease belongs to the user. An old time means "not active".
  rm -f "$DIR/lease"; touch -t 200001010000 "$DIR/lease"; chown "$2" "$DIR/lease"; chmod 644 "$DIR/lease"
  install -o root -g wheel -m 755 "$(dirname "$0")/dracula-lid.sh" "$TOOL"
  cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$TOOL</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
</dict></plist>
PLIST
  chown root:wheel "$PLIST"; chmod 644 "$PLIST"
  # A just-stopped service can need a moment before it can be started again.
  for _ in 1 2 3 4 5; do launchctl bootstrap system "$PLIST" 2>/dev/null && exit 0; sleep 1; done
  launchctl bootstrap system "$PLIST"
  ;;
remove)
  if [ -e "$DIR/active" ]; then /usr/bin/pmset -a disablesleep 0; fi
  rm -f "$PLIST" "$TOOL" "$DIR/lease" "$DIR/active"
  rmdir "$DIR" 2>/dev/null || true
  ;;
*) echo "usage: install.sh install <user> | remove" >&2; exit 2 ;;
esac
