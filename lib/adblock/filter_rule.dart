enum RuleKind { network, exception, cosmeticHide, cosmeticUnhide }

enum ContentType {
  script,
  image,
  stylesheet,
  xhr,
  media,
  font,
  document,
  subdocument,
  popup,
  other,
}

/// A single parsed filter-list rule (EasyList grammar subset).
class FilterRule {
  FilterRule({
    required this.kind,
    this.hostAnchor,
    this.pattern,
    this.selector,
    this.domainOptions = const {},
    this.contentTypes = const {},
    this.thirdParty,
  });

  final RuleKind kind;

  /// Host extracted from `||host^` rules. Matched against host and subdomains.
  final String? hostAnchor;

  /// Compiled regex for pattern rules.
  final RegExp? pattern;

  /// CSS selector for cosmetic rules.
  final String? selector;

  /// `domain=` option values. Negated entries are stored as `!domain`.
  /// For cosmetic rules these are the domains before `##`.
  final Set<String> domainOptions;

  /// If non-empty, the rule only applies to these content types.
  final Set<ContentType> contentTypes;

  /// null = apply to both; true = third-party only; false = first-party only.
  final bool? thirdParty;

  static const _contentTypeNames = {
    'script': ContentType.script,
    'image': ContentType.image,
    'stylesheet': ContentType.stylesheet,
    'xmlhttprequest': ContentType.xhr,
    'media': ContentType.media,
    'font': ContentType.font,
    'document': ContentType.document,
    'subdocument': ContentType.subdocument,
    'popup': ContentType.popup,
    'other': ContentType.other,
    'ping': ContentType.other,
    'websocket': ContentType.other,
    'object': ContentType.other,
    'object-subrequest': ContentType.other,
  };

  /// Parses one EasyList-format line. Returns null for comments, headers,
  /// empty lines, and unparseable input.
  static FilterRule? parse(String line) {
    final l = line.trim();
    if (l.isEmpty || l.startsWith('!') || l.startsWith('[')) return null;

    // Cosmetic rules: domains##selector / domains#@#selector / ##selector
    final cosIdx = l.indexOf('##');
    final cosUnIdx = l.indexOf('#@#');
    if (cosIdx >= 0 || cosUnIdx >= 0) {
      final isUnhide = cosUnIdx >= 0 && (cosIdx < 0 || cosUnIdx < cosIdx);
      final sep = isUnhide ? '#@#' : '##';
      final idx = l.indexOf(sep);
      final selector = l.substring(idx + sep.length).trim();
      if (selector.isEmpty) return null;
      final domainPart = l.substring(0, idx);
      final domains = domainPart.isEmpty
          ? const <String>{}
          : domainPart.split(',').map((d) => d.trim()).where((d) => d.isNotEmpty).toSet();
      return FilterRule(
        kind: isUnhide ? RuleKind.cosmeticUnhide : RuleKind.cosmeticHide,
        selector: selector,
        domainOptions: domains,
      );
    }

    var work = l;
    var kind = RuleKind.network;
    if (work.startsWith('@@')) {
      kind = RuleKind.exception;
      work = work.substring(2);
    }

    // Split off $options
    var domainOptions = <String>{};
    var contentTypes = <ContentType>{};
    var negatedTypes = <ContentType>{};
    bool? thirdParty;
    final optIdx = work.indexOf('\$');
    if (optIdx >= 0) {
      final optString = work.substring(optIdx + 1);
      work = work.substring(0, optIdx);
      for (final raw in optString.split(',')) {
        final opt = raw.trim();
        if (opt.startsWith('domain=')) {
          for (final d in opt.substring(7).split('|')) {
            final dd = d.trim();
            if (dd.isNotEmpty) domainOptions.add(dd.startsWith('~') ? '!${dd.substring(1)}' : dd);
          }
        } else if (opt == 'third-party') {
          thirdParty = true;
        } else if (opt == '~third-party') {
          thirdParty = false;
        } else if (opt.startsWith('~')) {
          final t = _contentTypeNames[opt.substring(1)];
          if (t != null) negatedTypes.add(t);
        } else {
          final t = _contentTypeNames[opt];
          if (t != null) contentTypes.add(t);
        }
      }
    }

    if (work.isEmpty) return null;

    // ||host^ anchor
    if (work.startsWith('||')) {
      final rest = work.substring(2);
      final caret = rest.indexOf('^');
      final slash = rest.indexOf('/');
      if (caret == rest.length - 1 && slash < 0) {
        final host = rest.substring(0, rest.length - 1);
        if (host.isEmpty || !_isPlausibleHost(host)) return null;
        return FilterRule(
          kind: kind,
          hostAnchor: host,
          domainOptions: domainOptions,
          contentTypes: contentTypes,
          thirdParty: thirdParty,
        );
      }
      if (slash < 0 && caret < 0) {
        // Bare ||host without terminator — treat as host anchor too.
        if (_isPlausibleHost(rest)) {
          return FilterRule(
            kind: kind,
            hostAnchor: rest,
            domainOptions: domainOptions,
            contentTypes: contentTypes,
            thirdParty: thirdParty,
          );
        }
      }
      // ||host/path form — fall through to regex conversion.
    }

    // Literal regex: /pattern/
    RegExp? pattern;
    if (work.length >= 2 && work.startsWith('/') && work.endsWith('/')) {
      pattern = _tryRegex(work.substring(1, work.length - 1));
      if (pattern == null) return null;
    } else {
      if (!work.contains(RegExp(r'[a-zA-Z0-9]'))) return null;
      pattern = _tryRegex(_easyPatternToRegex(work));
      if (pattern == null) return null;
    }

    if (negatedTypes.isNotEmpty && contentTypes.isEmpty) {
      contentTypes = ContentType.values.toSet().difference(negatedTypes);
    }

    return FilterRule(
      kind: kind,
      pattern: pattern,
      domainOptions: domainOptions,
      contentTypes: contentTypes,
      thirdParty: thirdParty,
    );
  }

  static bool _isPlausibleHost(String h) =>
      RegExp(r'^[a-zA-Z0-9.*_-]+(\.[a-zA-Z0-9.*_-]+)+$').hasMatch(h);

  static RegExp? _tryRegex(String source) {
    try {
      return RegExp(source, caseSensitive: false);
    } catch (_) {
      return null;
    }
  }

  /// Converts an EasyList URL pattern to regex source:
  /// `*` → any chars, `^` → separator or end, leading `|` → start anchor,
  /// trailing `|` → end anchor, `||` → scheme://host anchor.
  static String _easyPatternToRegex(String p) {
    final buf = StringBuffer();
    var i = 0;
    if (p.startsWith('||')) {
      buf.write(r'^[\w\-]+://([^/]*\.)?');
      i = 2;
    } else if (p.startsWith('|')) {
      buf.write('^');
      i = 1;
    }
    for (; i < p.length; i++) {
      final c = p[i];
      if (c == '*') {
        buf.write('.*');
      } else if (c == '^') {
        buf.write(r'(?:[\x00-\x2F\x3A-\x40\x5B-\x60\x7B-\x80]|$)');
      } else if (c == '|' && i == p.length - 1) {
        buf.write(r'$');
      } else {
        buf.write(RegExp.escape(c));
      }
    }
    return buf.toString();
  }
}
