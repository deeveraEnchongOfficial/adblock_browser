import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_services.dart';

final servicesProvider = Provider<AppServices>(
  (_) => throw UnimplementedError('servicesProvider must be overridden'),
);

/// Bumped whenever settings change so reading widgets rebuild.
class SettingsVersion extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final settingsVersionProvider =
    NotifierProvider<SettingsVersion, int>(SettingsVersion.new);

/// Live InAppWebViewControllers keyed by tab id — kept outside widget state
/// so tabs survive navigation without reloading.
class TabControllers {
  final Map<String, InAppWebViewController> map = {};
}

final tabControllersProvider = Provider<TabControllers>((_) => TabControllers());
