import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browser_tab.dart';

export 'browser_tab.dart';

class TabState {
  const TabState({this.tabs = const [], this.activeTabId});

  final List<BrowserTab> tabs;
  final String? activeTabId;

  BrowserTab? get activeTab {
    for (final t in tabs) {
      if (t.id == activeTabId) return t;
    }
    return null;
  }

  /// Tabs worth persisting across restarts — incognito is excluded.
  List<BrowserTab> get persistableTabs =>
      tabs.where((t) => !t.incognito).toList();

  TabState copyWith({List<BrowserTab>? tabs, String? Function()? activeTabId}) =>
      TabState(
        tabs: tabs ?? this.tabs,
        activeTabId: activeTabId != null ? activeTabId() : this.activeTabId,
      );
}

class TabManager extends Notifier<TabState> {
  int _seq = 0;

  /// Called after tab list mutations so sessions can be persisted.
  void Function(List<BrowserTab> persistableTabs)? onPersist;

  @override
  TabState build() => const TabState();

  void _persist() => onPersist?.call(state.persistableTabs);

  BrowserTab openTab(String url, {bool incognito = false, bool inBackground = false}) {
    final tab = BrowserTab(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_seq++}',
      url: url,
      incognito: incognito,
    );
    state = state.copyWith(
      tabs: [...state.tabs, tab],
      activeTabId: inBackground ? null : () => tab.id,
    );
    _persist();
    return tab;
  }

  void closeTab(String id) {
    final tabs = state.tabs.where((t) => t.id != id).toList();
    String? active = state.activeTabId;
    if (active == id) {
      final idx = state.tabs.indexWhere((t) => t.id == id);
      if (tabs.isEmpty) {
        active = null;
      } else {
        final neighbor = idx > 0 ? idx - 1 : 0;
        active = tabs[neighbor.clamp(0, tabs.length - 1)].id;
      }
    }
    state = TabState(tabs: tabs, activeTabId: active);
    _persist();
  }

  void activate(String id) => state = state.copyWith(activeTabId: () => id);

  /// Navigates the active tab to [url], or opens a new tab if none is active.
  void updateTabOrOpen(String url) {
    final active = state.activeTab;
    if (active == null) {
      openTab(url);
    } else {
      updateTab(active.id, url: url);
      // If the active tab already has a live WebView, tell it to navigate.
      onNavigate?.call(active.id, url);
    }
  }

  /// Called when the active tab's live WebView should navigate.
  void Function(String tabId, String url)? onNavigate;

  void updateTab(String id, {String? url, String? title, bool? isLoading, double? progress}) {
    final tabs = [
      for (final t in state.tabs)
        if (t.id == id)
          (t
            ..url = url ?? t.url
            ..title = title ?? t.title
            ..isLoading = isLoading ?? t.isLoading
            ..progress = progress ?? t.progress)
        else
          t,
    ];
    state = state.copyWith(tabs: tabs);
  }

  void incrementBlocked(String id) {
    updateTabOnly(id, (t) => t.blockedCount++);
  }

  void updateTabOnly(String id, void Function(BrowserTab) mutate) {
    for (final t in state.tabs) {
      if (t.id == id) mutate(t);
    }
    state = state.copyWith(tabs: [...state.tabs]);
  }

  void restore(List<BrowserTab> tabs) {
    state = TabState(
      tabs: tabs,
      activeTabId: tabs.isEmpty ? null : tabs.first.id,
    );
  }
}

final tabManagerProvider =
    NotifierProvider<TabManager, TabState>(TabManager.new);
