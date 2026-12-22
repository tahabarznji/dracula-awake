<p align="center"><img src="assets/icon.png" width="180" alt="Dracula app icon"></p>

# Dracula

Your Mac stays up all night. Dracula is a small, free menu bar app that stops your Mac from going to sleep, even with the lid closed.

When he's awake, so is your Mac. When you see his coffin, your Mac can sleep as usual.

<p align="center"><img src="assets/panel.png" width="560" alt="The Dracula panel in light and dark mode"></p>

## Features

- Turn it on or off from the menu bar
- Stay awake for 1 to 24 hours, any number of minutes, or with no limit
- Keep working with the lid closed, and see when it is safe to close it
- Keep the screen on too, or let it turn off while the Mac keeps working
- Turns itself off at 20% battery when the Mac isn't plugged in
- On battery with the lid option on, turns itself off if the Mac gets too hot
- Can be started and stopped from the terminal, by scripts or coding agents
- Can start at login
- Makes no network connections and collects nothing

## Install

You need macOS 14 or later and Xcode.

```bash
git clone https://github.com/tahabarznji/dracula-awake.git
cd dracula-awake
./build.sh install
open /Applications/Dracula.app
```

Dracula has no window or Dock icon. Look for the coffin in the menu bar.

## Good to know

- **The lid option is new.** Try it with something unimportant first. It needs a small helper with admin rights. macOS asks for your password once, when you first turn on "Stay awake with the lid closed". Wait for the green "Ready" message before you close the lid.
- **Keep a closed, working Mac out of bags** and off soft surfaces. It needs air.
- Don't use the lid option together with another app that does the same. Both change one system setting.
- To check that it's working, turn it on and run `pmset -g assertions | grep Dracula`.

## Terminal

```bash
alias dracula=/Applications/Dracula.app/Contents/MacOS/Dracula
dracula start --hours 8      # or --minutes 90, or --no-limit
dracula status --json
dracula stop
```

`--json` prints one line, for example `{"awake":true,"lid_closed_ok":true,"ok":true,"remaining_seconds":28799}`. Exit codes: 0 done, 1 failed, 2 wrong arguments.

## How the lid helper stays safe

macOS has one system-wide setting that allows a closed lid. The helper, [`helper/dracula-lid.sh`](helper/dracula-lid.sh), turns it on only while the app checks in every few seconds. If the app stops, quits, crashes or hangs, normal sleep returns within about 30 seconds. The helper never runs anything the app sends it.

"Remove lid helper" in the panel deletes it again. Do that before you delete the app.

## Develop

```bash
swift test                                     # run the tests
helper/test.sh                                 # test the lid helper, without admin rights
./build.sh                                     # build dist/Dracula.app
swift tools/make-icon.swift assets/icon.svg assets/icon.png
```

Dracula is written in Swift and SwiftUI and uses macOS power assertions, the same system feature behind the `caffeinate` command. It is not related to the Dracula colour theme.

## License

[MIT](LICENSE)
