# Dracula for Fedora

Your computer stays up all night. This is a GNOME port of [Dracula](https://github.com/tahabarznji/dracula-awake), a small macOS menu bar app that stops the computer from going to sleep, even with the lid closed.

When he's awake, so is your computer. When you see his coffin in the top bar, it can sleep as usual.

## Features

- Turn it on or off from the top bar
- Stay awake for 1 to 24 hours, any number of minutes, or with no limit
- Keep working with the lid closed, and see when it is safe to close it
- Keep the screen on too, or let it turn off while the computer keeps working
- Turns itself off at 20% battery when the computer isn't plugged in
- On battery with the lid option on, turns itself off if the computer gets too hot (90 °C)
- Can be started and stopped from the terminal, by scripts or coding agents
- Makes no network connections and collects nothing

## Install

Fedora Workstation with GNOME 47 to 51.

```bash
./install.sh
```

Then log out and back in once. GNOME on Wayland loads new extensions only at login. Look for the coffin in the top bar.

To remove it: `./uninstall.sh`

## Good to know

- **The lid option needs no password.** On macOS, Dracula installs a helper with admin rights. On Fedora, systemd-logind lets any logged-in user block sleep and the lid switch, and drops the block by itself if GNOME Shell quits or crashes.
- **Wait for the green "Ready" message before you close the lid.** It appears once logind confirms the block.
- **Keep a closed, working laptop out of bags** and off soft surfaces. It needs air.
- Closing the lid still locks the screen. Dracula keeps running on the lock screen, but hides its icon there.
- To check that it's working, turn it on and run `systemd-inhibit --list | grep Dracula`.
- "Start at login" from the Mac version isn't needed: the extension loads at every login. It always starts off.

## Terminal

```bash
dracula start --hours 8      # or --minutes 90, or --no-limit
dracula status --json
dracula stop
```

`--json` prints one line, for example `{"awake":true,"lid_closed_ok":true,"ok":true,"remaining_seconds":28799}`. Exit codes: 0 done, 1 failed, 2 wrong arguments.

`dracula` is installed in `~/.local/bin`, which Fedora puts on your `PATH`.

## How it works

| macOS original | Fedora port |
| --- | --- |
| Menu bar app in SwiftUI | GNOME Shell extension (`extension/`) |
| IOKit power assertion | logind `sleep:idle` block, plus a gnome-session inhibit for idle suspend and screen blanking |
| Root helper that sets `SleepDisabled` | logind `handle-lid-switch` block, no root needed |
| IOKit battery info | `/sys/class/power_supply` |
| macOS thermal state | `/sys/class/thermal` |
| Distributed notifications + state file | Session D-Bus service `local.DraculaAwake` |

## Development

```bash
gjs -m tests/keeper.test.js                 # timer, battery, heat and lid rules
python3 -m unittest discover -s tests       # terminal command parsing
python3 tools/make_theme.py                 # rebuild artwork and stylesheets
journalctl -f -o cat /usr/bin/gnome-shell   # watch the extension's log
```

After changing the extension, run `./install.sh` again and log out and back in.

The artwork, colours and wording come from the original app. MIT licensed, like the original.
