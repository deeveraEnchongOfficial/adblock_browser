import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../browser/providers.dart';

/// Filter-list sources, update action, and the custom-rules editor.
class FiltersScreen extends ConsumerStatefulWidget {
  const FiltersScreen({super.key});

  @override
  ConsumerState<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends ConsumerState<FiltersScreen> {
  bool _updating = false;
  String? _status;

  Future<void> _update() async {
    setState(() {
      _updating = true;
      _status = null;
    });
    final services = ref.read(servicesProvider);
    await services.filters.updateSources();
    setState(() {
      _updating = false;
      _status = 'Filter lists updated — takes effect on next app start';
    });
  }

  Future<void> _editCustomRules() async {
    final services = ref.read(servicesProvider);
    final controller =
        TextEditingController(text: services.filters.customRules.join('\n'));
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom rules'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 12,
            decoration: const InputDecoration(
              hintText: 'One rule per line, e.g.\n||ads.example.com^\n##.ad-box',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (saved == true) {
      services.filters.customRules.clear();
      for (final line in controller.text.split('\n')) {
        services.filters.addCustomRule(line);
      }
      await services.filters.persist();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.read(servicesProvider).filters;
    return Scaffold(
      appBar: AppBar(title: const Text('Ad blocking')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Filter lists',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final source in filters.sources)
            SwitchListTile(
              title: Text(source.name),
              subtitle: Text(
                  source.content == null ? 'Not downloaded yet' : source.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              value: source.enabled,
              onChanged: (v) async {
                source.enabled = v;
                await filters.persist();
                setState(() {});
              },
            ),
          ListTile(
            leading: _updating
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync),
            title: const Text('Update filter lists now'),
            subtitle: _status == null ? null : Text(_status!),
            onTap: _updating ? null : _update,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.rule),
            title: const Text('Custom rules'),
            subtitle:
                Text('${filters.customRules.length} rules — EasyList syntax'),
            onTap: _editCustomRules,
          ),
        ],
      ),
    );
  }
}
