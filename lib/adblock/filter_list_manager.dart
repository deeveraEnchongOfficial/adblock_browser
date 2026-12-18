import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'filter_rule.dart';

class FilterListSource {
  FilterListSource({required this.name, required this.url, this.enabled = true});

  String name;
  String url;
  bool enabled;

  /// Fetched list text; null until first successful update.
  String? content;

  Map<String, dynamic> toJson() => {
        'name': name,
        'url': url,
        'enabled': enabled,
        'content': content,
      };

  static FilterListSource fromJson(Map<String, dynamic> j) =>
      FilterListSource(name: j['name'] as String, url: j['url'] as String, enabled: j['enabled'] as bool)
        ..content = j['content'] as String?;
}

/// Owns the set of filter-list sources and user custom rules, persists them
/// under [dir], and parses everything into [FilterRule]s.
class FilterListManager {
  FilterListManager({required this.dir, http.Client? client})
      : _client = client ?? http.Client();

  final Directory dir;
  final http.Client _client;

  final List<FilterListSource> sources = [
    FilterListSource(
      name: 'EasyList',
      url: 'https://easylist.to/easylist/easylist.txt',
    ),
    FilterListSource(
      name: 'EasyPrivacy',
      url: 'https://easylist.to/easylist/easyprivacy.txt',
    ),
  ];

  final List<String> customRules = [];

  File get _sourcesFile => File('${dir.path}/filter_lists.json');
  File get _customFile => File('${dir.path}/custom_rules.txt');

  /// Parses bundled + downloaded + custom rules into a single rule set.
  Future<List<FilterRule>> loadAll({required String bundledText}) async {
    await loadPersisted();
    final rules = <FilterRule>[];
    void parseInto(String text) {
      for (final line in const LineSplitter().convert(text)) {
        final r = FilterRule.parse(line);
        if (r != null) rules.add(r);
      }
    }

    parseInto(bundledText);
    for (final s in sources) {
      if (s.enabled && s.content != null) parseInto(s.content!);
    }
    for (final line in customRules) {
      final r = FilterRule.parse(line);
      if (r != null) rules.add(r);
    }
    return rules;
  }

  /// Downloads every enabled source and persists results.
  Future<void> updateSources() async {
    for (final s in sources) {
      if (!s.enabled) continue;
      try {
        final res = await _client.get(Uri.parse(s.url));
        if (res.statusCode == 200) s.content = res.body;
      } catch (_) {
        // Keep previous content on network failure.
      }
    }
    await persist();
  }

  void addCustomRule(String line) {
    final l = line.trim();
    if (l.isNotEmpty && !customRules.contains(l)) customRules.add(l);
  }

  void removeCustomRule(String line) => customRules.remove(line);

  Future<void> persist() async {
    await _sourcesFile.writeAsString(
      jsonEncode({'sources': sources.map((s) => s.toJson()).toList()}),
    );
    await _customFile.writeAsString(customRules.join('\n'));
  }

  /// Restores sources and custom rules previously written by [persist].
  Future<void> loadPersisted() async {
    if (await _sourcesFile.exists()) {
      final j = jsonDecode(await _sourcesFile.readAsString());
      sources
        ..clear()
        ..addAll((j['sources'] as List)
            .map((e) => FilterListSource.fromJson(e as Map<String, dynamic>)));
    }
    if (await _customFile.exists()) {
      customRules
        ..clear()
        ..addAll(const LineSplitter()
            .convert(await _customFile.readAsString())
            .where((l) => l.trim().isNotEmpty));
    }
  }
}
