import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-facing settings persisted to SharedPreferences.
class SettingsStore {
  static const _kTheme = 'themeMode';
  static const _kSearch = 'searchEngine';
  static const _kBlockPopups = 'blockPopups';
  static const _kBlockTrackers = 'blockTrackers';
  static const _kBlockAds = 'blockAds';
  static const _kTotalBlocked = 'totalBlocked';
  static const _kReaderFontScale = 'readerFontScale';

  static const searchEngines = {
    'duckduckgo': 'https://duckduckgo.com/?q=',
    'google': 'https://www.google.com/search?q=',
    'bing': 'https://www.bing.com/search?q=',
    'brave': 'https://search.brave.com/search?q=',
  };

  SharedPreferences? _prefs;

  ThemeMode themeMode = ThemeMode.dark;
  String searchEngine = 'duckduckgo';
  bool blockPopups = true;
  bool blockTrackers = true;
  bool blockAds = true;
  int totalBlocked = 0;
  double readerFontScale = 1.0;

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final p = _prefs!;
    themeMode = ThemeMode.values[p.getInt(_kTheme) ?? ThemeMode.dark.index];
    searchEngine = p.getString(_kSearch) ?? 'duckduckgo';
    blockPopups = p.getBool(_kBlockPopups) ?? true;
    blockTrackers = p.getBool(_kBlockTrackers) ?? true;
    blockAds = p.getBool(_kBlockAds) ?? true;
    totalBlocked = p.getInt(_kTotalBlocked) ?? 0;
    readerFontScale = p.getDouble(_kReaderFontScale) ?? 1.0;
  }

  String searchUrlFor(String query) =>
      '${searchEngines[searchEngine] ?? searchEngines['duckduckgo']!}${Uri.encodeComponent(query)}';

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    await _prefs?.setInt(_kTheme, m.index);
  }

  Future<void> setSearchEngine(String e) async {
    searchEngine = e;
    await _prefs?.setString(_kSearch, e);
  }

  Future<void> setBlockPopups(bool v) async {
    blockPopups = v;
    await _prefs?.setBool(_kBlockPopups, v);
  }

  Future<void> setBlockTrackers(bool v) async {
    blockTrackers = v;
    await _prefs?.setBool(_kBlockTrackers, v);
  }

  Future<void> setBlockAds(bool v) async {
    blockAds = v;
    await _prefs?.setBool(_kBlockAds, v);
  }

  Future<void> setReaderFontScale(double v) async {
    readerFontScale = v;
    await _prefs?.setDouble(_kReaderFontScale, v);
  }

  Future<void> incrementBlocked(int n) async {
    totalBlocked += n;
    await _prefs?.setInt(_kTotalBlocked, totalBlocked);
  }
}
