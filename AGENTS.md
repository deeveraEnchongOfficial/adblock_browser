# AdBlock Browser

Flutter Android browser with EasyList-based ad blocking, popup/tab-ad suppression,
cosmetic filtering, reader mode, and per-site controls.

## Commands

- Test: `flutter test`
- Lint: `flutter analyze`
- Build: `flutter build apk --debug`
- Run: `flutter run` (Android device/emulator only)

## Notes

- **AGP is pinned to 8.13.0** in `android/settings.gradle.kts` because
  `flutter_inappwebview_android` 1.1.3 (latest stable) uses
  `getDefaultProguardFile('proguard-android.txt')`, removed in AGP 9.
  When a fixed plugin release lands, move back to AGP 9.x.
- `applicationId` is `com.example.adblockbrowser` — change before distribution.
- Design doc + plan: `docs/superpowers/specs/`, `docs/superpowers/plans/`.
- Phase 2 (planned, not built): local-VPN DNS blocking via Kotlin `VpnService`.

## Architecture map

- `lib/adblock/` — EasyList parser, matching engine, filter-list manager
- `lib/browser/` — tab model/manager, navigation guard, WebView wiring, reader mode
- `lib/data/` — sqflite DAOs, settings store
- `lib/ui/` — browser shell + feature screens
- `assets/filters/default_filters.txt` — bundled EasyList-format subset
- `assets/js/reader_extractor.js` — readability-lite injected for reader mode
