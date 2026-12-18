import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';
import '../data/site_settings_dao.dart';

/// Bottom sheet with per-site toggles: allow ads, block JS, block images.
class SiteSettingsSheet extends ConsumerStatefulWidget {
  const SiteSettingsSheet({super.key, required this.host, required this.tabId});

  final String host;
  final String tabId;

  @override
  ConsumerState<SiteSettingsSheet> createState() => _SiteSettingsSheetState();
}

class _SiteSettingsSheetState extends ConsumerState<SiteSettingsSheet> {
  late SiteSettings _s;

  @override
  void initState() {
    super.initState();
    _s = ref.read(servicesProvider).siteSettingsFor(widget.host);
  }

  Future<void> _save() async {
    await ref.read(servicesProvider).saveSiteSettings(_s);
    // Reload the tab so settings take effect immediately.
    await ref
        .read(tabControllersProvider)
        .map[widget.tabId]
        ?.reload();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(widget.host,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          SwitchListTile(
            title: const Text('Allow ads on this site'),
            value: _s.allowAds,
            onChanged: (v) => setState(
                () => _s = SiteSettings(
                    host: _s.host,
                    allowAds: v,
                    blockJs: _s.blockJs,
                    blockImages: _s.blockImages)),
          ),
          SwitchListTile(
            title: const Text('Block JavaScript'),
            value: _s.blockJs,
            onChanged: (v) => setState(
                () => _s = SiteSettings(
                    host: _s.host,
                    allowAds: _s.allowAds,
                    blockJs: v,
                    blockImages: _s.blockImages)),
          ),
          SwitchListTile(
            title: const Text('Block images'),
            value: _s.blockImages,
            onChanged: (v) => setState(
                () => _s = SiteSettings(
                    host: _s.host,
                    allowAds: _s.allowAds,
                    blockJs: _s.blockJs,
                    blockImages: v)),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
                onPressed: _save, child: const Text('Apply')),
          ),
        ],
      ),
    );
  }
}
