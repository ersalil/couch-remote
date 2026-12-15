# 🛋 Couch Remote

**Control your Mac from your phone's browser. No app on the phone, no account, one command on the Mac.**

Watching something on your MacBook from the bed or the couch? Pause, skip 10 seconds, drag to seek, change the volume and brightness, or use your phone as a trackpad and keyboard.

## Start (10 seconds)

1. On your Mac, open **Terminal** and paste:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/ersalil/couch-remote/main/install.sh | sh
   ```

2. A QR code appears. Scan it with your phone camera (phone on the **same Wi-Fi**).
3. That's it. Tip: in Chrome or Safari on the phone, use **Add to Home screen**.

The first time, macOS asks you to allow **Terminal** under *System Settings → Privacy & Security → Accessibility*. This is needed for the mouse, keys and play/pause. Volume and brightness work without it.

## What's on the remote

| Remote | Trackpad | Keyboard |
|---|---|---|
| Play/pause dial: tap the ring to skip, spin it to scrub | 1 finger moves, tap clicks, double-tap double-clicks | Type text and send it to the Mac |
| Netflix/Prime mode (← →) or YouTube mode (J / L) | 2-finger scroll, 2-finger tap right-clicks | Arrows, Esc, Tab, Enter, ⌫ |
| Previous / next track, fullscreen, space | Hold button for drag-and-drop | ⌘Tab app switcher, fullscreen |
| Volume and brightness sliders, mute, screen off | Speed setting | |

## Bed lock (no more blanket presses)

Lying in bed, legs and blankets press the phone. Tap 🔒, or just leave the phone alone for 30 seconds, and the remote locks itself:

- The screen goes pure black and **ignores every touch**: legs, blankets, palms, several fingers at once.
- **Slide right** to unlock. **Slide left** to play/pause without unlocking.
- A slide only counts when one finger starts on the handle and goes most of the way. A second touch cancels it.
- The phone screen stays on, so you don't need to unlock the phone mid-show. Auto-lock time is in Settings.

## How it works

- `couch` is one ~500 KB program (Swift, Apple silicon and Intel, macOS 12+). It runs a small web server on your Mac and shows a QR code.
- Your phone opens that page over your **local Wi-Fi**. Nothing goes through the internet or any server of ours. It works with the internet off.
- The QR link contains a random key. Anyone on your Wi-Fi without the key gets a lock page.
- While it's running, the Mac won't fall asleep from inactivity. Press **Ctrl+C** or close the window to stop it.

## Safety notes

- Accessibility permission is granted to **Terminal** as a whole. If you'd rather not leave it on, switch it off again in System Settings after you're done.
- The phone talks to the Mac over plain HTTP on your home network. Don't use it on public/café Wi-Fi.

## Uninstall

```sh
rm -rf ~/Library/Application\ Support/CouchRemote
```
Then turn off Terminal under *Privacy & Security → Accessibility* if you like.

## Build from source

```sh
./build.sh        # needs Xcode command line tools → dist/couch
./dist/couch
```

MIT licensed.
