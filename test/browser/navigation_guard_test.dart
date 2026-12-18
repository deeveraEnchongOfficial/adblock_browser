import 'package:adblock_browser/adblock/adblock_engine.dart';
import 'package:adblock_browser/adblock/filter_rule.dart';
import 'package:adblock_browser/browser/navigation_guard.dart';
import 'package:adblock_browser/data/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(NavigationGuard, SettingsStore)> makeGuard(List<String> rules) async {
  SharedPreferences.setMockInitialValues({});
  final settings = SettingsStore();
  await settings.load();
  final engine = AdBlockEngine()
    ..addRules(rules.map(FilterRule.parse).whereType<FilterRule>());
  return (NavigationGuard(engine, settings), settings);
}

void main() {
  group('scheme handling', () {
    test('non-web schemes are blocked', () async {
      final (guard, _) = await makeGuard([]);
      expect(
        guard.decide(url: Uri.parse('intent://x#Intent;end'), hasGesture: true, isMainFrame: true),
        NavigationDecision.blockScheme,
      );
      expect(
        guard.decide(url: Uri.parse('market://details?id=x'), hasGesture: true, isMainFrame: true),
        NavigationDecision.blockScheme,
      );
      expect(
        guard.decide(url: Uri.parse('tel:123'), hasGesture: false, isMainFrame: true),
        NavigationDecision.blockScheme,
      );
    });

    test('http/https pass scheme check', () async {
      final (guard, _) = await makeGuard([]);
      expect(
        guard.decide(url: Uri.parse('https://ok.com/'), hasGesture: false, isMainFrame: true),
        NavigationDecision.allow,
      );
    });
  });

  group('popup decisions', () {
    test('new-window request without gesture is a blocked popup', () async {
      final (guard, _) = await makeGuard([]);
      expect(
        guard.decideWindowOpen(url: Uri.parse('https://spam.com/ad'), isUserGesture: false),
        WindowDecision.blockPopup,
      );
    });
    test('new-window request with gesture opens', () async {
      final (guard, _) = await makeGuard([]);
      expect(
        guard.decideWindowOpen(url: Uri.parse('https://ok.com/article'), isUserGesture: true),
        WindowDecision.openTab,
      );
    });
    test('popup blocking disabled lets all windows open', () async {
      final (guard, settings) = await makeGuard([]);
      await settings.setBlockPopups(false);
      expect(
        guard.decideWindowOpen(url: Uri.parse('https://spam.com/ad'), isUserGesture: false),
        WindowDecision.openTab,
      );
    });
  });

  group('main-frame ad redirects', () {
    test('non-gesture main-frame navigation to ad domain blocked', () async {
      final (guard, _) = await makeGuard(['||ads.com^']);
      expect(
        guard.decide(
          url: Uri.parse('https://ads.com/landing'),
          hasGesture: false,
          isMainFrame: true,
        ),
        NavigationDecision.blockAd,
      );
    });
    test('gesture main-frame navigation to ad domain allowed', () async {
      final (guard, _) = await makeGuard(['||ads.com^']);
      expect(
        guard.decide(
          url: Uri.parse('https://ads.com/landing'),
          hasGesture: true,
          isMainFrame: true,
        ),
        NavigationDecision.allow,
      );
    });
    test('non-gesture navigation to clean domain allowed (redirects work)', () async {
      final (guard, _) = await makeGuard(['||ads.com^']);
      expect(
        guard.decide(
          url: Uri.parse('https://login.site.com/callback'),
          hasGesture: false,
          isMainFrame: true,
        ),
        NavigationDecision.allow,
      );
    });
    test('ad blocking disabled allows everything', () async {
      final (guard, settings) = await makeGuard(['||ads.com^']);
      await settings.setBlockAds(false);
      expect(
        guard.decide(
          url: Uri.parse('https://ads.com/landing'),
          hasGesture: false,
          isMainFrame: true,
        ),
        NavigationDecision.allow,
      );
    });
  });
}
