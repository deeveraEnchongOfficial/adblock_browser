import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/tab_manager.dart';

/// Grid of open tabs; incognito tabs are shown in their own section.
class TabsScreen extends ConsumerWidget {
  const TabsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tabManagerProvider);
    final tm = ref.read(tabManagerProvider.notifier);
    final normal = state.tabs.where((t) => !t.incognito).toList();
    final incognito = state.tabs.where((t) => t.incognito).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Tabs')),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          tm.openTab('newtab');
          Navigator.of(context).pop();
        },
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          if (incognito.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Incognito',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            _grid(context, ref, incognito, state.activeTabId),
          ],
          _grid(context, ref, normal, state.activeTabId),
        ],
      ),
    );
  }

  Widget _grid(BuildContext context, WidgetRef ref, List<BrowserTab> tabs,
      String? activeId) {
    final tm = ref.read(tabManagerProvider.notifier);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, childAspectRatio: 1.4),
      itemCount: tabs.length,
      itemBuilder: (context, i) {
        final tab = tabs[i];
        final active = tab.id == activeId;
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: active
                ? BorderSide(color: Theme.of(context).colorScheme.primary)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: () {
              tm.activate(tab.id);
              Navigator.of(context).pop();
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (tab.incognito)
                        const Icon(Icons.privacy_tip_outlined, size: 16),
                      const Spacer(),
                      InkWell(
                        onTap: () =>
                            tm.closeTab(tab.id),
                        child: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(tab.title,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(tab.url,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                  if (tab.blockedCount > 0)
                    Text('${tab.blockedCount} blocked',
                        style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.primary)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
