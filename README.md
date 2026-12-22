# ecom

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Android release build

Build the Play Store bundle with Dart obfuscation enabled and retain the symbol
files needed to decode release crash reports:

```powershell
flutter build appbundle --release --obfuscate --split-debug-info=artifacts/symbols/android-1.0.3-4
```

Archive `artifacts/symbols/android-1.0.3-4` with the matching release. Each new
release should use a fresh symbol directory so its symbols stay paired with that build.
The Android release build also runs R8 shrinking and obfuscation using
`android/app/proguard-rules.pro`.
