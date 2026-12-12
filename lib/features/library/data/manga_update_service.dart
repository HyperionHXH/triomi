import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/models/chapter.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/models/source_exception.dart';
import '../../../core/source/js/js_source.dart';
import '../../../core/source/source_api.dart';
import '../../../core/source/source_providers.dart';
import '../../../core/source/source_registry.dart';
import '../../../core/storage/preferences.dart';
import '../../downloads/data/download_providers.dart';
import '../../local/local_manga_source.dart';
import 'library_repository.dart';
import 'manga_smart_update_policy.dart';

typedef MangaUpdateChapter = ({
  MangaUpdateChapterRow update,
  ChapterRow chapter,
  bool isRead,
});

final mangaUpdateChaptersProvider =
    StreamProvider.autoDispose<List<MangaUpdateChapter>>((ref) {
      final db = ref.watch(databaseProvider);
      final updates = db.mangaUpdateChapters;
      final chapters = db.chapters;
      final states = db.mangaChapterStates;
      final query =
          db.select(updates).join([
            innerJoin(
              chapters,
              chapters.itemSourceId.equalsExp(updates.sourceId) &
                  chapters.itemRemoteId.equalsExp(updates.remoteId) &
                  chapters.sourceId.equalsExp(updates.sourceId) &
                  chapters.remoteId.equalsExp(updates.chapterId),
            ),
            leftOuterJoin(
              states,
              states.sourceId.equalsExp(updates.sourceId) &
                  states.remoteId.equalsExp(updates.remoteId) &
                  states.chapterSourceId.equalsExp(updates.sourceId) &
                  states.chapterRemoteId.equalsExp(updates.chapterId),
            ),
          ])..orderBy([
            OrderingTerm.desc(updates.discoveredAt),
            OrderingTerm.asc(updates.sourceId),
            OrderingTerm.asc(updates.remoteId),
            OrderingTerm.desc(chapters.sortIndex),
          ]);
      return query.watch().map(
        (rows) => [
          for (final row in rows)
            (
              update: row.readTable(updates),
              chapter: row.readTable(chapters),
              isRead: row.readTableOrNull(states)?.isRead ?? false,
            ),
        ],
      );
    });

final mangaUpdateLibraryProvider = FutureProvider(
  (ref) =>
      LibraryRepository(ref.watch(databaseProvider))
          .listLibrary(type: MediaType.manga, revealHidden: true),
);

class MangaUpdateOptions {
  const MangaUpdateOptions({
    this.categories = const {},
    this.sources = const {},
    this.perSource = 1,
    this.wifiOnly = true,
    this.batteryNotLow = true,
    this.skipCompleted = true,
    this.autoDownload = false,
    this.smartUpdate = false,
  });
  final Set<int> categories;
  final Set<String> sources;
  final int perSource;
  final bool wifiOnly, batteryNotLow, skipCompleted, autoDownload, smartUpdate;
  factory MangaUpdateOptions.load(Preferences prefs) {
    final raw = prefs.get<Object?>('manga.updates.options');
    final row = raw is Map ? raw : const <String, Object?>{};
    final categories = row['categories'];
    final sources = row['sources'];
    final lanes = row['perSource'];
    return MangaUpdateOptions(
      categories: categories is List ? categories.whereType<int>().toSet() : const {},
      sources: sources is List ? sources.whereType<String>().toSet() : const {},
      perSource: lanes is num && lanes.isFinite ? lanes.toInt().clamp(1, 3) : 1,
      wifiOnly: row['wifiOnly'] != false,
      batteryNotLow: row['batteryNotLow'] != false,
      skipCompleted: row['skipCompleted'] != false,
      autoDownload: row['autoDownload'] == true,
      smartUpdate: row['smartUpdate'] == true,
    );
  }
  Map<String, Object?> toJson() => {
    'categories': categories.toList(),
    'sources': sources.toList(),
    'perSource': perSource,
    'wifiOnly': wifiOnly,
    'batteryNotLow': batteryNotLow,
    'skipCompleted': skipCompleted,
    'autoDownload': autoDownload,
    'smartUpdate': smartUpdate,
  };
}

