import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../browser/reader_mode.dart';
import '../browser/tab_manager.dart';
import '../browser/tab_webview.dart';
import '../data/bookmarks_dao.dart';
import 'address_bar.dart';
import 'bookmarks_screen.dart';
import 'downloads_screen.dart';
import 'filters_screen.dart';
import 'history_screen.dart';
import 'new_tab_page.dart';
import 'settings_screen.dart';
import 'site_settings_sheet.dart';
import 'tabs_screen.dart';

/// Main browser window: address bar on top, IndexedStack of live tab
/// WebViews, navigation toolbar at the bottom.
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen>
    with WidgetsBindingObserver {
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final tabState = ref.read(tabManagerProvider);
      ref.read(servicesProvider).persistTabs(tabState.persistableTabs);
    }
  }

  void _initTabs() {
    if (_restored) return;
    _restored = true;
    final services = ref.read(servicesProvider);
    final tm = ref.read(tabManagerProvider.notifier);
    tm.onPersist = services.persistTabs;
    tm.onNavigate = (tabId, url) {
      ref
          .read(tabControllersProvider)
          .map[tabId]
          ?.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
    };
    if (services.restoredTabs.isNotEmpty) {
      tm.restore(services.restoredTabs);
    }
    if (ref.read(tabManagerProvider).tabs.isEmpty) {
      tm.openTab('newtab');
    }
  }

  Future<void> _onBack() async {
    final tab = ref.read(tabManagerProvider).activeTab;
    if (tab == null) return;
    final controller = ref.read(tabControllersProvider).map[tab.id];
    if (controller != null && await controller.canGoBack()) {
      await controller.goBack();
    } else {
      ref.read(tabManagerProvider.notifier).closeTab(tab.id);
      ref.read(tabControllersProvider).map.remove(tab.id);
      if (ref.read(tabManagerProvider).tabs.isEmpty) {
        if (mounted) Navigator.of(context).maybePop();
      }
    }
  }

  Future<void> _toggleReader() async {
    final tab = ref.read(tabManagerProvider).activeTab;
    if (tab == null) return;
    final controller = ref.read(tabControllersProvider).map[tab.id];
    if (controller == null) return;
    final on = await ReaderMode.toggle(controller, tab);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(on ? 'Reader mode on' : 'Reader mode off')));
    }
  }

  Future<void> _addBookmark() async {
    final tab = ref.read(tabManagerProvider).activeTab;
    if (tab == null || tab.url == 'newtab') return;
    final services = ref.read(servicesProvider);
    if (await services.bookmarks.contains(tab.url)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Already bookmarked')));
      }
      return;
    }
    await services.bookmarks.insert(Bookmark(
      url: tab.url,
      title: tab.title,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Bookmark added')));
    }
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    _initTabs();
    final tabState = ref.watch(tabManagerProvider);
    ref.watch(settingsVersionProvider);
    final active = tabState.activeTab;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 8,
          title: active == null
              ? const Text('AdBlock Browser')
              : AddressBar(key: ValueKey(active.id), tab: active),
        ),
        body: Column(
          children: [
            if (active?.isLoading ?? false)
              LinearProgressIndicator(value: active!.progress),
            Expanded(
              child: IndexedStack(
                index: tabState.tabs.indexWhere((t) => t.id == active?.id),
                children: [
                  for (final tab in tabState.tabs)
                    tab.url == 'newtab'
                        ? NewTabPage(key: ValueKey(tab.id), tabId: tab.id)
                        : TabWebView(key: ValueKey(tab.id), tab: tab),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                  icon: const Icon(Icons.arrow_back), onPressed: _onBack),
              IconButton(
                icon: const Icon(Icons.arrow_forward),
                onPressed: () async {
                  final tab = ref.read(tabManagerProvider).activeTab;
                  final c =
                      tab == null ? null : ref.read(tabControllersProvider).map[tab.id];
                  if (c != null && await c.canGoForward()) await c.goForward();
                },
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  final tab = ref.read(tabManagerProvider).activeTab;
                  ref.read(tabControllersProvider).map[tab?.id]?.reload();
                },
              ),
              IconButton(
                icon: Badge(
                  label: Text('${tabState.tabs.length}'),
                  child: const Icon(Icons.tab_outlined),
                ),
                onPressed: () => _push(const TabsScreen()),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (v) => _onMenu(v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'new_tab', child: Text('New tab')),
                  PopupMenuItem(
                      value: 'new_incognito', child: Text('New incognito tab')),
                  PopupMenuDivider(),
                  PopupMenuItem(value: 'bookmark', child: Text('Bookmark page')),
                  PopupMenuItem(value: 'bookmarks', child: Text('Bookmarks')),
                  PopupMenuItem(value: 'history', child: Text('History')),
                  PopupMenuItem(value: 'downloads', child: Text('Downloads')),
                  PopupMenuDivider(),
                  PopupMenuItem(value: 'reader', child: Text('Reader mode')),
                  PopupMenuItem(
                      value: 'site', child: Text('Site settings')),
                  PopupMenuItem(value: 'filters', child: Text('Ad blocking')),
                  PopupMenuItem(value: 'settings', child: Text('Settings')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onMenu(String value) {
    final tm = ref.read(tabManagerProvider.notifier);
    switch (value) {
      case 'new_tab':
        tm.openTab('newtab');
      case 'new_incognito':
        tm.openTab('newtab', incognito: true);
      case 'bookmark':
        _addBookmark();
      case 'bookmarks':
        _push(const BookmarksScreen());
      case 'history':
        _push(const HistoryScreen());
      case 'downloads':
        _push(const DownloadsScreen());
      case 'reader':
        _toggleReader();
      case 'site':
        final tab = ref.read(tabManagerProvider).activeTab;
        final host = Uri.tryParse(tab?.url ?? '')?.host;
        if (host != null && host.isNotEmpty) {
          showModalBottomSheet(
            context: context,
            builder: (_) => SiteSettingsSheet(host: host, tabId: tab!.id),
          );
        }
      case 'filters':
        _push(const FiltersScreen());
      case 'settings':
        _push(const SettingsScreen());
    }
  }
}
