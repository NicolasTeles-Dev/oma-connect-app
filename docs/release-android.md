# Android release checklist

Oma Connect currently ships only for Android. Build a signed release APK or
App Bundle with a release key stored outside both project directories.

1. Set `version` in `pubspec.yaml`, then run `flutter pub get` and
   `flutter analyze`.
2. Create or use the organization's Android signing key. Never commit the key
   or its passwords.
3. Configure the Android Gradle release signing block using environment-backed
   Gradle properties or a private `key.properties` file ignored by Git.
4. Run `flutter test` and `flutter build appbundle --release` on an Android
   build machine with a writable Flutter SDK.
5. Test discovery, first fingerprint comparison, reconnect after DHCP changes,
   revoke while online/offline, and controls against the target Omarchy host.

The desktop plugin and app must use the same Oma Connect protocol version. The
current TLS transport and SHA-256 certificate pin require protocol version 2.

The current Flutter toolchain targets Android API 36. If the project later
targets API 37, add Android's `ACCESS_LOCAL_NETWORK` runtime permission and
handle denial before using broadcast discovery or opening desktop TCP
connections. The API 37 permission must not be requested while targeting API 36
or lower.
