# Adding computer actions

An action is implemented in three places:

1. **Omarchy service:** add its authenticated handler in the plugin repository at
   `service/oma-connect-service.mjs`, inside `handleAction()`. Keep token
   validation before every operation, validate all arguments and return an
   `oma.action.response` using the incoming `requestId`.
2. **Flutter protocol client:** send the action through
   `lib/services/discovery_service.dart` (`requestAction`). Add a typed helper
   here if the action needs arguments or returns structured data.
3. **Connected screen:** add its control in
   `lib/screens/connected_computer_page.dart`; keep UI state and feedback in
   this screen or its controller, not in `main.dart`.

Never build a shell command by concatenating values from the phone. Prefer
fixed commands with argument arrays and validate all user-provided values.

## Available actions

The connected screen currently sends these action IDs:

- `lock.screen`
- `media.play-pause`, `media.previous`, and `media.next`
- `audio.volume.up`, `audio.volume.down`, and `audio.mute.toggle`
- `power.profile.power-saver`, `power.profile.balanced`, and
  `power.profile.performance`

The desktop service owns the allowlist and maps each ID to a fixed Omarchy or
MPRIS operation. Media control uses the first player available on the desktop's
session D-Bus. Audio volume actions use Omarchy's output-volume command so the
desktop volume display stays in sync.
Power profile actions call `omarchy powerprofiles set autodetect <profile>` so
the selected mode applies to the active power source and is remembered by
Omarchy.

## App layout

```text
lib/
├── main.dart                         # entry point
├── app.dart                          # MaterialApp and theme selection
├── models/discovered_computer.dart   # computer model
├── screens/                          # pairing and connected UI
├── services/                         # discovery protocol and saved pairing
├── theme/app_theme.dart              # palette and light/dark themes
└── widgets/omarchy_surface_background.dart
```
