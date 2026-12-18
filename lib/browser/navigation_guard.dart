import '../adblock/adblock_engine.dart';
import '../adblock/filter_rule.dart';
import '../data/settings_store.dart';

enum NavigationDecision { allow, blockAd, blockPopup, blockScheme }

enum WindowDecision { openTab, blockPopup }

/// Pure decision layer between WebView callbacks and the blocking engine —
/// kept WebView-free so every branch is unit-testable.
class NavigationGuard {
  NavigationGuard(this.engine, this.settings);

  final AdBlockEngine engine;
  final SettingsStore settings;

  static const _webSchemes = {'http', 'https', 'about', 'data', 'file'};

  /// Decide what to do with a main/sub-frame navigation request.
  NavigationDecision decide({
    required Uri url,
    required bool hasGesture,
    required bool isMainFrame,
    Uri? sourceUrl,
  }) {
    if (!_webSchemes.contains(url.scheme)) return NavigationDecision.blockScheme;
    if (!settings.blockAds) return NavigationDecision.allow;
    if (isMainFrame && !hasGesture) {
      // Non-gesture top-level navigation (popup redirect / forced tab).
      final blocked = engine.shouldBlock(
        url: url,
        sourceUrl: sourceUrl,
        type: ContentType.document,
      );
      if (blocked) return NavigationDecision.blockAd;
    }
    return NavigationDecision.allow;
  }

  /// Decide whether a `window.open` / target=_blank becomes a real tab.
  WindowDecision decideWindowOpen({required Uri url, required bool isUserGesture}) {
    if (!settings.blockPopups) return WindowDecision.openTab;
    if (!isUserGesture) return WindowDecision.blockPopup;
    if (settings.blockAds &&
        engine.shouldBlock(url: url, type: ContentType.popup)) {
      return WindowDecision.blockPopup;
    }
    return WindowDecision.openTab;
  }
}
