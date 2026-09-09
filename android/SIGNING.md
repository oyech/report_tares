# Android release signing

Release builds use `android/key.properties` and the keystore referenced by its
`storeFile` property. This project uses `android/signing/report-release.jks`
with the alias `report-release`. Both private files are ignored by Git and
restricted to the local owner.

Back up both files securely. Keep using this keystore for future updates;
creating a different key will not allow updates to an APK signed with this key.
Do not commit signing passwords or the keystore.

Build a universal APK from the project root:

```sh
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.
For a subsequent app version, set a higher build number in `pubspec.yaml` or
pass `--build-number N` with a value higher than the installed release.

Release builds fail when `android/key.properties` is missing, rather than
silently using Android's debug key.
