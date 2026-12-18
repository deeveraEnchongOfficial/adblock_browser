import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../browser/tab_manager.dart';
import '../data/settings_store.dart';

/// Start page shown for tabs whose url is `newtab`.
class NewTabPage extends ConsumerStatefulWidget {
  const NewTabPage({super.key, required this.tabId});

  final String tabId;

  @override
  ConsumerState<NewTabPage> createState() => _NewTabPageState();
}

class _NewTabPageState extends ConsumerState<NewTabPage> {
  final _controller = TextEditingController();

  void _go(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    final url = normalizeInput(trimmed, ref.read(servicesProvider).settings);
    // Changing the tab URL swaps this widget for a real TabWebView.
    ref.read(tabManagerProvider.notifier).updateTab(widget.tabId, url: url);
  }

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(servicesProvider).bookmarks;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.shield_outlined, size: 72),
                const SizedBox(height: 12),
                Text('AdBlock Browser',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 24),
                TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.go,
                  onSubmitted: _go,
                  decoration: InputDecoration(
                    hintText: 'Search or enter address',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                ),
                const SizedBox(height: 24),
                FutureBuilder(
                  future: bookmarks.all(),
                  builder: (context, snap) {
                    final items = snap.data ?? [];
                    if (items.isEmpty) return const SizedBox.shrink();
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final b in items.take(8))
                          ActionChip(
                            label: Text(b.title.isEmpty ? b.url : b.title,
                                overflow: TextOverflow.ellipsis),
                            onPressed: () => _go(b.url),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Turns user input into a navigable URL — a real URL, or a search query.
String normalizeInput(String input, SettingsStore settings) {
  final looksLikeUrl = !input.contains(' ') &&
      (input.contains('.') ||
          input.startsWith('localhost') ||
          input.startsWith('about:'));
  if (looksLikeUrl) {
    return input.contains('://') ? input : 'https://$input';
  }
  return settings.searchUrlFor(input);
}