class _MangaUpdateCancelled implements Exception {
  const _MangaUpdateCancelled();
}

class MangaUpdateService {
  MangaUpdateService({
    required this.db,
    required this.snapshot,
    required this.options,
    required this.constraintsAllow,
    this.downloadNew,
    this.shouldContinue,
  });
  final AppDatabase db;
  final Future<SourceRegistrySnapshot> Function() snapshot;
  final MangaUpdateOptions options;
  final Future<bool> Function() constraintsAllow;
  final bool Function()? shouldContinue;
  final Future<void> Function(
    MediaItem item,
    List<Chapter> chapters,
    Set<String> ids,
  )?
  downloadNew;
  bool _cancelled = false, _running = false;
  bool _constraintsInterrupted = false;
  bool get constraintsInterrupted => _constraintsInterrupted;
  bool get wasCancelled => _cancelled;
  Completer<void>? _done;
  int completed = 0, total = 0;
  final _progress = StreamController<(int, int)>.broadcast(sync: true);
  Stream<(int, int)> get progress => _progress.stream;
  void cancel() => _cancelled = true;
  Future<void> dispose() async {
    cancel();
    await _done?.future;
    await _progress.close();
  }

  Future<void> enqueue({
    Set<String>? itemKeys,
    bool onlyFailed = false,
    bool preservePending = false,
    bool? applySmartPolicy,
    DateTime? now,
  }) async {
    final library = await LibraryRepository(db)
        .listLibrary(type: MediaType.manga, revealHidden: true);
    final snapshot = await LibraryRepository(db)
        .categorySnapshot(type: MediaType.manga);
    final useSmartPolicy =
        options.smartUpdate &&
        (applySmartPolicy ?? preservePending) &&
        itemKeys == null &&
        !onlyFailed;
    final latestDiscovered = <(String, String), DateTime>{};
    if (useSmartPolicy) {
      final table = db.mangaUpdateChapters;
      final latest = table.discoveredAt.max();
      final query = db.selectOnly(table)
        ..addColumns([table.sourceId, table.remoteId, latest])
        ..groupBy([table.sourceId, table.remoteId]);
      for (final row in await query.get()) {
        latestDiscovered[(row.read(table.sourceId)!, row.read(table.remoteId)!)] =
            row.read(latest)!;
      }
    }
    final eligible = {
      for (final item in library)
        if (snapshot.categories.any(
          (category) =>
              options.categories.contains(category.id) &&
              snapshot.belongs(category, item),
        ))
          '${item.item.sourceId}\u0000${item.item.remoteId}',
    };
    for (final item in library) {
      final key = '${item.item.sourceId}\u0000${item.item.remoteId}';
      if (itemKeys != null && !itemKeys.contains(key)) continue;
      if (options.sources.isNotEmpty &&
          !options.sources.contains(item.item.sourceId)) {
        continue;
      }
      if (options.categories.isNotEmpty && !eligible.contains(key)) continue;
      if (options.skipCompleted && item.item.statusLabel == '已完结') {
        continue;
      }
      final old =
          await (db.select(db.mangaUpdates)..where(
                (t) =>
                    t.sourceId.equals(item.item.sourceId) &
                    t.remoteId.equals(item.item.remoteId),
              ))
              .getSingleOrNull();
      if (onlyFailed && old?.status != 'failed' && old?.status != 'deferred') {
        continue;
      }
      if (preservePending &&
          old != null &&
          (old.status == 'queued' ||
              old.status == 'running' ||
              old.status == 'deferred')) {
        continue;
      }
      if (useSmartPolicy) {
        final decision = MangaSmartUpdatePolicy.evaluate(
          unreadCount: item.entry.unreadCount,
          checkedAt: old?.checkedAt,
          lastNewChapterAt:
              latestDiscovered[(item.item.sourceId, item.item.remoteId)],
          lastAdded: old?.added ?? 0,
          lastStatus: old?.status,
          now: now,
        );
        if (!decision.shouldCheck) continue;
      }
      await db
          .into(db.mangaUpdates)
          .insertOnConflictUpdate(
            MangaUpdatesCompanion.insert(
              sourceId: item.item.sourceId,
              remoteId: item.item.remoteId,
              status: const Value('queued'),
            ),
          );
    }
  }

