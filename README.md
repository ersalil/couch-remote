# 🛋 Couch Remote

**Control your Mac from your phone's browser. No app on the phone, no account, one command on the Mac.**

🌐 **Website:** https://ersalil.github.io/couch-remote/

Watching something on your MacBook from the bed or the couch? Pause, skip 10 seconds, drag to seek, change the volume and brightness, or use your phone as a trackpad and keyboard.

## Get it

### Option 1: the Mac app (easiest)

**[⬇️ Download Couch Remote for Mac](https://github.com/ersalil/couch-remote/releases/latest/download/CouchRemote.dmg)**: open the file and drag **Couch Remote** into Applications.

It lives in your menu bar (the sofa icon). The first time it opens, it shows a QR code. Scan it with your phone camera (phone on the **same Wi-Fi**) and you're in. Tick *Open at login* and it's always ready.

> **First open:** Couch Remote is free and not (yet) signed with a paid Apple developer certificate, so macOS asks before opening it.
> Open it once. When macOS says it can't verify the app, go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.
> To skip that step, install the app from Terminal instead:
> ```sh
> curl -fsSL https://raw.githubusercontent.com/ersalil/couch-remote/main/install.sh | sh -s -- app
> ```

### Option 2: one Terminal command (nothing installed)

```sh
curl -fsSL https://raw.githubusercontent.com/ersalil/couch-remote/main/install.sh | sh
```
A QR code appears right in Terminal. Close the window to stop.

### One permission

For the mouse, keys and play/pause, macOS asks you to allow Couch Remote (or Terminal) under *System Settings → Privacy & Security → Accessibility*. Volume and brightness work without it. Tip: on your phone, use **Add to Home screen**.

## Bed lock (no more blanket presses)

Lying in bed, legs and blankets press the phone. Tap 🔒, or just leave the phone alone for 30 seconds, and the remote locks itself:

- The screen goes pure black and **ignores every touch**: legs, blankets, palms, several fingers at once.
- **Slide right** to unlock. **Slide left** to play/pause without unlocking.
- A slide only counts when one finger starts on the handle and goes most of the way. A second touch cancels it.
- The phone screen stays on, so you don't need to unlock the phone mid-show. Auto-lock time is in Settings.

## How it works

- The app (or the `couch` Terminal tool) is a small native Swift program for Apple silicon and Intel, macOS 12+. It runs a tiny web server on your Mac and shows a QR code.
- Your phone opens that page over your **local Wi-Fi**. Nothing goes through the internet or any server of ours. It works with the internet off.
- The QR link contains a random key. Anyone on your Wi-Fi without the key gets a lock page.
- While it's running, the Mac won't fall asleep from inactivity. Press **Ctrl+C** or close the window to stop it.

## Safety notes

- Accessibility permission is granted to **Terminal** as a whole. If you'd rather not leave it on, switch it off again in System Settings after you're done.
- The phone talks to the Mac over plain HTTP on your home network. Don't use it on public/café Wi-Fi.

## Uninstall

Quit it from the menu bar, drag **Couch Remote** from Applications to the Trash, then run:
```sh
rm -rf ~/Library/Application\ Support/CouchRemote
```
You can also remove it from *Privacy & Security → Accessibility*.

## Build from source

```sh
swift tools/make-icon.swift assets/icon-1024.png   # only if you change the icon
./build.sh   # needs Xcode command line tools → dist/: couch, Couch Remote.app, CouchRemote.dmg
```

MIT licensed.
