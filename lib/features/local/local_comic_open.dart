import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/media_item.dart';
import '../../core/source/source_providers.dart';
import '../library/data/library_providers.dart';
import '../reader/manga_reader_page.dart';

const localComicChannel = MethodChannel('triomi/platform');

/// Picks local comic files (ZIP/CBZ or images) and links them in place.
///
/// The platform picker allows multiple selections; the active local manga
/// source validates every path and returns the linked works in the same order.
/// Returns an empty list when the picker is cancelled.
Future<List<MediaItem>> pickAndLinkLocalComicFiles(WidgetRef ref) async {
  final source = activeLocalMangaSource(ref);
  final selected = await localComicChannel.invokeMapMethod<String, Object?>(
    'pickLocalComic',
    const <String, Object?>{'directory': false},
  );
  if (selected == null) return const <MediaItem>[];
  final raw = selected['paths'];
  if (raw is! List) return const <MediaItem>[];
  final paths = <String>[
    for (final value in raw)
      if (value is String && value.trim().isNotEmpty) value,
  ];
  if (paths.isEmpty) return const <MediaItem>[];
  return source.linkFiles(paths);
}

/// Opens a linked local work directly in the manga reader.
///
/// Chapters come from the live local manga source; the chapter index and page
/// are restored from the existing history cache so reading resumes where it
/// stopped. Nothing is copied and the work is not added to the shelf.
Future<void> openLocalMangaReader(
  BuildContext context,
  WidgetRef ref,
  MediaItem item,
) async {
  final source = activeLocalMangaSource(ref);
  final resolved = item.coverUrl == null ? await source.detail(item) : item;
  final chapters = await source.chapters(resolved);
  if (!context.mounted) return;
  if (chapters.isEmpty) {
    throw StateError('此文件没有可阅读的页面');
  }
  var initialIndex = 0;
  final last = await ref
      .read(libraryRepositoryProvider)
      .lastReadOf(resolved.sourceId, resolved.remoteId);
  if (last != null) {
    final index = chapters.indexWhere(
      (chapter) =>
          chapter.sourceId == resolved.sourceId &&
          chapter.remoteId == last.chapterRemoteId,
    );
    if (index >= 0) initialIndex = index;
  }
  if (!context.mounted) return;
  await Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => MangaReaderPage(
        args: MangaReaderArgs(
          item: resolved,
          chapters: chapters,
          initialIndex: initialIndex,
        ),
      ),
    ),
  );
}