  Future<void> run({Set<String>? itemKeys}) async {
    if (_running) return;
    _running = true;
    _cancelled = false;
    _constraintsInterrupted = false;
    completed = 0;
    _done = Completer<void>();
    try {
      await _drainAutoDownloads(itemKeys: itemKeys);
      final queued =
          await (db.select(db.mangaUpdates)..where(
                (t) =>
                    t.status.equals('queued') |
                    t.status.equals('running') |
                    t.status.equals('deferred'),
              ))
              .get();
      final entries = await LibraryRepository(db)
          .listLibrary(type: MediaType.manga, revealHidden: true);
      final eligible = {
        for (final entry in entries)
          if (!options.skipCompleted || entry.item.statusLabel != '已完结')
            '${entry.item.sourceId}\u0000${entry.item.remoteId}',
      };
      final snapshot = await LibraryRepository(db)
          .categorySnapshot(type: MediaType.manga);
      final categoryKeys = {
        for (final entry in entries)
          if (snapshot.categories.any(
            (category) =>
                options.categories.contains(category.id) &&
                snapshot.belongs(category, entry),
          ))
            '${entry.item.sourceId}\u0000${entry.item.remoteId}',
      };
      final rows = queued
          .where(
            (row) =>
                (itemKeys == null ||
                    itemKeys.contains(
                      '${row.sourceId}\u0000${row.remoteId}',
                    )) &&
                eligible.contains('${row.sourceId}\u0000${row.remoteId}') &&
                (options.categories.isEmpty ||
                    categoryKeys.contains(
                      '${row.sourceId}\u0000${row.remoteId}',
                    )) &&
                (options.sources.isEmpty ||
                    options.sources.contains(row.sourceId)),
          )
          .toList();
      total = rows.length;
      final groups = <String, List<MangaUpdateRow>>{};
      for (final row in rows) {
        groups.putIfAbsent(row.sourceId, () => []).add(row);
      }
      // At most three sites concurrently; each site's lanes remain bounded.
      final sources = groups.values.toList();
      var next = 0;
      Future<void> siteWorker() async {
        while (!_cancelled && next < sources.length) {
          final group = sources[next++];
          var index = 0;
          Future<void> lane() async {
            while (!_cancelled && index < group.length) {
              final row = group[index++];
              if (!await constraintsAllow()) {
                _constraintsInterrupted = true;
                await _state(row, 'deferred', '网络/电量条件不满足');
                completed++;
                if (!_progress.isClosed) _progress.add((completed, total));
                continue;
              }
              if (_cancelled) break;
              await _update(row);
              completed++;
              if (!_progress.isClosed) _progress.add((completed, total));
            }
          }

          await Future.wait(
            List.generate(options.perSource.clamp(1, 3), (_) => lane()),
          );
        }
      }

      await Future.wait(
        List.generate(sources.length.clamp(0, 3), (_) => siteWorker()),
      );
    } finally {
      _running = false;
      _done!.complete();
    }
  }

  Future<void> _state(
    MangaUpdateRow row,
    String status,
    String? error, {
    int? added,
  }) =>
      (db.update(db.mangaUpdates)..where(
            (t) =>
                t.sourceId.equals(row.sourceId) &
                t.remoteId.equals(row.remoteId),
          ))
          .write(
            MangaUpdatesCompanion(
              status: Value(status),
              error: Value(error),
              added: added == null ? const Value.absent() : Value(added),
              generation: added == null
                  ? const Value.absent()
                  : Value(row.generation + 1),
              checkedAt: added == null
                  ? const Value.absent()
                  : Value(DateTime.now()),
            ),
          );

