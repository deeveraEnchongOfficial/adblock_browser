import 'package:sqflite/sqflite.dart';

class SiteSettings {
  SiteSettings({
    required this.host,
    this.allowAds = false,
    this.blockJs = false,
    this.blockImages = false,
  });

  final String host;
  final bool allowAds;
  final bool blockJs;
  final bool blockImages;

  Map<String, dynamic> toMap() => {
        'host': host,
        'allowAds': allowAds ? 1 : 0,
        'blockJs': blockJs ? 1 : 0,
        'blockImages': blockImages ? 1 : 0,
      };

  static SiteSettings fromMap(Map<String, dynamic> m) => SiteSettings(
        host: m['host'] as String,
        allowAds: (m['allowAds'] as int) == 1,
        blockJs: (m['blockJs'] as int) == 1,
        blockImages: (m['blockImages'] as int) == 1,
      );
}

class SiteSettingsDao {
  SiteSettingsDao(this._db);
  final Database _db;

  Future<SiteSettings?> get(String host) async {
    final rows = await _db.query('site_settings', where: 'host = ?', whereArgs: [host]);
    return rows.isEmpty ? null : SiteSettings.fromMap(rows.first);
  }

  Future<void> upsert(SiteSettings s) => _db.insert(
        'site_settings',
        s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<SiteSettings>> all() async =>
      (await _db.query('site_settings')).map(SiteSettings.fromMap).toList();
}
