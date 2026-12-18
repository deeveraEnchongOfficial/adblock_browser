import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../browser/tab_manager.dart';
import '../data/bookmarks_dao.dart';

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  late Future<List<Bookmark>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() =>
      _future = ref.read(servicesProvider).bookmarks.all();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: FutureBuilder<List<Bookmark>>(
        future: _future,
        builder: (context, snap) {
          final items = snap.data ?? [];
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const Center(child: Text('No bookmarks yet'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final b = items[i];
              return ListTile(
                leading: const Icon(Icons.bookmark_outline),
                title: Text(b.title.isEmpty ? b.url : b.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(b.url,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  ref
                      .read(tabManagerProvider.notifier)
                      .updateTabOrOpen(b.url);
                  Navigator.of(context).pop();
                },
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await ref
                        .read(servicesProvider)
                        .bookmarks
                        .delete(b.id!);
                    setState(_reload);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
