# AdBlock Browser Phase 1 — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A full-featured Android browser in Flutter with EasyList-based network blocking, popup/tab-ad suppression, cosmetic filtering, reader mode, and per-site controls.

**Architecture:** `flutter_inappwebview` renders pages; a pure-Dart `AdBlockEngine` matches every request in `shouldInterceptRequest` and returns empty responses for blocked resources. `onCreateWindow` + `shouldOverrideUrlLoading` suppress non-gesture popups and scheme hijacks. Riverpod holds tab/settings state; sqflite persists bookmarks/history/tabs/site settings.

**Tech Stack:** Flutter stable, Dart 3, flutter_inappwebview ^6, flutter_riverpod, sqflite (+sqflite_common_ffi for tests), shared_preferences, http, path_provider.

**Spec:** `docs/superpowers/specs/2026-12-06-adblock-browser-design.md`

## Global Constraints

- Android only; `flutter create --platforms=android --project-name adblock_browser --org com.example.adblockbrowser`
- Material 3, dark-first theme
- No production code without a failing test first (filter engine, DAOs, managers are unit-tested; UI wiring is verified by `flutter analyze` + build)
- Filter lists: bundled subset asset `assets/filters/default_filters.txt`; update URLs default to `https://easylist.to/easylist/easylist.txt` and `https://easylist.to/easylist/easyprivacy.txt`
- Third-party detection uses last-2-labels plus a small hardcoded set of common second-level suffixes (co.uk, org.uk, com.au, co.jp, com.br)

## Review Focus

