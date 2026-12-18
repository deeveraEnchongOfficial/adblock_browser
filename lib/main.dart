import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_services.dart';
import 'browser/providers.dart';
import 'ui/browser_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.load();
  runApp(
    ProviderScope(
      overrides: [servicesProvider.overrideWithValue(services)],
      child: const AdBlockBrowserApp(),
    ),
  );
}

class AdBlockBrowserApp extends ConsumerWidget {
  const AdBlockBrowserApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsVersionProvider);
    final themeMode = ref.read(servicesProvider).settings.themeMode;
    return MaterialApp(
      title: 'AdBlock Browser',
      themeMode: themeMode,
      theme: ThemeData(colorSchemeSeed: Colors.blue, brightness: Brightness.light),
      darkTheme: ThemeData(
          colorSchemeSeed: Colors.blue, brightness: Brightness.dark),
      home: const BrowserScreen(),
    );
  }
}
