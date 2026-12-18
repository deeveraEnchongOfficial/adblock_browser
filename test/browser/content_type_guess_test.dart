import 'package:adblock_browser/adblock/filter_rule.dart';
import 'package:adblock_browser/browser/content_type_guess.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps common extensions', () {
    expect(guessContentType(Uri.parse('https://x.com/a.js')), ContentType.script);
    expect(guessContentType(Uri.parse('https://x.com/a.png?v=2')), ContentType.image);
    expect(guessContentType(Uri.parse('https://x.com/a.css')), ContentType.stylesheet);
    expect(guessContentType(Uri.parse('https://x.com/a.woff2')), ContentType.font);
    expect(guessContentType(Uri.parse('https://x.com/a.mp4')), ContentType.media);
    expect(guessContentType(Uri.parse('https://x.com/a.json')), ContentType.xhr);
    expect(guessContentType(Uri.parse('https://x.com/page')), ContentType.other);
  });
}
