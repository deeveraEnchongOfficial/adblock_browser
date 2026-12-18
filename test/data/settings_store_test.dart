import 'package:adblock_browser/data/settings_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults when nothing persisted', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore();
    await s.load();
    expect(s.searchEngine, 'duckduckgo');
    expect(s.themeMode, ThemeMode.dark);
    expect(s.blockPopups, isTrue);
    expect(s.blockTrackers, isTrue);
    expect(s.blockAds, isTrue);
    expect(s.totalBlocked, 0);
  });

  test('setters persist across reload', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore();
    await s.load();
    await s.setSearchEngine('google');
    await s.setBlockPopups(false);
    await s.incrementBlocked(5);
    await s.setThemeMode(ThemeMode.light);

    final s2 = SettingsStore();
    await s2.load();
    expect(s2.searchEngine, 'google');
    expect(s2.blockPopups, isFalse);
    expect(s2.totalBlocked, 5);
    expect(s2.themeMode, ThemeMode.light);
  });

  test('searchUrlFor builds engine query urls', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsStore();
    await s.load();
    expect(s.searchUrlFor('hello world'),
        'https://duckduckgo.com/?q=hello%20world');
    await s.setSearchEngine('google');
    expect(s.searchUrlFor('hi'), 'https://www.google.com/search?q=hi');
  });
}
