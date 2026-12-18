import 'package:sqflite/sqflite.dart';

class DownloadItem {
  DownloadItem({this.id, required this.url, required this.path, required this.createdAt});

  final int? id;
  final String url;
  final String path;
  final int createdAt;

  Map<String, dynamic> toMap() =>
      {'id': id, 'url': url, 'path': path, 'createdAt': createdAt};

  static DownloadItem fromMap(Map<String, dynamic> m) => DownloadItem(
        id: m['id'] as int?,
        url: m['url'] as String,
        path: m['path'] as String,
        createdAt: m['createdAt'] as int,
      );
}

class DownloadsDao {
  DownloadsDao(this._db);
  final Database _db;

  Future<void> add(DownloadItem d) => _db.insert('downloads', d.toMap());

  Future<List<DownloadItem>> all() async =>
      (await _db.query('downloads', orderBy: 'createdAt DESC')).map(DownloadItem.fromMap).toList();
}
