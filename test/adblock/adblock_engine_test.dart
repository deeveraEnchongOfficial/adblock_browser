import 'package:adblock_browser/adblock/adblock_engine.dart';
import 'package:adblock_browser/adblock/domain_utils.dart';
import 'package:adblock_browser/adblock/filter_rule.dart';
import 'package:flutter_test/flutter_test.dart';

AdBlockEngine engineWith(List<String> lines) {
  final e = AdBlockEngine();
  e.addRules(lines.map(FilterRule.parse).whereType<FilterRule>());
  return e;
}

void main() {
  group('registrableDomain', () {
    test('returns last two labels', () {
      expect(registrableDomain('a.b.example.com'), 'example.com');
      expect(registrableDomain('example.com'), 'example.com');
    });
    test('handles common second-level suffixes', () {
      expect(registrableDomain('a.example.co.uk'), 'example.co.uk');
      expect(registrableDomain('example.com.au'), 'example.com.au');
    });
  });

  group('shouldBlock host anchors', () {
    test('blocks host and subdomains', () {
      final e = engineWith(['||ads.com^']);
      expect(e.shouldBlock(url: Uri.parse('https://ads.com/b.js')), isTrue);
      expect(e.shouldBlock(url: Uri.parse('https://x.ads.com/b.js')), isTrue);
    });
    test('does not block superdomains or unrelated hosts', () {
      final e = engineWith(['||ads.com^']);
      expect(e.shouldBlock(url: Uri.parse('https://badads.com/x')), isFalse);
      expect(e.shouldBlock(url: Uri.parse('https://example.com/ads.com')), isFalse);
    });
  });

  group('exceptions', () {
    test('exception rule unblocks matching request', () {
      final e = engineWith(['||ads.com^', '@@||ads.com/allowed^']);
      expect(e.shouldBlock(url: Uri.parse('https://ads.com/allowed/x')), isFalse);
      expect(e.shouldBlock(url: Uri.parse('https://ads.com/blocked/x')), isTrue);
    });
    test('content-type-scoped exception only unblocks that type', () {
      final e = engineWith(['||ads.com^', '@@||ads.com^\$document']);
      expect(
        e.shouldBlock(url: Uri.parse('https://ads.com/x'), type: ContentType.document),
        isFalse,
      );
      expect(
        e.shouldBlock(url: Uri.parse('https://ads.com/x'), type: ContentType.script),
        isTrue,
      );
    });
  });

  group('third-party option', () {
    test('third-party rule blocks cross-origin only', () {
      final e = engineWith(['||tracker.com^\$third-party']);
      final src = Uri.parse('https://mysite.com/');
      final tp = e.shouldBlock(
        url: Uri.parse('https://tracker.com/t.js'),
        sourceUrl: src,
      );
      expect(tp, isTrue);
      final fp = e.shouldBlock(
        url: Uri.parse('https://tracker.com/t.js'),
        sourceUrl: Uri.parse('https://cdn.tracker.com/'),
      );
      expect(fp, isFalse);
    });
  });

  group('domain option', () {
    test('rule applies only on listed domains', () {
      final e = engineWith(['||ads.com^\$domain=x.com']);
      expect(
        e.shouldBlock(
          url: Uri.parse('https://ads.com/a'),
          sourceUrl: Uri.parse('https://x.com/'),
        ),
        isTrue,
      );
      expect(
        e.shouldBlock(
          url: Uri.parse('https://ads.com/a'),
          sourceUrl: Uri.parse('https://y.com/'),
        ),
        isFalse,
      );
    });
    test('negated domain excludes site', () {
      final e = engineWith(['||ads.com^\$domain=~x.com']);
      expect(
        e.shouldBlock(
          url: Uri.parse('https://ads.com/a'),
          sourceUrl: Uri.parse('https://x.com/'),
        ),
        isFalse,
      );
    });
  });

  group('pattern rules', () {
    test('regex pattern blocks matching url', () {
      final e = engineWith(['/banner_ad/']);
      expect(e.shouldBlock(url: Uri.parse('https://ok.com/banner_ad.png')), isTrue);
      expect(e.shouldBlock(url: Uri.parse('https://ok.com/clean.png')), isFalse);
    });
  });

  group('cosmetic rules', () {
    test('global selector applies to any host', () {
      final e = engineWith(['##.ad-banner']);
      expect(e.cosmeticSelectorsFor('any.com'), contains('.ad-banner'));
    });
    test('domain-scoped selector applies to that host and subdomains', () {
      final e = engineWith(['ex.com##.ad']);
      expect(e.cosmeticSelectorsFor('ex.com'), contains('.ad'));
      expect(e.cosmeticSelectorsFor('www.ex.com'), contains('.ad'));
      expect(e.cosmeticSelectorsFor('other.com'), isEmpty);
    });
    test('cosmetic unhide removes matching selectors', () {
      final e = engineWith(['##.ad', 'ex.com#@#.ad']);
      expect(e.cosmeticSelectorsFor('ex.com'), isNot(contains('.ad')));
      expect(e.cosmeticSelectorsFor('other.com'), contains('.ad'));
    });
  });

  group('site allowlist', () {
    test('allowSite disables network blocking for pages on that host', () {
      final e = engineWith(['||ads.com^']);
      e.allowSite('trusted.com');
      expect(e.isSiteAllowed('trusted.com'), isTrue);
      expect(
        e.shouldBlock(
          url: Uri.parse('https://ads.com/a.js'),
          sourceUrl: Uri.parse('https://trusted.com/'),
        ),
        isFalse,
      );
    });
    test('cosmetic rules still apply on allowed sites', () {
      final e = engineWith(['##.ad']);
      e.allowSite('trusted.com');
      expect(e.cosmeticSelectorsFor('trusted.com'), contains('.ad'));
    });
    test('disallowSite re-enables blocking', () {
      final e = engineWith(['||ads.com^']);
      e.allowSite('trusted.com');
      e.disallowSite('trusted.com');
      expect(
        e.shouldBlock(
          url: Uri.parse('https://ads.com/a.js'),
          sourceUrl: Uri.parse('https://trusted.com/'),
        ),
        isTrue,
      );
    });
  });
}
