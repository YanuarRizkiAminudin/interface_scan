# InterfaceScan

InterfaceScan supports screenshot-based UI evaluation and redesign for Digital Image Processing, Human–Computer Interaction, and Design Methods. It runs on Android using Flutter with native Android integrations for OpenCV and ML Kit. The evaluation workflow starts locally. Gemini requests require configuration and explicit consent.

## Build and verify

The recovery environment uses Flutter 3.38.3, Dart 3.10.1, Android SDK 36, the Android Studio JDK, and the Gradle wrapper.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter test integration_test/android_analysis_test.dart -d emulator-5554
```

The debug APK is generated at `build/app/outputs/flutter-apk/app-debug.apk`.

- [Architecture](docs/ARCHITECTURE.md)
- [Methodology](docs/METHODOLOGY.md)
- [Test results](docs/TEST_RESULTS.md)
- [Android demonstration](docs/DEMO_GUIDE.md)
- [Known limitations](docs/KNOWN_LIMITATIONS.md)
