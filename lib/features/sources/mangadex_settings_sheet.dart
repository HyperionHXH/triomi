import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/source/mangadex_preferences.dart';
import '../../core/storage/preferences.dart';

Future<void> showMangaDexSettingsSheet(BuildContext context) async {
  final preferences = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(preferencesProvider);
  var dataSaver = preferences.get<bool>(mangaDexDataSaverKey) ?? false;
  var saving = false;
  var failed = false;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) => SafeArea(
        child: SwitchListTile(
          title: const Text('MangaDex 低流量图片'),
          subtitle: Text(failed
              ? '图片偏好保存失败，请重试。'
              : '在线章节优先使用低流量图片；缓存与下载不变。'),
          value: dataSaver,
          onChanged: saving
              ? null
              : (value) async {
                  setSheetState(() {
                    saving = true;
                    failed = false;
                  });
                  try {
                    await preferences.set(mangaDexDataSaverKey, value);
                    dataSaver = value;
                  } catch (_) {
                    failed = true;
                  } finally {
                    if (context.mounted) setSheetState(() => saving = false);
                  }
                },
        ),
      ),
    ),
  );
}
