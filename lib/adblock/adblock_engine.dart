import 'domain_utils.dart';
import 'filter_rule.dart';

/// Matches URLs and CSS selectors against a set of parsed [FilterRule]s.
///
/// Host-anchor rules (`||host^`) are indexed by host for O(1)-ish lookup;
/// pattern rules are checked linearly. Exceptions are evaluated before blocks.
class AdBlockEngine {
  final Map<String, List<FilterRule>> _hostRules = {};
  final List<FilterRule> _patternRules = [];
  final List<FilterRule> _hostExceptions = [];
  final List<FilterRule> _patternExceptions = [];
  final List<FilterRule> _cosmetic = [];
  final List<FilterRule> _cosmeticUnhide = [];
  final Set<String> _allowedSites = {};

  void addRules(Iterable<FilterRule> rules) {
    for (final r in rules) {
      switch (r.kind) {
        case RuleKind.network:
          if (r.hostAnchor != null) {
            _hostRules.putIfAbsent(r.hostAnchor!, () => []).add(r);
          } else if (r.pattern != null) {
            _patternRules.add(r);
          }
        case RuleKind.exception:
          if (r.hostAnchor != null) {
            _hostExceptions.add(r);
          } else if (r.pattern != null) {
            _patternExceptions.add(r);
          }
        case RuleKind.cosmeticHide:
          _cosmetic.add(r);
        case RuleKind.cosmeticUnhide:
          _cosmeticUnhide.add(r);
      }
    }
  }

  void allowSite(String host) => _allowedSites.add(host);
  void disallowSite(String host) => _allowedSites.remove(host);
  bool isSiteAllowed(String host) => _allowedSites.contains(host);

  /// Whether a request to [url], made from page [sourceUrl] loading resource
  /// [type], should be blocked.
  bool shouldBlock({
    required Uri url,
    Uri? sourceUrl,
    ContentType type = ContentType.other,
  }) {
    final srcHost = sourceUrl?.host;
    if (srcHost != null && _allowedSites.contains(srcHost)) return false;
    if (_allowedSites.contains(url.host)) return false;

    bool matches(FilterRule r) {
      if (r.contentTypes.isNotEmpty && !r.contentTypes.contains(type)) {
        return false;
      }
      if (r.thirdParty != null) {
        if (srcHost == null) return false;
        final isThirdParty =
            registrableDomain(url.host) != registrableDomain(srcHost);
        if (isThirdParty != r.thirdParty) return false;
      }
      if (r.domainOptions.isNotEmpty) {
        if (srcHost == null) return false;
        var anyPositive = false;
        var matched = false;
        for (final d in r.domainOptions) {
          if (d.startsWith('!')) {
            if (_hostCoveredBy(srcHost, d.substring(1))) return false;
          } else {
            anyPositive = true;
            if (_hostCoveredBy(srcHost, d)) matched = true;
          }
        }
        if (anyPositive && !matched) return false;
      }
      if (r.hostAnchor != null) return _hostCoveredBy(url.host, r.hostAnchor!);
      return r.pattern!.hasMatch(url.toString());
    }

    for (final r in _hostExceptions) {
      if (_hostCoveredBy(url.host, r.hostAnchor!) && matches(r)) return false;
    }
    for (final r in _patternExceptions) {
      if (matches(r)) return false;
    }
    for (final entry in _hostRules.entries) {
      if (_hostCoveredBy(url.host, entry.key)) {
        for (final r in entry.value) {
          if (matches(r)) return true;
        }
      }
    }
    for (final r in _patternRules) {
      if (matches(r)) return true;
    }
    return false;
  }

  /// Cosmetic (element-hiding) selectors that apply to [host].
  List<String> cosmeticSelectorsFor(String host) {
    final out = <String>{};
    for (final r in _cosmetic) {
      if (_domainsApply(r.domainOptions, host)) {
        if (r.selector != null) out.add(r.selector!);
      }
    }
    for (final r in _cosmeticUnhide) {
      if (_domainsApply(r.domainOptions, host)) out.remove(r.selector);
    }
    return out.toList();
  }

  static bool _domainsApply(Set<String> domainOptions, String host) {
    if (domainOptions.isEmpty) return true;
    var anyPositive = false;
    var matched = false;
    for (final d in domainOptions) {
      if (d.startsWith('!')) {
        if (_hostCoveredBy(host, d.substring(1))) return false;
      } else {
        anyPositive = true;
        if (_hostCoveredBy(host, d)) matched = true;
      }
    }
    return !anyPositive || matched;
  }

  static bool _hostCoveredBy(String host, String anchor) =>
      host == anchor || host.endsWith('.$anchor');
}
