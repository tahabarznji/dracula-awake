<p align="center"><img src="assets/icon.png" width="180" alt="Dracula app icon"></p>

# Dracula

Your Mac stays up all night. Dracula is a small, free menu bar app that stops your Mac from going to sleep.

When he's awake, so is your Mac. When you see his coffin, your Mac can sleep as usual.

## Features

- Turn it on or off from the menu bar
- Stay awake for 30 minutes, 1 hour, 2 hours, any number of minutes, or until you stop it
- Keep the screen on too, or let it turn off while the Mac keeps working
- Turns itself off at 20% battery when the Mac isn't plugged in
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

- **Closing the lid still puts a MacBook to sleep**, unless it is plugged in and connected to an external display. Dracula only prevents the sleep that happens when nobody is using the Mac.
- To check that it's working, turn it on and run `pmset -g assertions | grep Dracula`.

## Develop

```bash
swift test                                     # run the tests
./build.sh                                     # build dist/Dracula.app
swift tools/make-icon.swift assets/icon.png    # redraw the app icon
```

Dracula is written in Swift and SwiftUI and uses macOS power assertions, the same system feature behind the `caffeinate` command. It is not related to the Dracula colour theme.

## License

[MIT](LICENSE)