  Future<void> _update(MangaUpdateRow row) async {
    await _state(row, 'running', null);
    try {
      final registry = await snapshot();
      final entry = registry.enabledEntries
          .where((e) => e.descriptor.id == row.sourceId)
          .firstOrNull;
      final source = entry?.source;
      if (entry == null || source is! DetailProvider) {
        throw StateError('来源已停用、移除或无目录能力');
      }
      final library = LibraryRepository(db);
      final item = await library.itemByKey(row.sourceId, row.remoteId);
      if (item == null) throw StateError('作品缓存已移除');
      final chapters = await (source is JsSource
          ? source.chapters(item.sourceSnapshot, refresh: true)
          : source.chapters(item.sourceSnapshot));
      if (_cancelled) {
        await _state(row, 'queued', null);
        return;
      }
      final latest = await snapshot();
      if (_cancelled) {
        await _state(row, 'queued', null);
        return;
      }
      if (!await constraintsAllow()) {
        _constraintsInterrupted = true;
        await _state(row, 'deferred', '网络/电量条件已变化，未提交更新');
        return;
      }
      if (!latest.enabledEntries.any((e) => e.sameRevisionAs(entry))) {
        throw StateError('来源已变更，未提交更新');
      }
      if (chapters.isEmpty) throw StateError('目录为空，保留已有目录和未读数');
      if (chapters.any(
            (c) => c.sourceId != row.sourceId || c.remoteId.isEmpty,
          ) ||
          chapters.map((c) => c.remoteId).toSet().length != chapters.length) {
        throw StateError('目录身份或章节键冲突');
      }
      await db.transaction(() async {
        if (_cancelled || shouldContinue?.call() == false) {
          _cancelled = true;
          await _state(row, 'queued', null);
          return;
        }
        final current = await library.loadChapters(row.sourceId, row.remoteId);
        final ids = {for (final chapter in current) chapter.remoteId};
        final added = current.isEmpty
            ? const <Chapter>[]
            : chapters.where((chapter) => !ids.contains(chapter.remoteId)).toList();
        await library.saveChapters(
          itemSourceId: row.sourceId,
          itemRemoteId: row.remoteId,
          chapters: chapters,
        );
        if (_cancelled || shouldContinue?.call() == false) {
          _cancelled = true;
          throw const _MangaUpdateCancelled();
        }
        await _state(row, 'success', null, added: added.length);
        if (added.isNotEmpty) {
          final now = DateTime.now();
          await db.batch((batch) {
            batch.insertAll(db.mangaUpdateChapters, [
              for (final chapter in added)
                MangaUpdateChaptersCompanion.insert(
                  sourceId: row.sourceId,
                  remoteId: row.remoteId,
                  chapterId: chapter.remoteId,
                  discoveredAt: now,
                ),
            ], mode: InsertMode.insertOrIgnore);
            if (options.autoDownload &&
                downloadNew != null &&
                !isLocalMangaSourceId(row.sourceId)) {
              batch.insertAll(db.mangaAutoDownloadIntents, [
                for (final chapter in added)
                  if (!chapter.locked) MangaAutoDownloadIntentsCompanion.insert(
                    sourceId: row.sourceId,
                    remoteId: row.remoteId,
                    chapterId: chapter.remoteId,
                  ),
              ], mode: InsertMode.insertOrIgnore);
            }
            batch.deleteWhere(
              db.mangaUpdateChapters,
              (entry) => entry.discoveredAt.isSmallerThanValue(
                now.subtract(const Duration(days: 90)),
              ),
            );
          });
        }
        if (_cancelled || shouldContinue?.call() == false) {
          _cancelled = true;
          throw const _MangaUpdateCancelled();
        }
      });
      await _drainAutoDownloads(itemKeys: {'${row.sourceId}\u0000${row.remoteId}'});
    } on _MangaUpdateCancelled {
      // saveChapters and unread/generation changes were rolled back together.
      await _state(row, 'queued', null);
    } catch (error) {
      await _state(row, 'failed', SourceException.sanitizeMessage('$error'));
    }
  }

