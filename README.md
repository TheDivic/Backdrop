# Backdrop

A minimal macOS menu bar app that plays a looping video as your desktop wallpaper,
behind the desktop icons. Swift + AppKit + AVFoundation, no dependencies. macOS 14+.

![Backdrop playing a video wallpaper, with its menu open](docs/demo.gif)

## Build

Requires the Xcode Command Line Tools (`xcode-select --install`).

```sh
./build.sh
```

This builds in release mode and produces an ad-hoc signed `build/Backdrop.app`.

## Run

```sh
open build/Backdrop.app
```

Backdrop has no Dock icon. Use the menu bar icon to choose a video, pause, mute,
toggle Pause on Battery or Launch at Login, and quit. The chosen video is remembered
between launches.

For quick testing you can pass a video path directly (not saved):

```sh
./build/Backdrop.app/Contents/MacOS/Backdrop ~/Movies/clip.mp4
```

## Install into /Applications

Quit Backdrop first, then:

```sh
./build.sh
rm -rf /Applications/Backdrop.app
cp -R build/Backdrop.app /Applications/
open /Applications/Backdrop.app
```

Turn on **Launch at Login** from the copy in /Applications, so the login item points
there and not at `build/`. After rebuilding and reinstalling, toggle it off and on
once if it stops launching at login.

## Power saving

Playback pauses automatically while the desktop is fully covered (e.g. fullscreen
apps), the screen is locked, the displays are asleep, or, if enabled, the Mac is on
battery. It resumes when the condition clears, unless you paused it from the menu.

## Files

- `Sources/Backdrop/main.swift`: app entry point (menu bar only, no Dock icon)
- `Sources/Backdrop/AppDelegate.swift`: menu bar item, video picker, Launch at Login
- `Sources/Backdrop/WallpaperController.swift`: looping player, one window per screen, pause logic
- `Sources/Backdrop/WallpaperWindow.swift`: borderless desktop-level window
- `Sources/Backdrop/PowerMonitor.swift`: lock, display sleep and battery detection
- `Sources/Backdrop/VideoBookmark.swift`: remembers the chosen video
- `build.sh`: builds and packages `Backdrop.app`

## License

MIT. See [LICENSE](LICENSE).
