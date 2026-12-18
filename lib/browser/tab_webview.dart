import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

import '../app_services.dart';
import '../data/downloads_dao.dart';
import 'content_type_guess.dart';
import 'cosmetic_injector.dart';
import 'navigation_guard.dart';
import 'providers.dart';
import 'tab_manager.dart';

/// One tab's WebView with all ad/popup blocking wired in. Instances are kept
/// alive inside an IndexedStack by [BrowserScreen].
class TabWebView extends ConsumerStatefulWidget {
  const TabWebView({super.key, required this.tab});

  final BrowserTab tab;

  @override
  ConsumerState<TabWebView> createState() => _TabWebViewState();
}

class _TabWebViewState extends ConsumerState<TabWebView> {
  @override
  Widget build(BuildContext context) {
    final services = ref.watch(servicesProvider);
    final tab = widget.tab;
    final host = Uri.tryParse(tab.url)?.host ?? '';
    final site = services.siteSettingsFor(host);
    final guard = NavigationGuard(services.engine, services.settings);
    final tm = ref.read(tabManagerProvider.notifier);

    return InAppWebView(
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: !site.blockJs,
        blockNetworkImage: site.blockImages,
        domStorageEnabled: true,
        useShouldOverrideUrlLoading: true,
        useShouldInterceptRequest: true,
        supportMultipleWindows: true,
        javaScriptCanOpenWindowsAutomatically: false,
        mediaPlaybackRequiresUserGesture: true,
        incognito: tab.incognito,
        cacheEnabled: !tab.incognito,
        useOnDownloadStart: true,
        useOnLoadResource: false,
        transparentBackground: false,
        allowsInlineMediaPlayback: true,
        supportZoom: true,
        builtInZoomControls: true,
        displayZoomControls: false,
      ),
      initialUrlRequest: URLRequest(url: WebUri(tab.url)),
      onWebViewCreated: (controller) {
        ref.read(tabControllersProvider).map[tab.id] = controller;
      },
      shouldInterceptRequest: (controller, request) async {
        final url = request.url.uriValue;
        if (request.isForMainFrame ?? false) return null; // handled by guard
        if (!services.settings.blockAds) return null;
        final blocked = services.engine.shouldBlock(
          url: url,
          sourceUrl: Uri.tryParse(tab.url),
          type: guessContentType(url),
        );
        if (blocked) {
          tm.incrementBlocked(tab.id);
          services.settings.incrementBlocked(1);
          return WebResourceResponse(
            data: Uint8List(0),
            statusCode: 200,
            reasonPhrase: 'OK',
            contentType: 'text/plain',
          );
        }
        return null;
      },
      shouldOverrideUrlLoading: (controller, action) async {
        final url = action.request.url?.uriValue;
        if (url == null) return NavigationActionPolicy.ALLOW;
        final decision = guard.decide(
          url: url,
          hasGesture: action.hasGesture ?? false,
          isMainFrame: action.isForMainFrame,
          sourceUrl: Uri.tryParse(tab.url),
        );
        switch (decision) {
          case NavigationDecision.allow:
            return NavigationActionPolicy.ALLOW;
          case NavigationDecision.blockAd:
          case NavigationDecision.blockPopup:
            tm.incrementBlocked(tab.id);
            services.settings.incrementBlocked(1);
            return NavigationActionPolicy.CANCEL;
          case NavigationDecision.blockScheme:
            return NavigationActionPolicy.CANCEL;
        }
      },
      onCreateWindow: (controller, action) async {
        final url = action.request.url?.uriValue;
        final decision = guard.decideWindowOpen(
          url: url ?? Uri.parse('about:blank'),
          isUserGesture: action.hasGesture ?? false,
        );
        if (decision == WindowDecision.openTab && url != null) {
          tm.openTab(url.toString(), incognito: tab.incognito);
        } else if (decision == WindowDecision.blockPopup) {
          tm.incrementBlocked(tab.id);
          services.settings.incrementBlocked(1);
        }
        // We manage new windows ourselves as real tabs.
        return false;
      },
      onTitleChanged: (controller, title) {
        if (title != null) tm.updateTab(tab.id, title: title);
      },
      onProgressChanged: (controller, progress) {
        tm.updateTabOnly(tab.id, (t) => t.progress = progress / 100);
      },
      onLoadStart: (controller, url) {
        tm.updateTab(tab.id, url: url?.toString() ?? tab.url, isLoading: true);
      },
      onLoadStop: (controller, url) async {
        tm.updateTab(tab.id, url: url?.toString() ?? tab.url, isLoading: false);
        // Cosmetic filtering (element hiding) for this host.
        final selectors = services.engine.cosmeticSelectorsFor(url?.host ?? '');
        final js = cosmeticInjectionJs(selectors);
        if (js.isNotEmpty) await controller.evaluateJavascript(source: js);
      },
      onUpdateVisitedHistory: (controller, url, isReload) {
        if (!tab.incognito && url != null) {
          services.history.add(url.toString(), tab.title);
        }
      },
      onDownloadStartRequest: (controller, request) async {
        await _handleDownload(
          url: request.url.uriValue.toString(),
          suggestedName: request.suggestedFilename,
          services: services,
        );
      },
    );
  }

  Future<void> _handleDownload({
    required String url,
    required String? suggestedName,
    required AppServices services,
  }) async {
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) return;
      final dir = await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
      final name = suggestedName ??
          Uri.parse(url).pathSegments.lastOrNull ??
          'download_${DateTime.now().millisecondsSinceEpoch}';
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(res.bodyBytes);
      await services.downloads.add(DownloadItem(
        url: url,
        path: file.path,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Downloaded $name')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Download failed')));
      }
    }
  }
}