  Future<void> _drainAutoDownloads({Set<String>? itemKeys}) async {
    final enqueue = downloadNew;
    if (!options.autoDownload || enqueue == null || _cancelled) return;
    final pending = await db.select(db.mangaAutoDownloadIntents).get();
    final groups = <(String, String), Set<String>>{};
    for (final row in pending) {
      if (itemKeys == null || itemKeys.contains('${row.sourceId}\u0000${row.remoteId}')) {
        groups.putIfAbsent((row.sourceId, row.remoteId), () => {}).add(row.chapterId);
      }
    }
    final library = LibraryRepository(db);
    for (final entry in groups.entries) {
      if (_cancelled || shouldContinue?.call() == false) return;
      if (!await constraintsAllow()) {
        _constraintsInterrupted = true;
        return;
      }
      final (sourceId, remoteId) = entry.key;
      final item = await library.itemByKey(sourceId, remoteId);
      if (item == null || !await library.isInLibrary(sourceId, remoteId)) {
        await (db.delete(db.mangaAutoDownloadIntents)..where((t) =>
          t.sourceId.equals(sourceId) & t.remoteId.equals(remoteId))).go();
        continue;
      }
      final chapters = await library.loadChapters(sourceId, remoteId);
      final available = {for (final chapter in chapters) if (!chapter.locked) chapter.remoteId};
      final requested = entry.value.intersection(available);
      try {
        if (requested.isNotEmpty) await enqueue(item, chapters, requested);
        if (_cancelled || shouldContinue?.call() == false) return;
        for (final chapterId in entry.value) {
          await (db.delete(db.mangaAutoDownloadIntents)..where((t) =>
            t.sourceId.equals(sourceId) & t.remoteId.equals(remoteId) & t.chapterId.equals(chapterId))).go();
        }
        await (db.update(db.mangaUpdates)..where((t) => t.sourceId.equals(sourceId) &
          t.remoteId.equals(remoteId) & t.status.equals('success'))).write(
          const MangaUpdatesCompanion(error: Value(null)),
        );
      } catch (_) {
        await (db.update(db.mangaUpdates)..where((t) => t.sourceId.equals(sourceId) &
          t.remoteId.equals(remoteId) & t.status.equals('success'))).write(
          const MangaUpdatesCompanion(error: Value('自动下载待入队，可在更新页重试')),
        );
      }
    }
  }
}

final mangaUpdateRowsProvider = StreamProvider(
  (ref) => ref
      .watch(databaseProvider)
      .select(ref.watch(databaseProvider).mangaUpdates)
      .watch(),
);
final mangaUpdateServiceProvider = Provider((ref) {
  final prefs = ref.watch(preferencesProvider);
  final options = MangaUpdateOptions.load(prefs);
  final service = MangaUpdateService(
    db: ref.watch(databaseProvider),
    options: options,
    snapshot: () => ref.read(sourceRegistryProvider).load(),
    constraintsAllow: () async {
      try {
        return await const MethodChannel(
              'triomi/platform',
            ).invokeMethod<bool>('mangaUpdateConstraints', options.toJson()) ??
            false;
      } on MissingPluginException {
        return true;
      }
    },
    downloadNew: (item, chapters, ids) async {
      await ref
          .read(downloadsProvider.notifier)
          .enqueueCachedChapters(item, chapters, ids);
    },
  );
  ref.onDispose(service.dispose);
  return service;
});
final mangaUpdateProgressProvider = StreamProvider(
  (ref) => ref.watch(mangaUpdateServiceProvider).progress,
);
