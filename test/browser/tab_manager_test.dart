import 'package:adblock_browser/browser/tab_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;
  late TabManager tm;

  setUp(() {
    container = ProviderContainer();
    tm = container.read(tabManagerProvider.notifier);
  });
  tearDown(() => container.dispose());

  test('openTab adds tab and activates it', () {
    final t = tm.openTab('https://a.com');
    final state = container.read(tabManagerProvider);
    expect(state.tabs, hasLength(1));
    expect(state.activeTabId, t.id);
  });

  test('inBackground tab does not steal activation', () {
    final a = tm.openTab('https://a.com');
    tm.openTab('https://b.com', inBackground: true);
    expect(container.read(tabManagerProvider).activeTabId, a.id);
  });

  test('activate switches active tab', () {
    final a = tm.openTab('https://a.com');
    final b = tm.openTab('https://b.com');
    tm.activate(a.id);
    expect(container.read(tabManagerProvider).activeTabId, a.id);
    expect(b.incognito, isFalse);
  });

  test('closing active tab selects neighbor', () {
    final a = tm.openTab('https://a.com');
    final b = tm.openTab('https://b.com');
    tm.activate(b.id);
    tm.closeTab(b.id);
    expect(container.read(tabManagerProvider).activeTabId, a.id);
  });

  test('closing last tab leaves null active', () {
    final a = tm.openTab('https://a.com');
    tm.closeTab(a.id);
    expect(container.read(tabManagerProvider).activeTabId, isNull);
  });

  test('persistableTabs excludes incognito', () {
    tm.openTab('https://a.com');
    tm.openTab('https://secret.com', incognito: true);
    final saved = container.read(tabManagerProvider).persistableTabs;
    expect(saved, hasLength(1));
    expect(saved.single.url, 'https://a.com');
  });

  test('restore replaces tabs', () {
    tm.openTab('https://x.com');
    tm.restore([
      BrowserTab(id: 'r1', url: 'https://r.com', title: 'R'),
    ]);
    final state = container.read(tabManagerProvider);
    expect(state.tabs.single.id, 'r1');
    expect(state.activeTabId, 'r1');
  });

  test('incrementBlocked and updateTab mutate tab', () {
    final t = tm.openTab('https://a.com');
    tm.incrementBlocked(t.id);
    tm.incrementBlocked(t.id);
    tm.updateTab(t.id, title: 'A!', url: 'https://a.com/2');
    final state = container.read(tabManagerProvider);
    final updated = state.tabs.single;
    expect(updated.blockedCount, 2);
    expect(updated.title, 'A!');
    expect(updated.url, 'https://a.com/2');
  });

  test('newTabUrl produces blank start page', () {
    final t = tm.openTab('newtab');
    expect(t.url, 'newtab');
  });
}
