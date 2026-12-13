# Sakhi mobile

Run these commands here with Flutter 3.47.6 and a configured Android SDK or Xcode.

```sh
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run
```

`lib/main.dart` starts the app. Shared routing, permissions, storage and visual tokens live under `lib/core`. Features keep widgets in `presentation`, testable calculations in `domain` and persistence in `data`. The [contributor guide](../CONTRIBUTING.md) covers visual tests and the website.
