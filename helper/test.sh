#!/bin/sh
# Tests the lid helper with stand-ins for pmset and ioreg, so no admin rights are needed and nothing changes on this Mac.
set -eu
HELPER="$(cd "$(dirname "$0")" && pwd)/dracula-lid.sh"
T=$(mktemp -d); PID=
trap 'kill $PID 2>/dev/null || true; rm -rf "$T"' EXIT
printf '#!/bin/sh\necho "$*" >> "%s/log"\n' "$T" > "$T/pmset"
printf '#!/bin/sh\ncat "%s/lid"\n' "$T" > "$T/ioreg"
: > "$T/log"; chmod +x "$T/pmset" "$T/ioreg"
echo '"AppleClamshellState" = Yes "AppleClamshellCausesSleep" = Yes' > "$T/lid"
expect() { got=$(tr '\n' ',' < "$T/log" 2>/dev/null || true); [ "$got" = "$2" ] || { echo "FAIL $1: got '$got', wanted '$2'"; exit 1; }; echo "ok   $1"; }
run() { DRACULA_DIR=$T DRACULA_PMSET=$T/pmset DRACULA_IOREG=$T/ioreg DRACULA_TICK=0.2 DRACULA_MAX_AGE=2 "$HELPER" & PID=$!; }

run; sleep 1;                       expect "does nothing without a session" ""
touch "$T/lease"; sleep 1;          expect "turns sleep off once" "-a disablesleep 1,"
sleep 5;                            expect "restores and sleeps when the app stops checking in" "-a disablesleep 1,-a disablesleep 0,sleepnow,"
: > "$T/log"; echo '"AppleClamshellState" = No' > "$T/lid"
touch "$T/lease"; sleep 1; touch -t 200001010000 "$T/lease"; sleep 2
                                    expect "does not force sleep with the lid open" "-a disablesleep 1,-a disablesleep 0,"
: > "$T/log"; touch "$T/lease"; sleep 1; kill $PID; sleep 1
                                    expect "restores when the helper is stopped" "-a disablesleep 1,-a disablesleep 0,"
: > "$T/log"; touch "$T/lease"; run; sleep 1; kill -9 $PID; sleep 2; run; sleep 1
                                    expect "restores after the helper itself was killed" "-a disablesleep 1,-a disablesleep 0,"
