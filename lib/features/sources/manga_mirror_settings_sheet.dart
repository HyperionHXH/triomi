import 'package:flutter/material.dart';

import '../../core/source/jmcomic/jmcomic_client.dart';
import '../../core/source/jmcomic/jmcomic_js_source.dart';
import '../../core/source/manga_mirror_source.dart';

Future<void> showMangaMirrorSettingsSheet(
  BuildContext context,
  MangaMirrorSource source,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _MirrorSettingsSheet(source: source),
);

class _MirrorSettingsSheet extends StatefulWidget {
  const _MirrorSettingsSheet({required this.source});

  final MangaMirrorSource source;

  @override
  State<_MirrorSettingsSheet> createState() => _MirrorSettingsSheetState();
}

class _MirrorSettingsSheetState extends State<_MirrorSettingsSheet> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _save(Future<void> Function() update) async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await update();
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    final jm = source is JmcomicJsSource ? source : null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text('${source.descriptor.name} · 网站线路')),
            RadioGroup<String>(
              groupValue: source.runtimeBaseUrl,
              onChanged: (value) {
                if (!_saving && value != null) _save(() => source.setMirror(value));
              },
              child: Column(
                children: [
                  for (final entry in source.mirrors.entries)
                    RadioListTile<String>(
                      value: entry.key,
                      enabled: !_saving,
                      title: Text(entry.value),
                      subtitle: Text(Uri.parse(entry.key).host),
                    ),
                ],
              ),
            ),
            if (jm != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  key: ValueKey(('jm-api-host', jm.apiHost)),
                  initialValue: jm.apiHost ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'JM API 线路'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('自动选择')),
                    for (final host in jmFallbackHosts)
                      DropdownMenuItem(value: host, child: Text(host)),
                  ],
                  onChanged: _saving ? null : (value) {
                    if (value != null) _save(() => jm.setApiHost(value.isEmpty ? null : value));
                  },
                ),
              ),
            if (_failed) const ListTile(title: Text('线路未保存，请重试')),
          ],
        ),
      ),
    );
  }
}
