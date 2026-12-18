import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../data/settings_store.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(settingsVersionProvider);
    final services = ref.read(servicesProvider);
    final s = services.settings;
    final bump = ref.read(settingsVersionProvider.notifier).bump;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Theme'),
            trailing: DropdownButton<ThemeMode>(
              value: s.themeMode,
              items: const [
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('System')),
              ],
              onChanged: (v) async {
                if (v != null) await s.setThemeMode(v);
                bump();
              },
            ),
          ),
          ListTile(
            title: const Text('Search engine'),
            trailing: DropdownButton<String>(
              value: s.searchEngine,
              items: [
                for (final e in SettingsStore.searchEngines.keys)
                  DropdownMenuItem(value: e, child: Text(e)),
              ],
              onChanged: (v) async {
                if (v != null) await s.setSearchEngine(v);
                bump();
              },
            ),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Block ads'),
            subtitle: const Text('Filter ad and tracker requests'),
            value: s.blockAds,
            onChanged: (v) async {
              await s.setBlockAds(v);
              bump();
            },
          ),
          SwitchListTile(
            title: const Text('Block popups & auto-open tabs'),
            subtitle: const Text('Suppress windows not opened by you'),
            value: s.blockPopups,
            onChanged: (v) async {
              await s.setBlockPopups(v);
              bump();
            },
          ),
          const Divider(),
          ListTile(
            title: const Text('Ads blocked (lifetime)'),
            trailing: Text('${s.totalBlocked}',
                style: Theme.of(context).textTheme.titleLarge),
          ),
        ],
      ),
    );
  }
}
