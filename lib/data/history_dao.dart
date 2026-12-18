import 'package:sqflite/sqflite.dart';

class HistoryEntry {
  HistoryEntry({this.id, required this.url, required this.title, required this.visitedAt});

  final int? id;
  final String url;
  final String title;
  final int visitedAt;

  static HistoryEntry fromMap(Map<String, dynamic> m) => HistoryEntry(
        id: m['id'] as int?,
        url: m['url'] as String,
        title: m['title'] as String,
        visitedAt: m['visitedAt'] as int,
      );
}

class HistoryDao {
  HistoryDao(this._db);
  final Database _db;

  Future<void> add(String url, String title) => _db.insert('history', {
        'url': url,
        'title': title,
        'visitedAt': DateTime.now().millisecondsSinceEpoch,
      });

  Future<List<HistoryEntry>> recent({int limit = 100}) async =>
      (await _db.query('history', orderBy: 'visitedAt DESC', limit: limit))
          .map(HistoryEntry.fromMap)
          .toList();

  Future<List<HistoryEntry>> search(String query) async =>
      (await _db.query(
        'history',
        where: 'url LIKE ? OR title LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: 'visitedAt DESC',
      ))
          .map(HistoryEntry.fromMap)
          .toList();

  Future<void> clear() => _db.delete('history');
}