- `window.open` triggered by a real tap must open a tab — never eaten by popup blocking (gesture flag from `onCreateWindow`'s `isUserGesture`).
- Legit redirect chains (login flows, payment gateways) — non-gesture main-frame navigation is only blocked when the target matches the ad engine, not blanket-blocked.
- `||` host-anchor rules must match subdomains (`||ads.com^` blocks `x.ads.com`) but NOT superdomains (`badads.com`).
- Empty/malformed filter lines and `#`, `!` comments must not crash the parser.
- WebView-only tests aren't feasible headless — engine correctness is proven in unit tests; WebView wiring is thin delegation verified by analyze/build.

---

### Task 1: Scaffold + dependencies

**Files:**
- Create: `pubspec.yaml`, `analysis_options.yaml`, `assets/filters/default_filters.txt`, `lib/main.dart`

- [ ] **Step 1:** `flutter create --platforms=android --project-name adblock_browser --org com.example.adblockbrowser .` in `/Users/Emmanuel/Documents/MyProjects/adblock_browser`, then `git init && git add -A && git commit -m "chore: flutter scaffold"`
- [ ] **Step 2:** `flutter pub add flutter_inappwebview flutter_riverpod sqflite path_provider shared_preferences http` and `flutter pub add --dev sqflite_common_ffi`
- [ ] **Step 3:** Register `assets/filters/` in pubspec; write `default_filters.txt` (~150 curated EasyList-format rules: `||` host anchors for common ad networks, `##` cosmetic rules, `@@` sample exceptions, comments)
- [ ] **Step 4:** AndroidManifest: `INTERNET` permission; `usesCleartextTraffic=false`; `flutter run` compiles (or `flutter analyze` clean)

### Task 2: `FilterRule` parser

**Files:**
- Create: `lib/adblock/filter_rule.dart`
- Test: `test/adblock/filter_rule_test.dart`

**Interfaces:**
- Produces:
  - `enum RuleKind { network, exception, cosmeticHide, cosmeticUnhide }`
  - `enum ContentType { script, image, stylesheet, xhr, media, font, document, subdocument, other }`
  - `class FilterRule { RuleKind kind; String? hostAnchor; RegExp? pattern; String? selector; Set<String> domainOptions; Set<ContentType> contentTypes; bool? thirdParty; static FilterRule? parse(String line) }`

- [ ] **Step 1: Failing tests** — cases: comment `! x` → null; `||ads.com^` → hostAnchor `ads.com`; `@@||ex.com^` → exception; `##.ad-banner` → cosmeticHide selector; `ex.com##.ad` → domain-scoped cosmetic; `#@#.ad` → cosmeticUnhide; `||a.com^$third-party,script` → contentTypes {script}, thirdParty true; `||a.com^$domain=x.com|~y.com` → domainOptions; `/regex/` → pattern; garbage `%%%` → null.
- [ ] **Step 2:** `flutter test test/adblock/filter_rule_test.dart` — FAIL (no file).
- [ ] **Step 3:** Implement `FilterRule.parse` — EasyList grammar subset above; `$` options split on commas; `~domain` entries stored with `-` prefix removed and marked negated (store negated as `!domain` in domainOptions).
- [ ] **Step 4:** Tests PASS. **Step 5:** Commit `feat: EasyList filter rule parser`.

### Task 3: `AdBlockEngine` matcher

**Files:**
- Create: `lib/adblock/adblock_engine.dart`, `lib/adblock/domain_utils.dart`
- Test: `test/adblock/adblock_engine_test.dart`

**Interfaces:**
- Consumes: `FilterRule` from Task 2.
- Produces:
  - `String registrableDomain(String host)` (in domain_utils)
  - `class AdBlockEngine { void addRules(Iterable<FilterRule>); bool shouldBlock({required Uri url, required Uri? sourceUrl, ContentType type = ContentType.other}); List<String> cosmeticSelectorsFor(String host); void allowSite(String host); void disallowSite(String host); bool isSiteAllowed(String host) }`

- [ ] **Step 1: Failing tests** — `||ads.com^` blocks `https://x.ads.com/b.js` and `https://ads.com/a`, not `https://badads.com`; exception `@@||ads.com^$document` unblocks document type only; third-party flag; `domain=` scoping; `##.ad` returned by `cosmeticSelectorsFor('any.com')` and `ex.com##.ad` only for ex.com and subdomains; `allowSite` disables network blocking for that host's pages but cosmetic rules still returned; pattern `/banner/` rule blocks matching URL.
- [ ] **Step 2:** Run — FAIL. **Step 3:** Implement: map hostAnchor→rules (match `host == anchor || host.endsWith('.$anchor')`), pattern list via `pattern.hasMatch(url.toString())`; exceptions evaluated first; third-party = `registrableDomain(url.host) != registrableDomain(sourceUrl.host)`.
- [ ] **Step 4:** Tests PASS. **Step 5:** Commit `feat: ad-block matching engine`.

### Task 4: `FilterListManager`

**Files:**
- Create: `lib/adblock/filter_list_manager.dart`
- Test: `test/adblock/filter_list_manager_test.dart`

**Interfaces:**
- Produces:
  - `class FilterListSource { String name; String url; bool enabled }`
  - `class FilterListManager { FilterListManager({required Directory dir, http.Client? client}); List<FilterListSource> sources; List<String> customRules; Future<List<FilterRule>> loadAll(); Future<void> updateSources(); void addCustomRule(String); void removeCustomRule(String); Future<void> persist() }`
  - Storage: `{dir}/filter_lists.json` (sources+content) and `{dir}/custom_rules.txt`.

- [ ] **Step 1: Failing tests** — `loadAll` reads bundled text + stored lists + custom rules into `FilterRule`s (use a fake `http.Client` returning canned list text for `updateSources`); `addCustomRule`/`removeCustomRule` round-trip through `persist`+reload; disabled source's rules excluded.
- [ ] **Step 2:** FAIL. **Step 3:** Implement with injectable `http.Client`. **Step 4:** PASS. **Step 5:** Commit `feat: filter list manager`.

### Task 5: Data layer (sqflite DAOs)

**Files:**
- Create: `lib/data/app_database.dart`, `lib/data/bookmarks_dao.dart`, `lib/data/history_dao.dart`, `lib/data/downloads_dao.dart`, `lib/data/site_settings_dao.dart`
- Test: `test/data/daos_test.dart` (ffi database)

**Interfaces:**
- Produces:
  - `class AppDatabase { static Future<Database> open([DatabaseFactory? factory, String path]) }`
  - `class Bookmark { int? id; String url; String title; int createdAt }`; `BookmarksDao { insert, delete(id), all(), contains(url) }`
  - `class HistoryEntry { int? id; String url; String title; int visitedAt }`; `HistoryDao { add, recent(limit=100), search(q), clear() }`
  - `class DownloadItem { int? id; String url; String path; int createdAt }`; `DownloadsDao { add, all() }`
  - `class SiteSettings { String host; bool allowAds; bool blockJs; bool blockImages }`; `SiteSettingsDao { get(host), upsert(SiteSettings), all() }`

- [ ] **Step 1: Failing tests** for each DAO's round-trip + `search` + `contains` + `clear`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement `AppDatabase.open` with `onCreate` DDL (5 tables) + DAOs taking `Database` in ctor.
- [ ] **Step 4:** PASS. **Step 5:** Commit `feat: persistence layer`.

### Task 6: Settings store

**Files:**
- Create: `lib/data/settings_store.dart`
- Test: `test/data/settings_store_test.dart`

**Interfaces:**
- Produces: `class SettingsStore { Future<void> load(); ThemeMode themeMode; String searchEngine; bool blockPopups; bool blockTrackers; int totalBlocked; ... getters/setters persisting to SharedPreferences }`

- [ ] **Steps:** TDD with `SharedPreferences.setMockInitialValues({})`; defaults: DuckDuckGo search, dark theme, popups on, trackers on. Commit `feat: settings store`.

### Task 7: Tab manager + models

**Files:**
- Create: `lib/browser/browser_tab.dart`, `lib/browser/tab_manager.dart`
- Test: `test/browser/tab_manager_test.dart`

**Interfaces:**
- Produces:
  - `class BrowserTab { String id; String url; String title; bool incognito; int blockedCount; bool isLoading; double progress }`
  - `class TabManager extends Notifier<List<BrowserTab>>` (riverpod) — `openTab(url,{incognito,inBackground}) → BrowserTab`, `closeTab(id)`, `activate(id)`, `updateTab(id, ...)`, `incrementBlocked(id)`, `activeTab`; session persistence via tabs table (non-incognito only).

- [ ] **Steps:** TDD: open/close/activate ordering, incognito excluded from persistence, closing active tab selects neighbor, blocked counter. Commit `feat: tab manager`.

### Task 8: Browser UI shell

**Files:**
- Create: `lib/main.dart` (ProviderScope, theme, routes), `lib/ui/browser_screen.dart`, `lib/ui/address_bar.dart`, `lib/ui/bottom_toolbar.dart`, `lib/browser/tab_webview.dart`

**Interfaces:**
- Consumes: TabManager (7), AdBlockEngine (3), DAOs (5), SettingsStore (6).
- `TabWebView(BrowserTab tab)` builds `InAppWebView` per tab, kept in `IndexedStack`.

- [ ] **Step 1:** `BrowserScreen`: `IndexedStack` of `TabWebView`s keyed by active tab; `AddressBar` (TextField → normalize to URL or search-engine query); `BottomToolbar`: back/forward/home, tab-count badge → TabsScreen, overflow menu (bookmarks, history, downloads, add-bookmark, reader mode, site settings, settings, new incognito tab).
- [ ] **Step 2:** `InAppWebViewSettings`: `javaScriptEnabled` per site settings, `blockNetworkImage` per site settings, `domStorageEnabled=true`, `useShouldOverrideUrlLoading=true`, `useShouldInterceptRequest=true`, `supportMultipleWindows=true` (required for onCreateWindow).
- [ ] **Step 3:** Verify: `flutter analyze` clean, app compiles. Commit `feat: browser shell`.

### Task 9: Blocking wiring (core)

**Files:**
- Modify: `lib/browser/tab_webview.dart`
- Create: `lib/browser/navigation_guard.dart`
- Test: `test/browser/navigation_guard_test.dart`

**Interfaces:**
- Produces: `class NavigationGuard { NavigationGuard(AdBlockEngine, SettingsStore); NavigationDecision decide({required Uri url, required bool hasGesture, required bool isMainFrame}) }` — `enum NavigationDecision { allow, blockAd, blockPopup, blockScheme }`. Pure Dart → fully unit-tested. WebView callbacks delegate to it.

- [ ] **Step 1: Failing tests** — `intent://`/`market://`/`tel:` → blockScheme; main-frame to blocked domain without gesture → blockAd; `onCreateWindow`-equivalent: no gesture + target not user-initiated → blockPopup; gesture → allow; allowed site → allow.
- [ ] **Step 2:** FAIL → implement `NavigationGuard`.
- [ ] **Step 3:** Wire in `TabWebView`: `shouldInterceptRequest` → `engine.shouldBlock` → return `WebResourceResponse(data: Uint8List(0))` else null; `onCreateWindow` → if `isUserGesture` `openTab`, else `incrementBlocked`; `shouldOverrideUrlLoading` → `guard.decide`; `onDownloadStartRequest` → DownloadsDao + path_provider Downloads dir; `onTitleChanged/onProgressChanged/onLoadStop` → update tab + inject cosmetic CSS + history record.
- [ ] **Step 4:** Cosmetic injection helper `lib/browser/cosmetic_injector.dart`: JS string `document.head.appendChild(style with selectors{display:none!important})` — build selector list via `cosmeticSelectorsFor(host)`, escape quotes.
- [ ] **Step 5:** analyze + tests green. Commit `feat: request/popup blocking wiring`.

### Task 10: Feature screens

**Files:**
- Create: `lib/ui/tabs_screen.dart`, `lib/ui/bookmarks_screen.dart`, `lib/ui/history_screen.dart`, `lib/ui/downloads_screen.dart`, `lib/ui/settings_screen.dart`, `lib/ui/filters_screen.dart`, `lib/ui/site_settings_sheet.dart`

- [ ] **Step 1:** `TabsScreen`: grid of cards (title, host, close button), incognito section, FAB new tab.
- [ ] **Step 2:** `BookmarksScreen`: list + swipe-delete + tap-to-open; `HistoryScreen`: grouped list, clear-all action, tap-to-open; `DownloadsScreen`: list from DownloadsDao.
- [ ] **Step 3:** `SettingsScreen`: theme, search engine picker, block-popups/trackers toggles, total-blocked stat, filter lists entry.
- [ ] **Step 4:** `FiltersScreen`: source list with enable toggles + "update now" + custom-rules editor (multiline text → `addCustomRule` per line).
- [ ] **Step 5:** `SiteSettingsSheet` (opened from menu): per-host allowAds/blockJs/blockImages via SiteSettingsDao + engine.allowSite.
- [ ] **Step 6:** analyze clean. Commit `feat: browser feature screens`.

### Task 11: Reader mode + extras

**Files:**
- Create: `assets/js/reader_extractor.js`, `lib/browser/reader_mode.dart`
- Modify: `lib/browser/tab_webview.dart`

- [ ] **Step 1:** `reader_extractor.js`: score-based extractor — iterate `p`-containing blocks, pick max text-length container, return `{title, html}` via `window.flutter_inappwebview.callHandler` or `evaluateJavascript` return.
- [ ] **Step 2:** `ReaderMode.render(...)`: wrap extracted HTML in clean reader CSS template, `loadData` into the same WebView; toolbar toggle + exit restores original `loadUrl`.
- [ ] **Step 3:** analyze + manual smoke path documented. Commit `feat: reader mode`.

### Task 12: Final verification

- [ ] `flutter analyze` — zero issues; `flutter test` — all green; `flutter build apk --debug` succeeds.
- [ ] Smoke-check list for the user's manual run: open site, verify blocked counter increments, tap link with target=_blank (opens tab), visit popup-heavy site (popups blocked), add bookmark, check history, reader mode, incognito tab excluded from history.
