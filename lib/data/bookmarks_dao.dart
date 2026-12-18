import 'package:sqflite/sqflite.dart';

class Bookmark {
  Bookmark({this.id, required this.url, required this.title, required this.createdAt});

  final int? id;
  final String url;
  final String title;
  final int createdAt;

  Map<String, dynamic> toMap() =>
      {'id': id, 'url': url, 'title': title, 'createdAt': createdAt};

  static Bookmark fromMap(Map<String, dynamic> m) => Bookmark(
        id: m['id'] as int?,
        url: m['url'] as String,
        title: m['title'] as String,
        createdAt: m['createdAt'] as int,
      );
}

class BookmarksDao {
  BookmarksDao(this._db);
  final Database _db;

  Future<void> insert(Bookmark b) =>
      _db.insert('bookmarks', b.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> delete(int id) => _db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);

  Future<bool> contains(String url) async =>
      (await _db.query('bookmarks', where: 'url = ?', whereArgs: [url])).isNotEmpty;

  Future<List<Bookmark>> all() async =>
      (await _db.query('bookmarks', orderBy: 'createdAt DESC')).map(Bookmark.fromMap).toList();
}
