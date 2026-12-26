# Oma Connect

Flutter companion app for pairing with the Oma Connect Omarchy plugin and
sending authenticated computer actions. The connected screen includes media
transport, output volume, mute, and screen-lock controls.

The visual style uses a dark blue palette, fine grid lines, geometric outlines,
and monospaced system labels, defined in `lib/theme/app_theme.dart` and
`lib/widgets/omarchy_grid_background.dart`.

## Pair with an Omarchy computer

1. Install and enable the Oma Connect Omarchy plugin.
2. Open its bar panel and turn on **Pairing mode**.
3. In the app, enable pairing mode, search for computers, and select yours.
4. Enter the six-digit code shown in the computer's panel and tap **Connect**.

The computer's code expires after five minutes and is single-use. Pairing and
authenticated messages currently travel over the local network without
transport encryption; use a trusted private network.

## Development

Run locally with `flutter pub get` and `flutter run`. See
[`docs/actions.md`](docs/actions.md) for the action protocol and where to add
new actions.
