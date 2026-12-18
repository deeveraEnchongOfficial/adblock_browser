import 'dart:io';

import 'package:adblock_browser/adblock/filter_rule.dart';
import 'package:adblock_browser/adblock/filter_list_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('filters_test');
  });
  tearDown(() {
    dir.deleteSync(recursive: true);
  });

  http.Client emptyClient() => MockClient((_) async => http.Response('', 200));

  FilterListManager make({http.Client? client}) =>
      FilterListManager(dir: dir, client: client ?? emptyClient());

  test('loadAll parses bundled text into rules', () async {
    final m = make();
    final rules = await m.loadAll(bundledText: '||ads.com^\n! comment\n##.ad');
    expect(rules.where((r) => r.kind == RuleKind.network), hasLength(1));
    expect(rules.where((r) => r.kind == RuleKind.cosmeticHide), hasLength(1));
  });

  test('updateSources fetches enabled sources via http client', () async {
    final client = MockClient((req) async => http.Response('||net.com^', 200));
    final m = FilterListManager(dir: dir, client: client);
    m.sources
      ..clear()
      ..add(FilterListSource(name: 't', url: 'https://x/list.txt', enabled: true));
    await m.updateSources();
    final rules = await m.loadAll(bundledText: '');
    expect(rules.any((r) => r.hostAnchor == 'net.com'), isTrue);
  });

  test('disabled source rules are excluded from loadAll', () async {
    final client = MockClient((req) async => http.Response('||net.com^', 200));
    final m = FilterListManager(dir: dir, client: client);
    m.sources
      ..clear()
      ..add(FilterListSource(name: 't', url: 'https://x/l.txt', enabled: true));
    await m.updateSources();
    m.sources.first.enabled = false;
    await m.persist();
    final rules = await m.loadAll(bundledText: '');
    expect(rules, isEmpty);
  });

  test('custom rules round-trip through persist and reload', () async {
    final m = make();
    m.addCustomRule('||custom.net^');
    m.addCustomRule('##.myad');
    await m.persist();

    final m2 = make();
    await m2.loadPersisted();
    expect(m2.customRules, containsAll(['||custom.net^', '##.myad']));
    final rules = await m2.loadAll(bundledText: '');
    expect(rules.any((r) => r.hostAnchor == 'custom.net'), isTrue);

    m2.removeCustomRule('||custom.net^');
    await m2.persist();
    final m3 = make();
    await m3.loadPersisted();
    expect(m3.customRules, isNot(contains('||custom.net^')));
  });
}
