import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'adblock/adblock_engine.dart';
import 'adblock/filter_list_manager.dart';
import 'browser/browser_tab.dart';
import 'data/app_database.dart';
import 'data/bookmarks_dao.dart';
import 'data/downloads_dao.dart';
import 'data/history_dao.dart';
import 'data/settings_store.dart';
import 'data/site_settings_dao.dart';

/// Everything the app needs at runtime, loaded once in `main()` and handed
/// to the widget tree through `servicesProvider`.
class AppServices {
  AppServices._({
    required this.settings,
    required this.engine,
    required this.filters,
    required this.db,
    required this.restoredTabs,
    required this.siteSettingsByHost,
  })  : bookmarks = BookmarksDao(db),
        history = HistoryDao(db),
        downloads = DownloadsDao(db),
        siteSettings = SiteSettingsDao(db);

  final SettingsStore settings;
  final AdBlockEngine engine;
  final FilterListManager filters;
  final Database db;
  final BookmarksDao bookmarks;
  final HistoryDao history;
  final DownloadsDao downloads;
  final SiteSettingsDao siteSettings;

  /// Tabs restored from the previous session (incognito never persisted).
  final List<BrowserTab> restoredTabs;

  /// Per-site settings keyed by host — cached in memory for synchronous
  /// lookup during WebView setup.
  final Map<String, SiteSettings> siteSettingsByHost;

  SiteSettings siteSettingsFor(String host) =>
      siteSettingsByHost[host] ?? SiteSettings(host: host);

  Future<void> saveSiteSettings(SiteSettings s) async {
    siteSettingsByHost[s.host] = s;
    await siteSettings.upsert(s);
    if (s.allowAds) {
      engine.allowSite(s.host);
    } else {
      engine.disallowSite(s.host);
    }
  }

  static Future<AppServices> load() async {
    final settings = SettingsStore();
    await settings.load();

    final docs = await getApplicationDocumentsDirectory();
    final filters = FilterListManager(dir: docs);
    final bundled = await rootBundle.loadString('assets/filters/default_filters.txt');
    final rules = await filters.loadAll(bundledText: bundled);
    final engine = AdBlockEngine()..addRules(rules);

    final db = await AppDatabase.open();
    final siteSettingsList = await SiteSettingsDao(db).all();
    final services = AppServices._(
      settings: settings,
      engine: engine,
      filters: filters,
      db: db,
      restoredTabs: await _loadTabs(db),
      siteSettingsByHost: {for (final s in siteSettingsList) s.host: s},
    );

    // Apply persisted per-site ad allowlists to the engine.
    for (final s in siteSettingsList) {
      if (s.allowAds) engine.allowSite(s.host);
    }

    // Refresh remote filter lists in the background, then hot-reload rules.
    // ignore: unawaited_futures
    filters.updateSources().then((_) async {
      final updated = await filters.loadAll(bundledText: bundled);
      engine.addRules(updated);
    });

    return services;
  }

  static Future<List<BrowserTab>> _loadTabs(Database db) async {
    final rows = await db.query('tabs', orderBy: 'position');
    return rows.map(BrowserTab.fromMap).toList();
  }

  Future<void> persistTabs(List<BrowserTab> tabs) async {
    await db.delete('tabs');
    for (var i = 0; i < tabs.length; i++) {
      final t = tabs[i];
      await db.insert('tabs', {
        'id': t.id,
        'url': t.url,
        'title': t.title,
        'position': i,
      });
    }
  }
}
