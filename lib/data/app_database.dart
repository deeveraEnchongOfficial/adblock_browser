import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static Future<Database> open([DatabaseFactory? factory, String? path]) async {
    var dbPath = path;
    dbPath ??= '${await getDatabasesPath()}/adblock_browser.db';
    if (factory != null) {
      return factory.openDatabase(dbPath, options: _options());
    }
    return openDatabase(dbPath, version: 1, onCreate: _onCreate);
  }

  static OpenDatabaseOptions _options() =>
      OpenDatabaseOptions(version: 1, onCreate: _onCreate);

  static Future<void> _onCreate(Database db, int _) async {
    await db.execute(
      'CREATE TABLE bookmarks(id INTEGER PRIMARY KEY, url TEXT UNIQUE, title TEXT, createdAt INTEGER)',
    );
    await db.execute(
      'CREATE TABLE history(id INTEGER PRIMARY KEY, url TEXT, title TEXT, visitedAt INTEGER)',
    );
    await db.execute(
      'CREATE TABLE downloads(id INTEGER PRIMARY KEY, url TEXT, path TEXT, createdAt INTEGER)',
    );
    await db.execute(
      'CREATE TABLE site_settings(host TEXT PRIMARY KEY, allowAds INTEGER, blockJs INTEGER, blockImages INTEGER)',
    );
    await db.execute(
      'CREATE TABLE tabs(id TEXT PRIMARY KEY, url TEXT, title TEXT, position INTEGER)',
    );
  }
}
