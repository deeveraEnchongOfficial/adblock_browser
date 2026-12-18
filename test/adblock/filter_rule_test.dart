import 'package:adblock_browser/adblock/filter_rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FilterRule.parse', () {
    test('returns null for comment lines', () {
      expect(FilterRule.parse('! this is a comment'), isNull);
      expect(FilterRule.parse('[Adblock Plus 2.0]'), isNull);
    });

    test('returns null for empty or whitespace lines', () {
      expect(FilterRule.parse(''), isNull);
      expect(FilterRule.parse('   '), isNull);
    });

    test('returns null for unparseable garbage', () {
      expect(FilterRule.parse('%%%'), isNull);
    });

    test('parses host-anchor rule ||ads.com^', () {
      final rule = FilterRule.parse('||ads.com^');
      expect(rule, isNotNull);
      expect(rule!.kind, RuleKind.network);
      expect(rule.hostAnchor, 'ads.com');
    });

    test('parses exception rule @@||ex.com^', () {
      final rule = FilterRule.parse('@@||ex.com^');
      expect(rule!.kind, RuleKind.exception);
      expect(rule.hostAnchor, 'ex.com');
    });

    test('parses global cosmetic hide ##.ad-banner', () {
      final rule = FilterRule.parse('##.ad-banner');
      expect(rule!.kind, RuleKind.cosmeticHide);
      expect(rule.selector, '.ad-banner');
      expect(rule.domainOptions, isEmpty);
    });

    test('parses domain-scoped cosmetic ex.com##.ad', () {
      final rule = FilterRule.parse('ex.com##.ad');
      expect(rule!.kind, RuleKind.cosmeticHide);
      expect(rule.selector, '.ad');
      expect(rule.domainOptions, contains('ex.com'));
    });

    test('parses multiple cosmetic domains a.com,b.com##.ad', () {
      final rule = FilterRule.parse('a.com,b.com##.ad');
      expect(rule!.domainOptions, containsAll(['a.com', 'b.com']));
    });

    test('parses cosmetic unhide #@#.ad', () {
      final rule = FilterRule.parse('ex.com#@#.ad');
      expect(rule!.kind, RuleKind.cosmeticUnhide);
      expect(rule.selector, '.ad');
    });

    test('parses content-type and third-party options', () {
      final rule = FilterRule.parse('||a.com^\$third-party,script');
      expect(rule!.contentTypes, contains(ContentType.script));
      expect(rule.thirdParty, isTrue);
    });

    test('parses negated third-party ~third-party', () {
      final rule = FilterRule.parse('||a.com^\$~third-party');
      expect(rule!.thirdParty, isFalse);
    });

    test('parses domain option with negation', () {
      final rule = FilterRule.parse('||a.com^\$domain=x.com|~y.com');
      expect(rule!.domainOptions, containsAll(['x.com', '!y.com']));
    });

    test('parses regex rule /banner.*/', () {
      final rule = FilterRule.parse('/banner.*/');
      expect(rule, isNotNull);
      expect(rule!.kind, RuleKind.network);
      expect(rule.pattern, isNotNull);
      expect(rule.pattern!.hasMatch('/banner_2x.png'), isTrue);
    });

    test('parses wildcard pattern into RegExp', () {
      final rule = FilterRule.parse('/adsbygoogle*');
      expect(rule!.pattern!.hasMatch('/adsbygoogle123'), isTrue);
    });

    test('parses image option', () {
      final rule = FilterRule.parse('||img.com^\$image');
      expect(rule!.contentTypes, contains(ContentType.image));
    });
  });
}
