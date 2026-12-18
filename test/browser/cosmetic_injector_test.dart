import 'package:adblock_browser/browser/cosmetic_injector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty selectors produce empty string', () {
    expect(cosmeticInjectionJs([]), '');
  });

  test('produces a style injection containing all selectors', () {
    final js = cosmeticInjectionJs(['.ad', '#banner']);
    expect(js, contains('.ad,#banner'));
    expect(js, contains('display:none!important'));
    expect(js, contains('MutationObserver'));
  });

  test('escapes double quotes in selectors', () {
    final js = cosmeticInjectionJs(['div[id="ad"]']);
    expect(js, contains(r'div[id=\"ad\"]'));
    expect(js, isNot(contains('""')));
  });
}
