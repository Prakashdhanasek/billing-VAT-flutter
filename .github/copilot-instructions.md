# Copilot Instructions for AI Agents

## Project Overview
- **Type:** Flutter mobile application
- **Root Entry:** `lib/main.dart` (see `MyApp` and `MyHomePage`)
- **UI Structure:** Modular, with screens in `lib/views/`, widgets in `lib/widgets/`, and shared resources in `lib/utils/`.
- **Navigation:** Uses Flutter's `Navigator` and custom navigation flows (see `BottomNavigationScreen`).
- **Assets:** Managed in `assets/` and referenced via `lib/utils/app_assets.dart`.

## Key Patterns & Conventions
- **Custom AppBar:** Use `CustomAppBar` from `lib/widgets/custom_app_bar.dart` for consistent top bars. Supports custom actions, back button, and callbacks.
- **Screen Organization:**
  - Major screens: `lib/views/` (e.g., `masters/items_screen.dart`)
  - Widgets: `lib/widgets/` (e.g., `custom_button.dart`, `custom_drawer.dart`)
  - Utilities: `lib/utils/` (e.g., `app_colors.dart`, `app_text_styles.dart`)
- **Assets:** Reference images and icons via static fields in `AppAssets` (`lib/utils/app_assets.dart`).
- **Navigation:** Use `Navigator.push` for screen transitions. Some screens use callbacks for navigation logic.
- **Testing:**
  - Widget tests in `test/widget_test.dart` using `flutter_test`.
  - Run tests with `flutter test`.

## Developer Workflows
- **Build:**
  - Android: `flutter build apk`
  - iOS: `flutter build ios`
- **Run:**
  - `flutter run` (auto-hot reload supported)
- **Test:**
  - `flutter test` (see `test/widget_test.dart` for examples)
- **Debug:**
  - Use IDE (Android Studio, VS Code) or `flutter run --debug`.

## Integration Points
- **Platform Channels:**
  - Android: `android/app/src/main/kotlin/.../MainActivity.kt`
  - iOS: `ios/Runner/AppDelegate.swift`
- **Plugin Registration:**
  - iOS: `Runner-Bridging-Header.h` and `GeneratedPluginRegistrant`

## Project-Specific Notes
- **AppBar Pattern:** Always use `CustomAppBar` for new screens unless a strong reason exists.
- **Asset Management:** Add new images to `assets/` and register in `AppAssets`.
- **Screen Navigation:** Prefer named routes or explicit `Navigator.push` with clear context.
- **Testing:** Follow the pattern in `test/widget_test.dart` for widget tests.

## References
- [lib/main.dart](../lib/main.dart)
- [lib/widgets/custom_app_bar.dart](../lib/widgets/custom_app_bar.dart)
- [lib/utils/app_assets.dart](../lib/utils/app_assets.dart)
- [test/widget_test.dart](../test/widget_test.dart)

---

Update this file as new conventions or workflows emerge. For questions, check the README or key files above.