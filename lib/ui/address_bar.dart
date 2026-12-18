import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../browser/tab_manager.dart';
import 'new_tab_page.dart';

/// Editable URL/search field for the active tab, with the per-tab blocked
/// counter as a badge.
class AddressBar extends ConsumerStatefulWidget {
  const AddressBar({super.key, required this.tab});

  final BrowserTab tab;

  @override
  ConsumerState<AddressBar> createState() => _AddressBarState();
}

class _AddressBarState extends ConsumerState<AddressBar> {
  late final TextEditingController _controller;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _displayUrl);
  }

  String get _displayUrl =>
      widget.tab.url == 'newtab' ? '' : widget.tab.url;

  @override
  void didUpdateWidget(covariant AddressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab.id != widget.tab.id ||
        oldWidget.tab.url != widget.tab.url) {
      if (!_editing) _controller.text = _displayUrl;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.go,
            keyboardType: TextInputType.url,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search or enter address',
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              prefixIcon: Icon(
                widget.tab.url.startsWith('https') ? Icons.lock : Icons.public,
                size: 16,
              ),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none),
              filled: true,
            ),
            onTap: () {
              _editing = true;
              _controller.text = widget.tab.url == 'newtab' ? '' : widget.tab.url;
              _controller.selection = TextSelection(
                  baseOffset: 0, extentOffset: _controller.text.length);
            },
            onSubmitted: (value) {
              _editing = false;
              final url = normalizeInput(
                  value, ref.read(servicesProvider).settings);
              final tm = ref.read(tabManagerProvider.notifier);
              final controller =
                  ref.read(tabControllersProvider).map[widget.tab.id];
              if (widget.tab.url == 'newtab' || controller == null) {
                tm.updateTab(widget.tab.id, url: url);
              } else {
                tm.updateTab(widget.tab.id, url: url);
                controller.loadUrl(
                    urlRequest: URLRequest(url: WebUri(url)));
              }
            },
          ),
        ),
        if (widget.tab.blockedCount > 0)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Badge(
              label: Text('${widget.tab.blockedCount}'),
              child: const Icon(Icons.shield, size: 20),
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
