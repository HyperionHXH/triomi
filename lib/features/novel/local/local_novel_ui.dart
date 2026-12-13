import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../library/data/library_providers.dart';
import '../../library/data/library_repository.dart';
import '../reader/novel_reader_page.dart';
import 'local_novel_format.dart';
import 'local_novel_image.dart';
import 'local_novel_library.dart';
import 'local_novel_picker.dart';

String _errorMessage(Object error) => switch (error) {
  FormatException(:final message) => message,
  FileSystemException() => '无法访问文件或存储空间不足',
  PlatformException(:final message) => message ?? '无法打开文件选择器',
  _ => '请确认文件可读取且未加密',
};

void _notify(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

Future<void> importLocalNovels(
  BuildContext context,
  WidgetRef ref, {
  List<PickedLocalNovel>? files,
  bool directory = false,
  bool Function()? isCancelled,
  String? expectedId,
}) async {
  final store = ref.read(localNovelLibraryProvider);
  List<PickedLocalNovel> selected = const [];
  try {
    selected =
        files ??
        await pickLocalNovels(directory: directory, isCancelled: isCancelled);
    if (!context.mounted || selected.isEmpty) return;
    final failures = <(PickedLocalNovel, String)>[];
    var added = 0, duplicates = 0;
    for (final file in selected) {
      if (!context.mounted) return;
      if (isCancelled?.call() == true) break;
      if (file.error case final reason?) {
        failures.add((file, reason));
        continue;
      }
      try {
        final result = await store.importFile(
          File(file.path),
          file.name,
          expectedId: expectedId,
        );
        result.duplicate ? duplicates++ : added++;
        await deleteLocalNovelPickerCopies([file]);
      } catch (error) {
        failures.add((file, _errorMessage(error)));
      }
    }
    if (!context.mounted) return;
    if (added > 0) ref.invalidate(localNovelFilesProvider);
    if (isCancelled?.call() == true) {
      _notify(context, added == 0 ? '已取消导入' : '已取消，保留已导入的 $added 本');
      return;
    }
    if (failures.isEmpty) {
      _notify(context, added > 0 ? '已导入 $added 本' : '所选书籍已存在');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(added == 0 ? '导入失败' : '已导入 $added 本'),
        content: SizedBox(
          width: 440,
          child: ListView(
            shrinkWrap: true,
            children: [
              if (duplicates > 0) Text('已存在 $duplicates 本'),
              for (final (file, reason) in failures)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(file.name),
                  subtitle: Text(reason),
                  trailing:
                      file.path.isNotEmpty &&
                          file.name.toLowerCase().endsWith('.txt') &&
                          expectedId == null
                      ? TextButton(
                          onPressed: () async {
                            final encoding = await showDialog<String>(
                              context: dialog,
                              builder: (context) => SimpleDialog(
                                title: const Text('选择编码'),
                                children: [
                                  for (final (id, label) in [
                                    ('utf-8', 'UTF-8'),
                                    ('utf-16le', 'UTF-16 LE'),
                                    ('utf-16be', 'UTF-16 BE'),
                                    ('gb18030', 'GB18030'),
                                  ])
                                    SimpleDialogOption(
                                      onPressed: () =>
                                          Navigator.pop(context, id),
                                      child: Text(label),
                                    ),
                                ],
                              ),
                            );
                            if (encoding == null || !dialog.mounted) return;
                            try {
                              await store.importFile(
                                File(file.path),
                                file.name,
                                textEncoding: encoding,
                              );
                              if (context.mounted) {
                                ref.invalidate(localNovelFilesProvider);
                                _notify(context, '已导入');
                              }
                              if (dialog.mounted) Navigator.pop(dialog);
                            } catch (error) {
                              if (dialog.mounted) {
                                _notify(dialog, _errorMessage(error));
                              }
                            }
                          },
                          child: const Text('换编码'),
                        )
                      : null,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  } catch (error) {
    if (context.mounted) _notify(context, _errorMessage(error));
  } finally {
    await deleteLocalNovelPickerCopies(selected);
  }
}

Future<void> openLocalNovel(
  BuildContext context,
  WidgetRef ref,
  MediaItem item, {
  int? chapterIndex,
}) async {
  final store = ref.read(localNovelLibraryProvider);
  final library = store.library;
  LocalNovelBook? book;
  String? issue;
  try {
    book = await store.open(item);
  } on FormatException catch (error) {
    issue = error.message;
  } catch (error) {
    if (context.mounted) _notify(context, _errorMessage(error));
    return;
  }
  if (!context.mounted) return;
  if (book == null) {
    final restore = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('书籍文件缺失'),
        content: issue == null ? null : Text(issue),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('重新选择文件'),
          ),
        ],
      ),
    );
    if (restore == true && context.mounted) {
      await importLocalNovels(context, ref, expectedId: item.remoteId);
      if (!context.mounted) return;
      try {
        if (await store.open(item) != null && context.mounted) {
          await openLocalNovel(context, ref, item, chapterIndex: chapterIndex);
        }
      } on FormatException {
        // A cancelled or unsuccessful replacement leaves the original error visible on next open.
      }
    }
    return;
  }
  final saved = await library.lastReadOf(item.sourceId, item.remoteId);
  if (!context.mounted) return;
  final chapters = book.chapters;
  final savedIndex = chapters.indexWhere(
    (chapter) => chapter.remoteId == saved?.chapterRemoteId,
  );
  final reader = NovelReaderPage(
    args: NovelReaderArgs(
      item: item,
      chapters: chapters,
      initialIndex: chapterIndex ?? (savedIndex < 0 ? 0 : savedIndex),
      localBook: book,
    ),
  );
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push<void>(MaterialPageRoute<void>(builder: (_) => reader));
  if (context.mounted) {
    ref.invalidate(historyProvider);
    ref.invalidate(historyByTypeProvider);
  }
}

/// Returns failed book IDs, or null when the confirmation was cancelled.
Future<Set<String>?> removeLocalNovelCopies(
  BuildContext context,
  WidgetRef ref,
  List<MediaItem> items,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('移除 ${items.length} 本本地小说？'),
      content: const Text('只删除应用内副本，保留原文件。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('移除'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return null;
  final library = ref.read(localNovelLibraryProvider);
  final failed = <String>{};
  String? reason;
  for (final item in items) {
    try {
      await library.remove(item);
    } catch (error) {
      failed.add(item.remoteId);
      reason ??= error is FileSystemException ? '无法删除应用内副本' : '移除未完成，请重试';
    }
  }
  if (context.mounted) {
    ref.invalidate(localNovelFilesProvider);
    if (reason != null) _notify(context, '${failed.length} 本未能移除：$reason');
  }
  return failed;
}

class LocalNovelBookCard extends ConsumerWidget {
  const LocalNovelBookCard({
    super.key,
    required this.view,
    required this.onSelect,
    this.selected,
  });

  final LibraryItemView view;
  final VoidCallback onSelect;
  final bool? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = view.item;
    final theme = Theme.of(context);
    final book = ref.watch(localNovelFilesProvider(item)).asData?.value;
    final cover = book?.cover;
    final format = LocalNovelLibrary.formatOf(item);
    final progress = view.entry.progress.toInt();
    void actions() => _actions(context, ref, book);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: selected == null
            ? () => openLocalNovel(context, ref, item)
            : onSelect,
        onLongPress: selected == null ? onSelect : null,
        onSecondaryTap: selected == null ? actions : onSelect,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                height: 72,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: cover != null
                      ? Image(
                          image: LocalNovelImage(book!, cover),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _placeholder(theme, format),
                        )
                      : _placeholder(theme, format),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.author case final author? when author.isNotEmpty)
                      Text(
                        author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (progress > 0)
                      Text('第 $progress 章', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (selected case final checked?)
                Checkbox(
                  value: checked,
                  semanticLabel: item.title,
                  onChanged: (_) => onSelect(),
                )
              else
                IconButton(
                  onPressed: actions,
                  tooltip: '书籍操作',
                  icon: const Icon(Icons.more_vert),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(ThemeData theme, LocalNovelFormat? format) => ColoredBox(
    color: theme.colorScheme.secondaryContainer,
    child: Center(
      child: Text(
        format?.name.toUpperCase() ?? '小说',
        style: theme.textTheme.labelSmall,
      ),
    ),
  );

  Future<void> _actions(
    BuildContext context,
    WidgetRef ref,
    LocalNovelBook? book,
  ) async {
    final item = view.item;
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (book?.metadata != null)
            ListTile(
              leading: const Icon(Icons.list),
              title: const Text('目录'),
              onTap: () => Navigator.pop(context, 'toc'),
            ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('书籍信息'),
            onTap: () => Navigator.pop(context, 'info'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('移除'),
            onTap: () => Navigator.pop(context, 'remove'),
          ),
        ],
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case 'toc':
        final chapters = book!.chapters;
        final index = await showModalBottomSheet<int>(
          context: context,
          useSafeArea: true,
          builder: (context) => ListView.builder(
            itemCount: chapters.length,
            itemBuilder: (context, index) => ListTile(
              title: Text(chapters[index].title),
              subtitle: chapters[index].volumeTitle == null
                  ? null
                  : Text(chapters[index].volumeTitle!),
              onTap: () => Navigator.pop(context, index),
            ),
          ),
        );
        if (index != null && context.mounted) {
          await openLocalNovel(context, ref, item, chapterIndex: index);
        }
      case 'info':
        final size = book == null ? null : (await book.file.stat()).size;
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(item.title),
            content: Text(
              [
                if (item.author != null) item.author!,
                if (LocalNovelLibrary.formatOf(item) case final format?)
                  format.name.toUpperCase(),
                if (size != null) '${(size / 1024).toStringAsFixed(0)} KiB',
              ].join(' · '),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('关闭'),
              ),
            ],
          ),
        );
      case 'remove':
        await removeLocalNovelCopies(context, ref, [item]);
    }
  }
}
