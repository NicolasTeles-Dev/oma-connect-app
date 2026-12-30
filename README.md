# Oma Connect for Android

Oma Connect is the Android companion app for the Oma Connect Omarchy plugin.
It helps you connect to your desktop on the local network and control common
desktop tasks from your phone.

The companion app is Android-only and is maintained separately from the Omarchy
plugin. There is no iOS app. The app source repository is
[NicolasTeles-Dev/oma-connect-app](https://github.com/NicolasTeles-Dev/oma-connect-app).

## What you can do

- See whether the desktop is online and when it last confirmed the connection.
- View desktop output volume, mute state, and active power profile.
- Choose an MPRIS media player and control playback.
- Adjust or mute desktop audio, set a power profile, and lock the desktop.
- Manually send plain text between the phone and desktop clipboard (up to 8 KB).
- Reconnect after a local network address change and remove a saved pairing,
  revoking the desktop token when the desktop is reachable.
- Choose and save one of seven app themes from the **Settings** tab:
  Tokyo Night, Catppuccin, Everforest, Gruvbox, Nord, Osaka Jade, or Latte.

## Requirements

- An Omarchy desktop with the Oma Connect plugin enabled.
- An Android phone and desktop that can communicate on the same local network.
- The plugin's UDP discovery port `45454` and TLS control port `45455` allowed
  inbound to the desktop from that local network.
- A plugin/service that supports Oma Connect protocol version 2.

Do not expose either port to the public internet. See the plugin README for
firewall examples and desktop installation details.

## Connect to a desktop

1. Open the Oma Connect panel on the desktop and turn on **Pairing mode**.
2. In the app, turn on **Search from this phone**, search for computers, and
   choose your desktop.
3. Compare the SHA-256 certificate fingerprint shown in the app with the one
   shown in the desktop panel. Confirm the match in the app.
4. Enter the six-digit code from the desktop panel and tap **Connect**.

The code expires after five minutes and can be used once. The fingerprint check
establishes the desktop identity for TLS; the app pins that certificate for
later connections. If the fingerprint changes, stop and compare the new value
on the desktop before pairing again.

## Connection behavior

The app confirms connectivity with a heartbeat while it is open. Android can
pause the app in the background, so the desktop may show the phone as offline
after 30 seconds. Returning to the app sends a new heartbeat. The app also
rediscovers the paired desktop if its local network address changes.

The pairing token is encrypted with Android Keystore backed storage. Desktop
control traffic uses TLS; local UDP discovery only advertises the desktop name,
address, and public certificate fingerprint. No cloud service is used.

Clipboard transfer is explicit: tap **Phone → desktop** or **Desktop → phone**.
The app does not watch or synchronize clipboard changes automatically.

## Development

This directory contains the Android app project. On a development machine with
Flutter and Android tooling installed:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

See [`docs/actions.md`](docs/actions.md) for the protocol and action list, and
[`docs/release-android.md`](docs/release-android.md) for Android release
preparation.
