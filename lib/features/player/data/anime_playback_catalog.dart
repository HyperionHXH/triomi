import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/models/source_descriptor.dart';
import '../../../core/source/http_client.dart';
import '../../../core/source/source_api.dart';
import '../../../core/source/source_providers.dart';
import '../../../core/source/source_registry.dart';
import '../../library/data/anime_identity_repository.dart';
import '../../library/data/library_providers.dart';
import '../player_page.dart';

bool matchesPlaybackSource(SourceEntry current, SourceEntry loaded) =>
    current.descriptor.id == loaded.descriptor.id &&
    current.descriptor.type == MediaType.anime &&
    current.supports(SourceCapability.content) &&
    (identical(current.source, loaded.source) ||
        loaded.ruleText != null && current.ruleText == loaded.ruleText);

Future<PlayerArgs> loadAnimePlayback(
  WidgetRef ref,
  MediaItem item, {
  required SourceRequestCancellation owner,
  MediaItem? subject,
}) {
  final library = ref.read(libraryRepositoryProvider);
  final identity = ref.read(animeIdentityRepositoryProvider);
  void checkCancelled() {
    if (owner.token.cancelError case final error?) throw error;
  }

  return owner
      .run(() async {
        final snapshot = await ref.read(sourcesProvider.future);
        checkCancelled();
        final entry = snapshot.enabledEntries
            .where((entry) => entry.descriptor.id == item.sourceId)
            .firstOrNull;
        if (entry == null ||
            entry.descriptor.type != MediaType.anime ||
            !entry.supports(SourceCapability.content) ||
            entry.source is! DetailProvider) {
          throw StateError('播放来源已停用或移除');
        }
        final source = entry.source as DetailProvider;
        final detail = await source.detail(item.sourceSnapshot);
        checkCancelled();
        if (detail.sourceId != item.sourceId ||
            detail.remoteId != item.remoteId ||
            detail.type != MediaType.anime) {
          throw StateError('播放来源返回了其他作品');
        }
        if (source is! ContentProvider) throw StateError('来源不支持播放');
        final chapters = await source.chapters(detail.sourceSnapshot);
        checkCancelled();
        final ids = <String>{};
        if (chapters.any(
          (chapter) =>
              chapter.sourceId != item.sourceId ||
              chapter.remoteId.trim().isEmpty ||
              !ids.add(chapter.remoteId),
        )) {
          throw StateError('播放目录包含无效或重复剧集');
        }
        final history = await library.lastReadOf(item.sourceId, item.remoteId);
        checkCancelled();
        final previous = history?.chapterRemoteId;
        final resumed = previous == null
            ? -1
            : chapters.indexWhere(
                (chapter) => !chapter.locked && chapter.remoteId == previous,
              );
        final index = resumed >= 0
            ? resumed
            : chapters.indexWhere((chapter) => !chapter.locked);
        if (index < 0) throw StateError('没有可播放的剧集');

        void checkSource() {
          if (ref
                  .read(sourcesProvider)
                  .asData
                  ?.value
                  .enabledEntries
                  .any((current) => matchesPlaybackSource(current, entry)) !=
              true) {
            throw StateError('播放来源已停用或更新，请重试');
          }
        }

        checkSource();
        await library.cacheItem(detail);
        checkCancelled();
        checkSource();
        await library.saveChapters(
          itemSourceId: item.sourceId,
          itemRemoteId: item.remoteId,
          chapters: chapters,
        );
        checkCancelled();
        checkSource();
        if (subject != null && subject.sourceId != item.sourceId) {
          await identity.confirm(subject, detail);
          checkCancelled();
          checkSource();
        }
        return PlayerArgs(
          item: detail,
          chapters: chapters,
          initialIndex: index,
          catalogSource: entry,
        );
      })
      .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          owner.cancel('获取播放目录超时');
          throw TimeoutException('获取播放目录超时');
        },
      );
}
