import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../data/downloads_dao.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Downloads')),
      body: FutureBuilder<List<DownloadItem>>(
        future: ref.read(servicesProvider).downloads.all(),
        builder: (context, snap) {
          final items = snap.data ?? [];
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const Center(child: Text('No downloads yet'));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final d = items[i];
              return ListTile(
                leading: const Icon(Icons.download_done),
                title: Text(d.path.split('/').last,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(d.url,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              );
            },
          );
        },
      ),
    );
  }
}
