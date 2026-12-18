import 'package:adblock_browser/data/app_database.dart';
import 'package:adblock_browser/data/bookmarks_dao.dart';
import 'package:adblock_browser/data/downloads_dao.dart';
import 'package:adblock_browser/data/history_dao.dart';
import 'package:adblock_browser/data/site_settings_dao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  test('bookmarks insert/contains/delete/all', () async {
    final db = await AppDatabase.open(factory, inMemoryDatabasePath);
    final dao = BookmarksDao(db);
    await dao.insert(Bookmark(url: 'https://a.com', title: 'A', createdAt: 1));
    expect(await dao.contains('https://a.com'), isTrue);
    final all = await dao.all();
    expect(all, hasLength(1));
    await dao.delete(all.first.id!);
    expect(await dao.contains('https://a.com'), isFalse);
  });

  test('history add/recent/search/clear', () async {
    final db = await AppDatabase.open(factory, inMemoryDatabasePath);
    final dao = HistoryDao(db);
    await dao.add('https://a.com/x', 'Alpha');
    await dao.add('https://b.com/y', 'Beta');
    expect(await dao.recent(), hasLength(2));
    final hits = await dao.search('alpha');
    expect(hits.single.url, 'https://a.com/x');
    await dao.clear();
    expect(await dao.recent(), isEmpty);
  });

  test('downloads add/all', () async {
    final db = await AppDatabase.open(factory, inMemoryDatabasePath);
    final dao = DownloadsDao(db);
    await dao.add(DownloadItem(url: 'https://f.com/f.zip', path: '/tmp/f.zip', createdAt: 2));
    expect((await dao.all()).single.path, '/tmp/f.zip');
  });

  test('site settings upsert/get/all', () async {
    final db = await AppDatabase.open(factory, inMemoryDatabasePath);
    final dao = SiteSettingsDao(db);
    await dao.upsert(SiteSettings(host: 'ex.com', allowAds: true));
    var s = await dao.get('ex.com');
    expect(s!.allowAds, isTrue);
    await dao.upsert(SiteSettings(host: 'ex.com', allowAds: false, blockJs: true));
    s = await dao.get('ex.com');
    expect(s!.blockJs, isTrue);
    expect(await dao.all(), hasLength(1));
    expect(await dao.get('none.com'), isNull);
  });
}
