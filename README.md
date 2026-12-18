# Backdrop

A minimal macOS menu bar app that plays a looping video as your desktop wallpaper,
behind the desktop icons. Swift + AppKit + AVFoundation, no dependencies. macOS 14+.

![Backdrop playing a video wallpaper, with its menu open](docs/demo.gif)

## Download

1. Download `Backdrop-1.0.zip` from the
   [latest release](https://github.com/TheDivic/Backdrop/releases/latest) and unzip it.
2. Move `Backdrop.app` to `/Applications`.
3. Open it. Backdrop is not notarized by Apple, so macOS blocks the first launch.
   Go to **System Settings → Privacy & Security**, scroll down and click
   **Open Anyway**. Or remove the quarantine flag from a terminal, then open it:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Backdrop.app
   ```

The app is a universal binary (Apple silicon and Intel) and needs macOS 14 or later.
Look for its icon in the menu bar: there is no Dock icon.

## Build from source

Requires the Xcode Command Line Tools (`xcode-select --install`).

```sh
./build.sh
```

This builds in release mode and produces an ad-hoc signed, universal
`build/Backdrop.app`. `./build.sh --zip` also packages it as `build/Backdrop-1.0.zip`.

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

## Install a source build into /Applications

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
