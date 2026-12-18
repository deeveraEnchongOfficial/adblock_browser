import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../browser/tab_manager.dart';
import '../data/history_dao.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _query = '';
  late Future<List<HistoryEntry>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _future = _query.isEmpty
      ? ref.read(servicesProvider).history.recent()
      : ref.read(servicesProvider).history.search(_query);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          decoration: const InputDecoration(
              hintText: 'Search history', border: InputBorder.none),
          onChanged: (v) => setState(() {
            _query = v;
            _reload();
          }),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear history',
            onPressed: () async {
              await ref.read(servicesProvider).history.clear();
              setState(_reload);
            },
          ),
        ],
      ),
      body: FutureBuilder<List<HistoryEntry>>(
        future: _future,
        builder: (context, snap) {
          final items = snap.data ?? [];
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) return const Center(child: Text('No history'));
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final h = items[i];
              return ListTile(
                leading: const Icon(Icons.history),
                title: Text(h.title.isEmpty ? h.url : h.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(h.url,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  ref.read(tabManagerProvider.notifier).updateTabOrOpen(h.url);
                  Navigator.of(context).pop();
                },
              );
            },
          );
        },
      ),
    );
  }
}
