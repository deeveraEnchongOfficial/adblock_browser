# AdBlock Browser — Design Doc

## Intent

A full-featured Android web browser in Flutter whose core value is aggressive ad blocking:

- **Network-level blocking inside the browser** — requests to ad/tracker domains never leave the WebView.
- **Popup/tab-ad suppression** — `window.open` calls and tab-creation not triggered by a user gesture are blocked (the main annoyance on streaming/download sites).
- **(Phase 2)** Optional local-VPN DNS blocking for system-wide coverage.

Target user: someone who browses ad-heavy sites on Android and is tired of popups that hijack new tabs.

## Goals

- Usable daily-driver browser: tabs, bookmarks, history, downloads, incognito.
- EasyList/EasyPrivacy-compatible filter engine with HTTP-updatable lists.
- Cosmetic filtering (element hiding) to collapse ad containers.
- Per-site allowlist, custom user rules, blocked-request stats.
- Reader mode, per-site script/image blocking toggles.
- Android only for now. Flutter project structure keeps iOS possible later.

## Non-goals (Phase 1)

- Local VPN / DNS-layer blocking (Phase 2, separate plan).
- iOS, desktop, tablet-specific layouts.
- Sync, accounts, cloud backup.
- Play Store polish (signing, store listing) — debug/dev build is the deliverable.

## Anti-goals (failure even if it "works")

- Breaking normal browsing: over-blocking legit redirects, CDNs, or page navigations.
- Popup blocking that eats user-intended new tabs (links tapped with finger must always open).
- A browser that reloads/loses tabs on every app switch.

## Constraints

- Flutter stable, Dart 3, Android SDK via `flutter_inappwebview` (Android WebView).
- No Play-Store-rejected APIs; INTERNET permission is all we need for Phase 1.
- Filter lists ship as assets (EasyList subset format) and update over HTTP.
- Application ID `com.example.adblockbrowser` (change before any distribution).

## Approaches considered

1. **Phased: browser+WebView blocking first, VPN later (CHOSEN).** The VPN layer is an independent native subsystem; the WebView layer alone blocks 100% of in-browser ads including popup tabs. Fastest path to a working product.
2. **Everything in one plan.** Rejected: VpnService requires a Kotlin module with no mature Flutter plugin; a VPN bug would stall the whole project.
3. **VPN-only.** Rejected: doesn't give a browser, and misses cosmetic filtering entirely.

### Blocking mechanics (chosen)

- `InAppWebView.shouldInterceptRequest` → Dart-side EasyList matcher → return empty `WebResourceResponse` for blocked requests.
- `InAppWebView.onCreateWindow` → open in a real tab **only if** the request carries a user gesture; otherwise block and count it as a popup-block stat.
- `shouldOverrideUrlLoading` → block non-HTTP(S) scheme hijacks (`intent://`, `market://`) and main-frame navigations to ad domains without user gesture.
- Cosmetic hiding: collected `##selector` rules per domain injected as a `<style>` tag via `evaluateJavascript` on load.

### Alternatives dropped

- `webview_flutter`: no request interception, no `onCreateWindow`. Can't do this app.
- EasyList→Safari content-blocker JSON conversion: extra build step, 50k-rule limit, no added value over a Dart matcher.

## Stack decisions (my calls)

- `flutter_inappwebview` ^6.x — WebView + interception hooks.
- `flutter_riverpod` — state (tab manager, settings, stats).
- `sqflite` — bookmarks/history/downloads/tabs persistence.
- `shared_preferences` — settings.
- `http` — filter list updates.
- `path_provider` — file locations.
- Reader mode: compact in-house Readability-style extractor injected as JS (no 90KB vendored dependency).

## What's left to the builder

- Exact widget tree and theme (Material 3, dark-first).
- Search engine list and default (DuckDuckGo).
- Filter list update cadence (on app start, cached 24h).
- Tab-switcher layout (grid cards with close buttons).

## Phase 2 preview (separate plan later)

Kotlin `VpnService` module: local TUN interface, DNS packet filter against the same engine's host set, MethodChannel bridge, per-app selection, blocked-query stats.
