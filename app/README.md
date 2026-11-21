# Sakhi (Flutter app)

Privacy-first menstrual-cycle tracker. Everything is computed and stored on
the device: no account, no cloud, no analytics, no ads.

See the repository [`README.md`](../README.md) for features, architecture,
verification results and known limits. This folder contains only the Flutter
app; research briefs live in [`../docs/`](../docs/).

## Run locally

Use Flutter 3.47.6 (Dart `^3.13.4`).

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter run
```

The SQLite3MultipleCiphers build hook in `pubspec.yaml` supplies the native
encryption library. `flutter test` runs unit, widget and golden screenshot
tests; four PDF-text tests skip when `pdftotext` is not installed.
