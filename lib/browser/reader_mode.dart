import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'browser_tab.dart';

/// Extracts article content from a loaded page and re-renders it in a clean
/// reader template inside the same WebView. Toggling off reloads the original
/// URL.
class ReaderMode {
  static String? _extractorJs;

  static Future<void> _ensureJs() async {
    _extractorJs ??=
        await rootBundle.loadString('assets/js/reader_extractor.js');
  }

  static bool isActive(BrowserTab tab) => tab.readerSourceUrl != null;

  /// Returns true if reader mode is now ON for [tab].
  static Future<bool> toggle(
      InAppWebViewController controller, BrowserTab tab) async {
    if (tab.readerSourceUrl != null) {
      final original = tab.readerSourceUrl!;
      tab.readerSourceUrl = null;
      await controller.loadUrl(
          urlRequest: URLRequest(url: WebUri(original)));
      return false;
    }
    await _ensureJs();
    final raw = await controller.evaluateJavascript(source: _extractorJs!);
    final decoded = raw is String ? jsonDecode(raw) : raw;
    if (decoded is! Map || decoded['html'] == null) return false;
    tab.readerSourceUrl = tab.url;
    final html = _template(decoded['title'] as String? ?? tab.title,
        decoded['html'] as String);
    await controller.loadData(data: html, baseUrl: WebUri(tab.url));
    return true;
  }

  static String _template(String title, String body) => '''<!DOCTYPE html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<base target="_blank">
<style>
  body{background:#121212;color:#e8e8e8;font-family:-apple-system,Roboto,serif;
       max-width:680px;margin:0 auto;padding:16px;line-height:1.7;font-size:17px}
  h1{color:#fff;font-size:1.5em}
  a{color:#7ab8ff}
  img{max-width:100%;height:auto}
  pre,code{background:#1e1e1e;padding:2px 6px;border-radius:4px;overflow-x:auto}
  blockquote{border-left:3px solid #444;margin-left:0;padding-left:16px;color:#bbb}
</style>
</head><body><h1>$title</h1>$body</body></html>''';
}
