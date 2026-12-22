#!/bin/sh
# Runs as root. Lets a MacBook stay awake with the lid closed, only while Dracula keeps checking in.
#
# The app updates the modification time of "lease" every few seconds. While that is recent, sleep is off.
# When it gets old (the app stopped, quit, crashed or hung), normal sleep comes back.
# Nothing in the lease file is ever read, so the app can't make root run anything.

DIR=${DRACULA_DIR:-/Library/Application Support/Dracula}
PMSET=${DRACULA_PMSET:-/usr/bin/pmset}
IOREG=${DRACULA_IOREG:-/usr/sbin/ioreg}
TICK=${DRACULA_TICK:-3}
MAX_AGE=${DRACULA_MAX_AGE:-30}
MARK=$DIR/active        # present while the setting is ours, so another app's setting is left alone

restore() {
  [ -e "$MARK" ] || return 1
  "$PMSET" -a disablesleep 0 && rm -f "$MARK"
}

sleep_if_closed() {
  # Without this a closed MacBook could stay awake in a bag after the session ends.
  sleep 1
  state=$("$IOREG" -r -k AppleClamshellState -d 1)
  case $state in *'"AppleClamshellState" = Yes'*) ;; *) return ;; esac
  case $state in *'"AppleClamshellCausesSleep" = No'*) return ;; esac     # in use with an external display
  "$PMSET" sleepnow
}

trap 'restore; exit 0' TERM INT

while :; do
  age=$(( $(date +%s) - $(stat -f %m "$DIR/lease" 2>/dev/null || echo 0) ))
  if [ "$age" -ge -5 ] && [ "$age" -le "$MAX_AGE" ]; then
    if [ ! -e "$MARK" ]; then touch "$MARK" && { "$PMSET" -a disablesleep 1 || rm -f "$MARK"; }; fi
  elif restore; then
    sleep_if_closed
  fi
  sleep "$TICK" & wait $!
done
