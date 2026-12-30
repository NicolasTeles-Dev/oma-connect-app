# Android release checklist

Oma Connect currently ships only for Android. For direct downloads from the
website, build a signed release APK. Use an App Bundle only when publishing
through Google Play.

1. Set `version` in `pubspec.yaml`, then run `flutter pub get`.
2. Create an Android upload key and store it outside the repository. Never
   commit the key or its passwords.
3. Configure the release signing block in `android/app/build.gradle.kts` with
   the key path and passwords supplied through environment variables or a
   private `android/key.properties` file. Add the private file and keystore to
   `.gitignore` before saving either one.
4. Run `flutter analyze` and `flutter build apk --release` on an Android build
   machine with a writable Flutter SDK. The signed APK is written to
   `build/app/outputs/flutter-apk/app-release.apk`.
5. Copy the APK to `oma-connect-site/public/oma-connect.apk` to make the
   website's download button serve that release. Keep the APK out of the app
   source repository unless you intend to version release binaries there.
6. Test discovery, first fingerprint comparison, reconnect after DHCP changes,
   revoke while online/offline, and controls against the target Omarchy host.

The current `android/app/build.gradle.kts` does not configure release signing.
Until that signing block is configured, a release build is not ready to publish
as an installable APK. Keep a backup of the signing key: future app updates
must be signed with the same key.

The desktop plugin and app must use the same Oma Connect protocol version. The
current TLS transport and SHA-256 certificate pin require protocol version 2.

The current Flutter toolchain targets Android API 36. If the project later
targets API 37, add Android's `ACCESS_LOCAL_NETWORK` runtime permission and
handle denial before using broadcast discovery or opening desktop TCP
connections. The API 37 permission must not be requested while targeting API 36
or lower.
