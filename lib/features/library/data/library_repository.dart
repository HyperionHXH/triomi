import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/models/chapter.dart';
import '../../../core/models/manga_metadata_override.dart';
import '../../../core/models/media_item.dart';
import '../../../core/models/media_type.dart';
import '../../../core/models/source_metadata.dart';
import 'library_category.dart';
import 'reading_progress.dart';

String _libraryJournalNamespace(MediaType type) =>
    sha256.convert(utf8.encode('library-journal.v1.${type.name}')).toString();

String _historyClearNamespace(MediaType? type) => sha256
    .convert(utf8.encode('library-history-clear.v1.${type?.name ?? 'all'}'))
    .toString();

/// 书架条目 + 作品信息（列表渲染需要的信息都在这里）。
class LibraryItemView {
  const LibraryItemView({
    required this.item,
    required this.entry,
    this.chapters = const <Chapter>[],
  });

  final MediaItem item;
  final LibraryEntryRow entry;

  /// 缓存的目录（未缓存时为空）。
  final List<Chapter> chapters;
}

/// 阅读历史条目。
class HistoryView {
  const HistoryView({
    required this.sourceId,
    required this.remoteId,
    required this.chapterRemoteId,
    required this.chapterTitle,
    required this.position,
    required this.visitedAt,
    this.item,
    this.isComplete = false,
    this.totalUnits,
  });

  final String sourceId;
  final String remoteId;
  final String chapterRemoteId;
  final String chapterTitle;

  /// 番剧为秒、漫画为页、小说为段落偏移。
  final double position;
  final DateTime visitedAt;
  final bool isComplete;
  final double? totalUnits;

  /// 作品信息（来源被移除或条目不存在时为 null）。
  final MediaItem? item;
}

/// 书架 / 目录缓存 / 阅读进度的读写。
///
/// 约定：
/// - 业务键一律 `(sourceId, remoteId)`，不存在只用 remoteId 的查询；
/// - 加入书架时同时缓存作品快照，保证离线也能渲染书架（不会因为来源失效而整片空白）；
/// - 进度写在 `library_entries.progress`（章节号），
///   「读到哪一章的哪一页」写在 `histories`，两者职责不同。
class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;

  // ------------------------------------------------------------ 作品与书架

  /// Sparse anime snapshots enrich an existing source-qualified snapshot;
  /// absence from a list/status response is not a metadata deletion.
  Future<void> cacheItem(MediaItem item) => _db.transaction(() async {
    final previous =
        await (_db.select(_db.mediaItems)..where(
              (row) =>
                  row.sourceId.equals(item.sourceId) &
                  row.remoteId.equals(item.remoteId),
            ))
            .getSingleOrNull();
    if (previous != null &&
        previous.type != item.type &&
        (previous.type == MediaType.anime || item.type == MediaType.anime)) {
      throw StateError('番剧缓存身份与其他媒体冲突');
    }
    final mergeAnime = item.type == MediaType.anime;
    String? text(String? value, String? saved) =>
        mergeAnime && (value == null || value.trim().isEmpty) ? saved : value;
    await _db
        .into(_db.mediaItems)
        .insertOnConflictUpdate(
          MediaItemsCompanion.insert(
            sourceId: item.sourceId,
            remoteId: item.remoteId,
            type: item.type,
            title: text(item.sourceTitle, previous?.title) ?? item.sourceTitle,
            url: Value(text(item.url, previous?.url)),
            coverUrl: Value(text(item.coverUrl, previous?.coverUrl)),
            author: Value(text(item.sourceAuthor, previous?.author)),
            description: Value(
              text(item.sourceDescription, previous?.description),
            ),
            tagsJson: Value(
              item.tags.isEmpty
                  ? (mergeAnime ? previous?.tagsJson : null)
                  : jsonEncode(item.tags),
            ),
            rating: Value(
              item.rating ?? (mergeAnime ? previous?.rating : null),
            ),
            status: Value(text(item.status, previous?.status)),
            detailJson: Value(previous?.detailJson),
            sourceMetadataJson: Value(
              SourceMetadata.mergeStorage(
                previous?.sourceMetadataJson,
                item.sourceMetadata,
              ),
            ),
            cachedAt: Value(DateTime.now()),
          ),
        );
  });

  Future<MediaItem?> itemByKey(String sourceId, String remoteId) async {
    final query = _db.select(_db.mediaItems)
      ..where(
        (table) =>
            table.sourceId.equals(sourceId) & table.remoteId.equals(remoteId),
      );
    final row = await query.getSingleOrNull();
    return row == null ? null : _toItem(row);
  }

  Stream<MangaMetadataOverride?> watchMangaMetadata((String, String) key) =>
      (_db.select(_db.mediaItems)..where(
            (t) =>
                t.sourceId.equals(key.$1) &
                t.remoteId.equals(key.$2) &
                t.type.equalsValue(MediaType.manga),
          ))
          .watchSingleOrNull()
          .map(
            (row) =>
                MangaMetadataOverride.readOptionalDetailJson(row?.detailJson),
          );

  Future<MediaItem> applyMangaMetadata(MediaItem item) async {
    if (item.type != MediaType.manga) return item;
    final cached = await itemByKey(item.sourceId, item.remoteId);
    return item.withMangaMetadata(cached?.localMangaMetadata);
  }

  /// Only local fields change. Source fields, identity, library membership,
  /// reading progress and other detail namespaces remain untouched.
  Future<void> setMangaMetadata(
    String sourceId,
    String remoteId, {
    required String? title,
    required String? author,
    required String? description,
    MediaItem? initialItem,
  }) => _db.transaction(() async {
    final query = _db.select(_db.mediaItems)
      ..where((t) => t.sourceId.equals(sourceId) & t.remoteId.equals(remoteId));
    var row = await query.getSingleOrNull();
    if (row == null && initialItem != null) {
      if (initialItem.type != MediaType.manga ||
          initialItem.sourceId != sourceId ||
          initialItem.remoteId != remoteId) {
        throw ArgumentError('初始漫画身份不一致');
      }
      await cacheItem(initialItem);
      row = await query.getSingleOrNull();
    }
    if (row == null || row.type != MediaType.manga) {
      throw StateError('漫画已不存在或不属于当前模块，未保存修改');
    }
    String? normalized(String? value) =>
        value == null || value.trim().isEmpty ? null : value.trim();
    final previous = MangaMetadataOverride.fromDetailJson(row.detailJson);
    final now = DateTime.now();
    final timestamp = previous != null && !now.isAfter(previous.updatedAt)
        ? previous.updatedAt.add(const Duration(microseconds: 1))
        : now;
    final metadata = MangaMetadataOverride(
      updatedAt: timestamp,
      title: normalized(title),
      author: normalized(author),
      description: normalized(description),
    );
    final fields = MangaMetadataOverride.detailFields(row.detailJson);
    fields[MangaMetadataOverride.detailKey] = metadata.toJson();
    await (_db.update(_db.mediaItems)..where(
          (t) =>
              t.sourceId.equals(sourceId) &
              t.remoteId.equals(remoteId) &
              t.type.equalsValue(MediaType.manga),
        ))
        .write(MediaItemsCompanion(detailJson: Value(jsonEncode(fields))));
  });

  Future<bool> isInLibrary(String sourceId, String remoteId) async {
    final query = _db.selectOnly(_db.libraryEntries)
      ..addColumns([_db.libraryEntries.sourceId])
      ..where(
        _db.libraryEntries.sourceId.equals(sourceId) &
            _db.libraryEntries.remoteId.equals(remoteId),
      );
    final row = await query.getSingleOrNull();
    return row != null;
  }

  Future<void> addToLibrary(MediaItem item) async {
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.libraryEntries)..where(
                (row) =>
                    row.sourceId.equals(item.sourceId) &
                    row.remoteId.equals(item.remoteId),
              ))
              .getSingleOrNull();
      if (existing != null && existing.type != item.type) {
        throw StateError(
          'Favorite identity is already used by another media type',
        );
      }
      await cacheItem(item);
      var membershipAt = DateTime.now();
      if (existing == null && item.type != MediaType.novel) {
        final previous =
            await (_db.select(_db.animeFollowSyncStates)
                  ..where(
                    (row) =>
                        row.sourceId.equals(item.sourceId) &
                        row.remoteId.equals(item.remoteId),
                  )
                  ..orderBy([(row) => OrderingTerm.desc(row.changedAt)])
                  ..limit(1))
                .getSingleOrNull();
        if (previous != null && !membershipAt.isAfter(previous.changedAt)) {
          membershipAt = previous.changedAt.add(const Duration(seconds: 1));
        }
      }
      await _db
          .into(_db.libraryEntries)
          .insert(
            LibraryEntriesCompanion.insert(
              sourceId: item.sourceId,
              remoteId: item.remoteId,
              type: item.type,
              addedAt: membershipAt,
              updatedAt: membershipAt,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      if (existing == null && item.type != MediaType.novel) {
        await _writeMembershipChange(
          item.type,
          item.sourceId,
          item.remoteId,
          membershipAt,
          deleted: false,
        );
      }
    });
  }

  Future<void> addAnimeFollow(MediaItem item) {
    if (item.type != MediaType.anime) {
      throw ArgumentError.value(item.type, 'item.type');
    }
    return addToLibrary(item);
  }

  Future<List<LibraryItemView>> listAnimeFollows() =>
      listLibrary(type: MediaType.anime, revealHidden: true);

  /// All legacy follows remain reachable, including records formerly grouped
  /// in a hidden reading-library category.
  Stream<List<LibraryItemView>> watchAnimeFollows() =>
      watchLibrary(type: MediaType.anime);

  Future<void> removeFromLibrary(
    String sourceId,
    String remoteId, {
    MediaType? type,
  }) async => _db.transaction(() async {
    final matching =
        await (_db.select(_db.libraryEntries)..where(
              (row) =>
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(remoteId) &
                  (type == null
                      ? const Constant(true)
                      : row.type.equalsValue(type)),
            ))
            .get();
    for (final entry in matching) {
      if (entry.type != MediaType.novel) {
        await _recordMembershipRemoval(entry.type, sourceId, remoteId);
      }
    }
    await (_db.delete(_db.libraryEntries)..where(
          (row) =>
              row.sourceId.equals(sourceId) &
              row.remoteId.equals(remoteId) &
              (type == null
                  ? const Constant(true)
                  : row.type.equalsValue(type)),
        ))
        .go();
  });

  Future<void> setPinnedFor(
    Set<(String, String)> keys,
    bool pinned, {
    MediaType? type,
  }) => _db.transaction(() async {
    final updatedAt = DateTime.now();
    for (final key in keys) {
      await (_db.update(_db.libraryEntries)..where(
            (t) =>
                t.sourceId.equals(key.$1) &
                t.remoteId.equals(key.$2) &
                (type == null
                    ? const Constant(true)
                    : t.type.equalsValue(type)),
          ))
          .write(
            LibraryEntriesCompanion(
              pinned: Value(pinned),
              updatedAt: Value(updatedAt),
            ),
          );
    }
  });

  Future<void> removeSelectedFromLibrary(
    Set<(String, String)> keys, {
    MediaType? type,
  }) => _db.transaction(() async {
    for (final key in keys) {
      final matching =
          await (_db.select(_db.libraryEntries)..where(
                (row) =>
                    row.sourceId.equals(key.$1) &
                    row.remoteId.equals(key.$2) &
                    (type == null
                        ? const Constant(true)
                        : row.type.equalsValue(type)),
              ))
              .get();
      for (final entry in matching) {
        if (entry.type != MediaType.novel) {
          await _recordMembershipRemoval(entry.type, key.$1, key.$2);
        }
      }
      await (_db.delete(_db.libraryEntries)..where(
            (row) =>
                row.sourceId.equals(key.$1) &
                row.remoteId.equals(key.$2) &
                (type == null
                    ? const Constant(true)
                    : row.type.equalsValue(type)),
          ))
          .go();
    }
  });

  Future<AnimeFollowSyncStateRow?> _membershipChange(
    MediaType type,
    String sourceId,
    String remoteId,
  ) =>
      (_db.select(_db.animeFollowSyncStates)..where(
            (row) =>
                row.accountKey.equals(_libraryJournalNamespace(type)) &
                row.sourceId.equals(sourceId) &
                row.remoteId.equals(remoteId),
          ))
          .getSingleOrNull();

  Future<void> _writeMembershipChange(
    MediaType type,
    String sourceId,
    String remoteId,
    DateTime changedAt, {
    required bool deleted,
  }) async {
    if (type == MediaType.novel) return;
    final previous =
        await (_db.select(_db.animeFollowSyncStates)
              ..where(
                (row) =>
                    row.sourceId.equals(sourceId) &
                    row.remoteId.equals(remoteId),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.changedAt)])
              ..limit(1))
            .getSingleOrNull();
    changedAt = DateTime.fromMillisecondsSinceEpoch(
      changedAt.millisecondsSinceEpoch ~/ 1000 * 1000,
    );
    if (previous != null && !changedAt.isAfter(previous.changedAt)) {
      changedAt = previous.changedAt.add(const Duration(seconds: 1));
    }
    await _db
        .into(_db.animeFollowSyncStates)
        .insertOnConflictUpdate(
          AnimeFollowSyncStatesCompanion.insert(
            accountKey: _libraryJournalNamespace(type),
            sourceId: sourceId,
            remoteId: remoteId,
            changedAt: changedAt,
            deleted: Value(deleted),
          ),
        );
  }

  Future<DateTime?> membershipChangedAt(
    MediaType type,
    String sourceId,
    String remoteId,
  ) async => (await _membershipChange(type, sourceId, remoteId))?.changedAt;

  Future<void> markFavoriteChanged(
    MediaType type,
    String sourceId,
    String remoteId,
  ) async {
    final entry =
        await (_db.select(_db.libraryEntries)..where(
              (row) =>
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(remoteId) &
                  row.type.equalsValue(type),
            ))
            .getSingleOrNull();
    if (entry != null) {
      await _writeMembershipChange(
        type,
        sourceId,
        remoteId,
        DateTime.now(),
        deleted: false,
      );
    }
  }

  Future<void> _recordMembershipRemoval(
    MediaType type,
    String sourceId,
    String remoteId,
  ) => _writeMembershipChange(
    type,
    sourceId,
    remoteId,
    DateTime.now(),
    deleted: true,
  );

  Future<void> journalRemoteMembershipChange({
    required MediaType type,
    required String sourceId,
    required String remoteId,
    required DateTime changedAt,
    required bool deleted,
    String? accountKey,
  }) async {
    if (type == MediaType.novel) return;
    final namespace = accountKey == null
        ? _libraryJournalNamespace(type)
        : sha256
              .convert(
                utf8.encode('library-journal.v1.${type.name}.$accountKey'),
              )
              .toString();
    await _db
        .into(_db.animeFollowSyncStates)
        .insertOnConflictUpdate(
          AnimeFollowSyncStatesCompanion.insert(
            accountKey: namespace,
            sourceId: sourceId,
            remoteId: remoteId,
            changedAt: changedAt,
            deleted: Value(deleted),
          ),
        );
  }

  Future<List<AnimeFollowSyncStateRow>> membershipJournal(
    MediaType type, {
    String? accountKey,
  }) {
    final namespace = accountKey == null
        ? _libraryJournalNamespace(type)
        : sha256
              .convert(
                utf8.encode('library-journal.v1.${type.name}.$accountKey'),
              )
              .toString();
    return (_db.select(
      _db.animeFollowSyncStates,
    )..where((row) => row.accountKey.equals(namespace))).get();
  }

  Future<DateTime?> historyClearedAt(MediaType? type) async =>
      (await (_db.select(_db.animeFollowSyncStates)..where(
                (row) =>
                    row.accountKey.equals(_historyClearNamespace(type)) &
                    row.sourceId.equals('clear') &
                    row.remoteId.equals('clear'),
              ))
              .getSingleOrNull())
          ?.changedAt;

  Future<void> setHistoryClearedAt(MediaType? type, DateTime changedAt) async {
    final existing = await historyClearedAt(type);
    if (existing != null && !changedAt.isAfter(existing)) return;
    await _db
        .into(_db.animeFollowSyncStates)
        .insertOnConflictUpdate(
          AnimeFollowSyncStatesCompanion.insert(
            accountKey: _historyClearNamespace(type),
            sourceId: 'clear',
            remoteId: 'clear',
            changedAt: changedAt,
            deleted: const Value(true),
          ),
        );
  }

  Future<void> clearHistoryFor(String sourceId, String remoteId) =>
      _db.transaction(() async {
        final item = await itemByKey(sourceId, remoteId);
        if (item == null) {
          throw StateError('Cannot clear history without its media identity');
        }
        final rows =
            await (_db.select(_db.histories)..where(
                  (row) =>
                      row.sourceId.equals(sourceId) &
                      row.remoteId.equals(remoteId),
                ))
                .get();
        var at = DateTime.now();
        for (final row in rows) {
          if (!at.isAfter(row.visitedAt)) {
            at = row.visitedAt.add(const Duration(seconds: 1));
          }
        }
        await storeHistoryClear(
          type: item.type,
          sourceId: sourceId,
          remoteId: remoteId,
          changedAt: at,
        );
        await (_db.delete(_db.histories)..where(
              (row) =>
                  row.sourceId.equals(sourceId) & row.remoteId.equals(remoteId),
            ))
            .go();
      });

  Future<List<AnimeFollowSyncStateRow>> historyClearJournal(MediaType? type) =>
      (_db.select(_db.animeFollowSyncStates)..where(
            (row) => row.accountKey.equals(_historyClearNamespace(type)),
          ))
          .get();

  Future<void> storeHistoryClear({
    required MediaType? type,
    required String sourceId,
    required String remoteId,
    required DateTime changedAt,
  }) async {
    final existing =
        await (_db.select(_db.animeFollowSyncStates)..where(
              (row) =>
                  row.accountKey.equals(_historyClearNamespace(type)) &
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(remoteId),
            ))
            .getSingleOrNull();
    if (existing != null && !changedAt.isAfter(existing.changedAt)) return;
    await _db
        .into(_db.animeFollowSyncStates)
        .insertOnConflictUpdate(
          AnimeFollowSyncStatesCompanion.insert(
            accountKey: _historyClearNamespace(type),
            sourceId: sourceId,
            remoteId: remoteId,
            changedAt: changedAt,
            deleted: const Value(true),
          ),
        );
  }

  /// Local snapshots are scoped at the SQL entry point. Maintenance callers
  /// may explicitly request all types; business pages always supply [type].
  Future<List<LibraryItemView>> listLibrary({
    MediaType? type,
    bool includeAnime = false,
    int? categoryId,
    bool revealHidden = false,
  }) async {
    final query = _db.select(_db.libraryEntries).join(
      <Join<HasResultSet, dynamic>>[
        innerJoin(
          _db.mediaItems,
          _db.mediaItems.sourceId.equalsExp(_db.libraryEntries.sourceId) &
              _db.mediaItems.remoteId.equalsExp(_db.libraryEntries.remoteId),
        ),
      ],
    );
    if (type != null) {
      query.where(_db.libraryEntries.type.equalsValue(type));
    } else if (!includeAnime) {
      query.where(
        _db.libraryEntries.type.equalsValue(MediaType.manga) |
            _db.libraryEntries.type.equalsValue(MediaType.novel),
      );
    }
    query.orderBy(<OrderingTerm>[
      OrderingTerm.desc(_db.libraryEntries.updatedAt),
    ]);

    final rows = await query.get();
    final entries = <LibraryItemView>[
      for (final row in rows)
        LibraryItemView(
          item: _toItem(row.readTable(_db.mediaItems)),
          entry: row.readTable(_db.libraryEntries),
        ),
    ];
    return (await categorySnapshot(type: type))
        .visible(entries, categoryId: categoryId, revealHidden: revealHidden);
  }

  Future<LibraryCategorySnapshot> categorySnapshot({MediaType? type}) async {
    final query = _db.select(_db.categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortIndex),
        (t) => OrderingTerm.asc(t.id),
      ]);
    if (type != null) query.where((t) => t.module.equals(type.name));
    final categories = await query.get();
    final ids = categories.map((category) => category.id).toList();
    final links = ids.isEmpty
        ? <LibraryCategoryLinkRow>[]
        : await (_db.select(
            _db.libraryCategoryLinks,
          )..where((t) => t.categoryId.isIn(ids))).get();
    return LibraryCategorySnapshot(categories, links, type: type);
  }

  /// UI snapshots include hidden entries, but must apply category visibility
  /// before rendering, counting or freezing any action identities.
  Stream<List<LibraryItemView>> watchLibrary({required MediaType type}) => _db
      .customSelect(
        'SELECT library_entries.source_id FROM library_entries '
        'WHERE library_entries.type = ?',
        variables: [Variable<String>(type.name)],
        readsFrom: {
          _db.libraryEntries,
          _db.mediaItems,
          _db.categories,
          _db.libraryCategoryLinks,
        },
      )
      .watch()
      .asyncMap((_) => listLibrary(type: type, revealHidden: true));

  Stream<LibraryCategorySnapshot> watchCategories({MediaType? type}) => _db
      .customSelect(
        'SELECT categories.id FROM categories '
        '${type == null ? '' : 'WHERE categories.module = ?'}',
        variables: [if (type != null) Variable<String>(type.name)],
        readsFrom: {_db.categories, _db.libraryCategoryLinks},
      )
      .watch()
      .asyncMap((_) => categorySnapshot(type: type));

  Stream<Map<(String, String), DateTime>> watchLastRead(MediaType type) => _db
      .customSelect(
        'SELECT histories.source_id, histories.remote_id, '
        'MAX(histories.visited_at) AS last_read FROM histories '
        'INNER JOIN media_items ON histories.source_id = media_items.source_id '
        'AND histories.remote_id = media_items.remote_id '
        'WHERE media_items.type = ? AND histories.incognito = 0 '
        'GROUP BY histories.source_id, histories.remote_id',
        variables: [Variable<String>(type.name)],
        readsFrom: {_db.histories, _db.mediaItems},
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows)
            (row.read<String>('source_id'), row.read<String>('remote_id')): row
                .read<DateTime>('last_read'),
        },
      );

  Stream<Set<(String, String)>> watchTrackedKeys(MediaType type) => _db
      .customSelect(
        'SELECT DISTINCT track_binds.source_id, track_binds.remote_id '
        'FROM track_binds INNER JOIN media_items '
        'ON track_binds.source_id = media_items.source_id '
        'AND track_binds.remote_id = media_items.remote_id '
        'WHERE media_items.type = ?',
        variables: [Variable<String>(type.name)],
        readsFrom: {_db.trackBinds, _db.mediaItems},
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows)
            (row.read<String>('source_id'), row.read<String>('remote_id')),
        },
      );

  Future<int> saveCategory({
    required MediaType type,
    int? id,
    required String name,
    bool hidden = false,
    LibraryCategoryRule? rule,
  }) => _db.transaction(() async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('分类名称不能为空');
    final snapshot = await categorySnapshot(type: type);
    if (snapshot.categories.any(
      (c) => c.id != id && c.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      throw ArgumentError('分类名称已存在');
    }
    if (rule != null && !rule.valid) throw ArgumentError('规则无法识别');
    if (rule?.type != null && rule!.type != type) {
      throw ArgumentError('动态分类规则不能跨模块');
    }
    if (id == null) {
      return _db
          .into(_db.categories)
          .insert(
            CategoriesCompanion.insert(
              name: trimmed,
              module: Value(type.name),
              sortIndex: Value(snapshot.categories.length),
              hidden: Value(hidden),
              rulesJson: Value(rule?.encode()),
            ),
          );
    }
    final existing = snapshot.categories.where((c) => c.id == id).firstOrNull;
    if (existing == null) throw StateError('分类已删除');
    if ((existing.rulesJson != null) != (rule != null)) {
      throw ArgumentError('创建后不能改变分类种类，请新建分类');
    }
    await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(trimmed),
        hidden: Value(hidden),
        rulesJson: Value(rule?.encode()),
      ),
    );
    if (rule != null) {
      await (_db.delete(
        _db.libraryCategoryLinks,
      )..where((t) => t.categoryId.equals(id))).go();
    }
    return id;
  });

  Future<void> reorderCategories(List<int> ids, {required MediaType type}) =>
      _db.transaction(() async {
        final current = (await categorySnapshot(type: type)).categories
            .map((c) => c.id)
            .toSet();
        if (ids.length != current.length ||
            ids.toSet().length != ids.length ||
            !current.containsAll(ids)) {
          throw ArgumentError('分类列表已变化');
        }
        for (var index = 0; index < ids.length; index++) {
          await (_db.update(_db.categories)
                ..where((t) => t.id.equals(ids[index])))
              .write(CategoriesCompanion(sortIndex: Value(index)));
        }
      });

  /// Only grouping is removed. Cached works, reading, downloads and binds stay.
  Future<void> deleteCategory(int id, {required MediaType type}) =>
      _db.transaction(() async {
        await _requireCategory(id, type);
        await (_db.delete(
          _db.libraryCategoryLinks,
        )..where((t) => t.categoryId.equals(id))).go();
        await (_db.delete(
          _db.categories,
        )..where((t) => t.id.equals(id) & t.module.equals(type.name))).go();
      });

  Future<void> assignCategory(
    int id,
    Set<(String, String)> keys, {
    required MediaType type,
    required bool add,
  }) => _db.transaction(() async {
    final category = await _requireCategory(id, type);
    if (category.rulesJson != null) throw StateError('动态分类由规则自动匹配，不能手动分配');
    final scopedKeys = await _keysForType(keys, type);
    if (scopedKeys.length != keys.length) {
      throw ArgumentError('分类只能修改当前模块的收藏');
    }
    for (final key in scopedKeys) {
      if (add) {
        await _db
            .into(_db.libraryCategoryLinks)
            .insert(
              LibraryCategoryLinksCompanion.insert(
                sourceId: key.$1,
                remoteId: key.$2,
                categoryId: id,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      } else {
        await (_db.delete(_db.libraryCategoryLinks)..where(
              (t) =>
                  t.sourceId.equals(key.$1) &
                  t.remoteId.equals(key.$2) &
                  t.categoryId.equals(id),
            ))
            .go();
      }
    }
  });

  Future<CategoryRow> _requireCategory(int id, MediaType type) async {
    final category =
        await (_db.select(_db.categories)
              ..where((t) => t.id.equals(id) & t.module.equals(type.name)))
            .getSingleOrNull();
    if (category == null) throw StateError('分类不存在或不属于当前模块');
    return category;
  }

  Future<Set<(String, String)>> _keysForType(
    Set<(String, String)> keys,
    MediaType type,
  ) async {
    if (keys.isEmpty) return {};
    final rows =
        await (_db.select(_db.libraryEntries)..where(
              (t) =>
                  t.type.equalsValue(type) &
                  t.sourceId.isIn(keys.map((key) => key.$1)),
            ))
            .get();
    return {
      for (final row in rows)
        if (keys.contains((row.sourceId, row.remoteId)))
          (row.sourceId, row.remoteId),
    };
  }

  // ------------------------------------------------------------ 目录缓存

  /// 缓存目录（每次拉取后覆盖同一作品下的旧记录）。
  Future<void> saveChapters({
    required String itemSourceId,
    required String itemRemoteId,
    required List<Chapter> chapters,
  }) async {
    await _db.transaction(() async {
      final owned = <String, Chapter>{};
      for (final chapter in chapters) {
        if (chapter.sourceId == itemSourceId &&
            chapter.remoteId.trim().isNotEmpty) {
          owned.putIfAbsent(chapter.remoteId, () => chapter);
        }
      }
      if (chapters.isNotEmpty && owned.isEmpty) {
        throw const FormatException('未找到有效的本来源章节，已保留原目录');
      }
      // SQLite currently keys chapters by source and chapter, not by work.
      // Check before deleting or upserting any rows, including large catalogs.
      final keys = owned.keys.toList(growable: false);
      const batchSize = 500;
      for (var start = 0; start < keys.length; start += batchSize) {
        final end = (start + batchSize).clamp(0, keys.length);
        final collision =
            await (_db.selectOnly(_db.chapters)
                  ..addColumns([_db.chapters.remoteId])
                  ..where(
                    _db.chapters.sourceId.equals(itemSourceId) &
                        _db.chapters.remoteId.isIn(keys.sublist(start, end)) &
                        (_db.chapters.itemSourceId.equals(itemSourceId).not() |
                            _db.chapters.itemRemoteId
                                .equals(itemRemoteId)
                                .not()),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (collision != null) {
          throw const FormatException('来源为不同作品返回了相同的章节标识，已保留原目录');
        }
      }
      // 目录刷新**不能抹掉已下载的正文**：先把已有的 content_json 读出来，
      // 重建目录行时原样带回（下载过的章节断网仍要能读）。
      final existing =
          await (_db.select(_db.chapters)..where(
                (table) =>
                    table.itemSourceId.equals(itemSourceId) &
                    table.itemRemoteId.equals(itemRemoteId),
              ))
              .get();
      final offlineContent = <String, String?>{
        for (final row in existing) row.remoteId: row.contentJson,
      };
      final metadata = <String, String?>{
        for (final row in existing) row.remoteId: row.sourceMetadataJson,
      };
      final existingChapterIds = <String>{
        for (final row in existing) row.remoteId,
      };
      final addedChapterCount = existing.isEmpty
          ? 0
          : owned.values
                .where(
                  (chapter) => !existingChapterIds.contains(chapter.remoteId),
                )
                .length;

      final deleteStatement = _db.delete(_db.chapters)
        ..where(
          (table) =>
              table.itemSourceId.equals(itemSourceId) &
              table.itemRemoteId.equals(itemRemoteId),
        );
      await deleteStatement.go();

      for (final chapter in owned.values) {
        await _db
            .into(_db.chapters)
            .insert(
              ChaptersCompanion.insert(
                sourceId: chapter.sourceId,
                remoteId: chapter.remoteId,
                itemSourceId: itemSourceId,
                itemRemoteId: itemRemoteId,
                title: chapter.title,
                url: Value(chapter.url),
                number: Value(chapter.number),
                sortIndex: Value(chapter.sortIndex),
                volumeTitle: Value(chapter.volumeTitle),
                releaseDate: Value(chapter.releaseDate),
                locked: Value(chapter.locked),
                contentJson: Value(offlineContent[chapter.remoteId]),
                sourceMetadataJson: Value(
                  SourceMetadata.mergeStorage(
                    metadata[chapter.remoteId],
                    chapter.sourceMetadata,
                  ),
                ),
              ),
            );
      }
      if (addedChapterCount > 0) {
        // LK supplies an authoritative unread chapter count with its remote
        // shelf. Do not mix that snapshot with the generic local delta rule.
        if (itemSourceId == 'light-novel-kingdom') return;
        final entry =
            await (_db.select(_db.libraryEntries)..where(
                  (table) =>
                      table.sourceId.equals(itemSourceId) &
                      table.remoteId.equals(itemRemoteId),
                ))
                .getSingleOrNull();
        if (entry != null) {
          await (_db.update(_db.libraryEntries)..where(
                (table) =>
                    table.sourceId.equals(itemSourceId) &
                    table.remoteId.equals(itemRemoteId),
              ))
              .write(
                LibraryEntriesCompanion(
                  unreadCount: Value(entry.unreadCount + addedChapterCount),
                  updatedAt: Value(DateTime.now()),
                ),
              );
        }
      }
    });
  }

  /// Apply a successful remote unread snapshot to existing local entries.
  ///
  /// Missing entries are intentionally untouched: a remote shelf may contain
  /// only a subset of the local library. Invalid/negative values are ignored.
  Future<void> applyRemoteUnreadCounts({
    required String sourceId,
    required Map<String, int> counts,
  }) async {
    if (counts.isEmpty) return;
    await _db.transaction(() async {
      for (final entry in counts.entries) {
        final count = entry.value;
        if (count < 0) continue;
        await (_db.update(_db.libraryEntries)..where(
              (table) =>
                  table.sourceId.equals(sourceId) &
                  table.remoteId.equals(entry.key),
            ))
            .write(LibraryEntriesCompanion(unreadCount: Value(count)));
      }
    });
  }

  Future<List<Chapter>> loadChapters(
    String itemSourceId,
    String itemRemoteId,
  ) async {
    final query = _db.select(_db.chapters)
      ..where(
        (table) =>
            table.itemSourceId.equals(itemSourceId) &
            table.itemRemoteId.equals(itemRemoteId),
      )
      ..orderBy([(table) => OrderingTerm.asc(table.sortIndex)]);
    final rows = await query.get();
    return <Chapter>[for (final row in rows) _toChapter(row)];
  }

  // ------------------------------------------------------------ 进度与历史

  /// 更新阅读进度（章节号），并刷新书架的最近更新时间。
  Future<void> updateProgress({
    required String sourceId,
    required String remoteId,
    required double chapterNumber,
  }) {
    final statement = _db.update(_db.libraryEntries)
      ..where(
        (table) =>
            table.sourceId.equals(sourceId) & table.remoteId.equals(remoteId),
      );
    return statement.write(
      LibraryEntriesCompanion(
        progress: Value(chapterNumber),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Clear only the explicitly reviewed source-qualified identities.
  Future<int> markEntriesRead(Set<(String, String)> keys, {MediaType? type}) =>
      _db.transaction(() async {
        var updated = 0;
        for (final key in keys) {
          updated +=
              await (_db.update(_db.libraryEntries)..where(
                    (table) =>
                        table.sourceId.equals(key.$1) &
                        table.remoteId.equals(key.$2) &
                        table.unreadCount.isBiggerThanValue(0) &
                        (type == null
                            ? const Constant(true)
                            : table.type.equalsValue(type)),
                  ))
                  .write(const LibraryEntriesCompanion(unreadCount: Value(0)));
        }
        return updated;
      });

  /// Mark whole manga locally using the existing library reading state.
  /// Cached chapters bound the known progress/count; absent chapters are not
  /// invented. Actual visits/page positions and remote shelves stay untouched.
  Future<int> setMangaRead(Set<(String, String)> keys, {required bool read}) =>
      _db.transaction(() async {
        var updated = 0;
        for (final key in keys) {
          final entry =
              await (_db.select(_db.libraryEntries)..where(
                    (table) =>
                        table.sourceId.equals(key.$1) &
                        table.remoteId.equals(key.$2) &
                        table.type.equalsValue(MediaType.manga),
                  ))
                  .getSingleOrNull();
          if (entry == null) continue;
          final chapters = await _db
              .customSelect(
                'SELECT COUNT(*) AS chapter_count, '
                'CAST(MAX(CASE WHEN number >= 0 THEN number '
                'ELSE sort_index + 1.0 END) AS REAL) AS last_progress '
                'FROM chapters WHERE item_source_id = ? AND item_remote_id = ?',
                variables: [Variable<String>(key.$1), Variable<String>(key.$2)],
                readsFrom: {_db.chapters},
              )
              .getSingle();
          final last = chapters.readNullable<double>('last_progress') ?? 0;
          final progress = read
              ? (entry.progress > last ? entry.progress : last)
              : 0.0;
          final unread = read ? 0 : chapters.read<int>('chapter_count');
          final status = read ? 'done' : 'want';
          if (entry.progress == progress &&
              entry.unreadCount == unread &&
              entry.status == status) {
            continue;
          }
          updated +=
              await (_db.update(_db.libraryEntries)..where(
                    (table) =>
                        table.sourceId.equals(key.$1) &
                        table.remoteId.equals(key.$2) &
                        table.type.equalsValue(MediaType.manga),
                  ))
                  .write(
                    LibraryEntriesCompanion(
                      status: Value(status),
                      progress: Value(progress),
                      unreadCount: Value(unread),
                    ),
                  );
          await markFavoriteChanged(MediaType.manga, key.$1, key.$2);
        }
        return updated;
      });

  /// 记录一次阅读（同一章节重复阅读只保留最新一条）。
  Future<void> recordHistory({
    required String sourceId,
    required String remoteId,
    required Chapter chapter,
    double position = 0,
    String? device,
    int mangaPart = 0,
    bool isComplete = false,
    double? totalUnits,
  }) async {
    if (!position.isFinite || position < 0 || chapter.sourceId != sourceId) {
      throw ArgumentError('History position or source identity is invalid');
    }
    if (mangaPart < 0 || mangaPart > 2) {
      throw ArgumentError('Invalid manga region');
    }
    if (totalUnits != null && (!totalUnits.isFinite || totalUnits <= 0)) {
      throw ArgumentError('Invalid history total units');
    }
    await _db.transaction(() async {
      var visitedAt = DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch ~/ 1000 * 1000,
      );
      final old =
          await (_db.select(_db.histories)
                ..where(
                  (row) =>
                      row.sourceId.equals(sourceId) &
                      row.remoteId.equals(remoteId),
                )
                ..orderBy([(row) => OrderingTerm.desc(row.visitedAt)])
                ..limit(1))
              .getSingleOrNull();
      final item = await itemByKey(sourceId, remoteId);
      final chapterState =
          await (_db.select(_db.mangaChapterStates)..where(
                (row) =>
                    row.sourceId.equals(sourceId) &
                    row.remoteId.equals(remoteId) &
                    row.chapterSourceId.equals(chapter.sourceId) &
                    row.chapterRemoteId.equals(chapter.remoteId),
              ))
              .getSingleOrNull();
      final previous =
          await (_db.select(_db.histories)..where(
                (row) =>
                    row.sourceId.equals(sourceId) &
                    row.remoteId.equals(remoteId) &
                    row.chapterSourceId.equals(chapter.sourceId) &
                    row.chapterRemoteId.equals(chapter.remoteId),
              ))
              .getSingleOrNull();
      final clearRows = <AnimeFollowSyncStateRow>[
        ...await historyClearJournal(null),
        if (item != null) ...await historyClearJournal(item.type),
      ];
      for (final at in [
        if (old != null) old.visitedAt,
        if (chapterState?.historyResetAt != null) chapterState!.historyResetAt!,
        for (final row in clearRows)
          if (row.sourceId == 'clear' ||
              row.sourceId == sourceId && row.remoteId == remoteId)
            row.changedAt,
      ]) {
        if (!visitedAt.isAfter(at)) {
          visitedAt = at.add(const Duration(seconds: 1));
        }
      }
      final cached =
          await (_db.select(_db.chapters)..where(
                (row) =>
                    row.sourceId.equals(chapter.sourceId) &
                    row.remoteId.equals(chapter.remoteId),
              ))
              .getSingleOrNull();
      if (cached == null) {
        await _db
            .into(_db.chapters)
            .insert(
              ChaptersCompanion.insert(
                sourceId: chapter.sourceId,
                remoteId: chapter.remoteId,
                itemSourceId: sourceId,
                itemRemoteId: remoteId,
                title: chapter.title,
                url: Value(chapter.url),
                number: Value(chapter.number),
                sortIndex: Value(chapter.sortIndex),
                locked: Value(chapter.locked),
                sourceMetadataJson: Value(chapter.sourceMetadata?.encoded),
              ),
            );
      } else if (cached.itemSourceId != sourceId ||
          cached.itemRemoteId != remoteId) {
        throw StateError('History chapter belongs to another work');
      } else if (chapter.sourceMetadata != null) {
        await (_db.update(_db.chapters)..where(
              (row) =>
                  row.sourceId.equals(chapter.sourceId) &
                  row.remoteId.equals(chapter.remoteId),
            ))
            .write(
              ChaptersCompanion(
                sourceMetadataJson: Value(
                  SourceMetadata.mergeStorage(
                    cached.sourceMetadataJson,
                    chapter.sourceMetadata,
                  ),
                ),
              ),
            );
      }
      final deleteStatement = _db.delete(_db.histories)
        ..where(
          (table) =>
              table.sourceId.equals(sourceId) &
              table.remoteId.equals(remoteId) &
              table.chapterRemoteId.equals(chapter.remoteId),
        );
      await deleteStatement.go();

      await _db
          .into(_db.histories)
          .insert(
            HistoriesCompanion.insert(
              sourceId: sourceId,
              remoteId: remoteId,
              chapterSourceId: chapter.sourceId,
              chapterRemoteId: chapter.remoteId,
              position: Value(position),
              mangaPart: Value(mangaPart),
              device: Value(device),
              visitedAt: visitedAt,
              // Completion survives ordinary revisits; an unread reset
              // invalidates a stale prior completion too.
              isComplete: Value(
                isComplete ||
                    (previous?.isComplete == true &&
                        (chapterState?.historyResetAt == null ||
                            previous!.visitedAt.isAfter(
                              chapterState!.historyResetAt!,
                            ))),
              ),
              totalUnits: Value(totalUnits ?? previous?.totalUnits),
            ),
          );
    });
  }

  Stream<List<MangaChapterStateRow>> watchMangaChapterStates(
    String sourceId,
    String itemRemoteId,
  ) =>
      (_db.select(_db.mangaChapterStates)..where(
            (row) =>
                row.sourceId.equals(sourceId) &
                row.remoteId.equals(itemRemoteId),
          ))
          .watch();

  Stream<List<HistoryRow>> watchChapterHistories(
    String sourceId,
    String itemRemoteId,
  ) =>
      (_db.select(_db.histories)..where(
            (row) =>
                row.sourceId.equals(sourceId) &
                row.remoteId.equals(itemRemoteId) &
                row.chapterSourceId.equals(sourceId),
          ))
          .watch();

  Future<void> _checkMangaChapterOwner(
    String sourceId,
    String itemRemoteId,
    Chapter chapter,
  ) async {
    if (chapter.sourceId != sourceId || chapter.remoteId.isEmpty) {
      throw ArgumentError('章节不属于当前来源');
    }
    final item = await itemByKey(sourceId, itemRemoteId);
    if (item?.type != MediaType.manga) throw StateError('漫画作品未缓存');
    final stored =
        await (_db.select(_db.chapters)..where(
              (row) =>
                  row.sourceId.equals(chapter.sourceId) &
                  row.remoteId.equals(chapter.remoteId),
            ))
            .getSingleOrNull();
    if (stored == null ||
        stored.itemSourceId != sourceId ||
        stored.itemRemoteId != itemRemoteId) {
      throw StateError('章节不属于当前漫画目录');
    }
  }

  Future<void> setChapterRead({
    required String sourceId,
    required String itemRemoteId,
    required Iterable<Chapter> chapters,
    required bool read,
  }) => _writeMangaChapterFlags(sourceId, itemRemoteId, chapters, read: read);

  Future<void> setChapterBookmarked({
    required String sourceId,
    required String itemRemoteId,
    required Iterable<Chapter> chapters,
    required bool bookmarked,
  }) => _writeMangaChapterFlags(
    sourceId,
    itemRemoteId,
    chapters,
    bookmarked: bookmarked,
  );

  Future<void> _writeMangaChapterFlags(
    String sourceId,
    String itemRemoteId,
    Iterable<Chapter> chapters, {
    bool? read,
    bool? bookmarked,
  }) => _db.transaction(() async {
    for (final chapter in chapters) {
      await _checkMangaChapterOwner(sourceId, itemRemoteId, chapter);
      final old =
          await (_db.select(_db.mangaChapterStates)..where(
                (row) =>
                    row.sourceId.equals(sourceId) &
                    row.remoteId.equals(itemRemoteId) &
                    row.chapterSourceId.equals(chapter.sourceId) &
                    row.chapterRemoteId.equals(chapter.remoteId),
              ))
              .getSingleOrNull();
      final now = DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch ~/ 1000 * 1000,
      );
      var updated = old != null && !now.isAfter(old.updatedAt)
          ? old.updatedAt.add(const Duration(seconds: 1))
          : now;
      if (read == false) {
        final history =
            await (_db.select(_db.histories)..where(
                  (row) =>
                      row.sourceId.equals(sourceId) &
                      row.remoteId.equals(itemRemoteId) &
                      row.chapterSourceId.equals(chapter.sourceId) &
                      row.chapterRemoteId.equals(chapter.remoteId),
                ))
                .getSingleOrNull();
        for (final at in [?history?.visitedAt, ?old?.historyResetAt]) {
          if (!updated.isAfter(at)) {
            updated = at.add(const Duration(seconds: 1));
          }
        }
      }
      await _db
          .into(_db.mangaChapterStates)
          .insertOnConflictUpdate(
            MangaChapterStatesCompanion.insert(
              sourceId: sourceId,
              remoteId: itemRemoteId,
              chapterSourceId: chapter.sourceId,
              chapterRemoteId: chapter.remoteId,
              isRead: Value(read ?? old?.isRead ?? false),
              bookmarked: Value(bookmarked ?? old?.bookmarked ?? false),
              historyResetAt: Value(
                read == false ? updated : old?.historyResetAt,
              ),
              totalPages: Value(old?.totalPages),
              updatedAt: updated,
            ),
          );
      if (read == false) {
        await (_db.delete(_db.histories)..where(
              (row) =>
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(itemRemoteId) &
                  row.chapterSourceId.equals(chapter.sourceId) &
                  row.chapterRemoteId.equals(chapter.remoteId),
            ))
            .go();
      }
    }
  });

  Future<void> recordMangaChapterPageCount({
    required String sourceId,
    required String itemRemoteId,
    required Chapter chapter,
    required int totalPages,
  }) => _db.transaction(() async {
    if (totalPages <= 0) throw ArgumentError.value(totalPages, 'totalPages');
    await _checkMangaChapterOwner(sourceId, itemRemoteId, chapter);
    final old =
        await (_db.select(_db.mangaChapterStates)..where(
              (row) =>
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(itemRemoteId) &
                  row.chapterSourceId.equals(chapter.sourceId) &
                  row.chapterRemoteId.equals(chapter.remoteId),
            ))
            .getSingleOrNull();
    if (old?.totalPages == totalPages) return;
    final now = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 * 1000,
    );
    await _db
        .into(_db.mangaChapterStates)
        .insertOnConflictUpdate(
          MangaChapterStatesCompanion.insert(
            sourceId: sourceId,
            remoteId: itemRemoteId,
            chapterSourceId: chapter.sourceId,
            chapterRemoteId: chapter.remoteId,
            isRead: Value(old?.isRead ?? false),
            bookmarked: Value(old?.bookmarked ?? false),
            historyResetAt: Value(old?.historyResetAt),
            totalPages: Value(totalPages),
            updatedAt: old != null && !now.isAfter(old.updatedAt)
                ? old.updatedAt.add(const Duration(seconds: 1))
                : now,
          ),
        );
  });

  /// Visited or explicitly completed chapters; catalog position implies neither.
  Future<Set<(String, String)>> readChapterKeysOf(
    String sourceId,
    String remoteId,
  ) async {
    final rows =
        await (_db.select(_db.histories)..where(
              (row) =>
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(remoteId) &
                  row.chapterSourceId.equals(sourceId),
            ))
            .get();
    final completed =
        await (_db.select(_db.mangaChapterStates)..where(
              (row) =>
                  row.sourceId.equals(sourceId) &
                  row.remoteId.equals(remoteId) &
                  row.chapterSourceId.equals(sourceId) &
                  row.isRead.equals(true),
            ))
            .get();
    return {
      for (final row in rows) (row.chapterSourceId, row.chapterRemoteId),
      for (final row in completed) (row.chapterSourceId, row.chapterRemoteId),
    };
  }

  /// 按来源、作品和章节恢复，不能把另一章或另一来源的页码套过来。
  Future<double?> chapterPositionOf(
    String sourceId,
    String remoteId,
    String chapterRemoteId,
  ) async {
    final query = _db.select(_db.histories)
      ..where(
        (t) =>
            t.sourceId.equals(sourceId) &
            t.remoteId.equals(remoteId) &
            t.chapterRemoteId.equals(chapterRemoteId),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.visitedAt)])
      ..limit(1);
    return (await query.getSingleOrNull())?.position;
  }

  Future<int> chapterMangaPartOf(
    String sourceId,
    String remoteId,
    String chapterRemoteId,
  ) async {
    final query = _db.select(_db.histories)
      ..where(
        (t) =>
            t.sourceId.equals(sourceId) &
            t.remoteId.equals(remoteId) &
            t.chapterRemoteId.equals(chapterRemoteId),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.visitedAt)])
      ..limit(1);
    return (await query.getSingleOrNull())?.mangaPart ?? 0;
  }

  /// 最近的阅读记录（含作品信息，按时间倒序）。
  Future<List<HistoryView>> recentHistory({
    String query = '',
    int? limit = 50,
    MediaType? type,
  }) async {
    // Join the cached chapter title instead of loading a work's full catalog
    // per row; search runs over the whole history before the limit.
    final joined = _db.select(_db.histories).join(<Join<HasResultSet, dynamic>>[
      leftOuterJoin(
        _db.mediaItems,
        _db.mediaItems.sourceId.equalsExp(_db.histories.sourceId) &
            _db.mediaItems.remoteId.equalsExp(_db.histories.remoteId),
      ),
      leftOuterJoin(
        _db.chapters,
        _db.chapters.sourceId.equalsExp(_db.histories.chapterSourceId) &
            _db.chapters.remoteId.equalsExp(_db.histories.chapterRemoteId),
      ),
    ]);
    if (type != null) {
      joined.where(_db.mediaItems.type.equalsValue(type));
    }
    final term = query.trim();
    if (term.isNotEmpty) {
      final pattern = '%${_likeLiteral(term)}%';
      joined.where(
        _db.mediaItems.title.like(pattern, escapeChar: r'\') |
            _db.chapters.title.like(pattern, escapeChar: r'\'),
      );
    }
    joined.orderBy(<OrderingTerm>[OrderingTerm.desc(_db.histories.visitedAt)]);
    if (limit != null) joined.limit(limit);

    final rows = await joined.get();
    return [
      for (final row in rows)
        HistoryView(
          sourceId: row.readTable(_db.histories).sourceId,
          remoteId: row.readTable(_db.histories).remoteId,
          chapterRemoteId: row.readTable(_db.histories).chapterRemoteId,
          chapterTitle: row.readTableOrNull(_db.chapters)?.title ?? '（目录未缓存）',
          position: row.readTable(_db.histories).position,
          visitedAt: row.readTable(_db.histories).visitedAt,
          isComplete: row.readTable(_db.histories).isComplete,
          totalUnits: row.readTable(_db.histories).totalUnits,
          item: switch (row.readTableOrNull(_db.mediaItems)) {
            final itemRow? => _toItem(itemRow),
            _ => null,
          },
        ),
    ];
  }

  static String _likeLiteral(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  /// Latest readable progress for every visited or explicitly completed
  /// chapter. One union query; no per-chapter catalog loads.
  Stream<Map<(String, String, String, String), ChapterReadingProgress>>
  watchReadingProgress() => _db
      .customSelect(
        '''
SELECT h.source_id AS work_source_id, h.remote_id AS work_remote_id,
       h.chapter_source_id AS chapter_source_id,
       h.chapter_remote_id AS chapter_remote_id,
       h.position AS position,
       CASE WHEN s.total_pages IS NOT NULL
            THEN CAST(s.total_pages AS REAL) ELSE h.total_units END
         AS total_units,
       CASE WHEN h.is_complete = 1 OR s.is_read = 1 THEN 1 ELSE 0 END
         AS is_complete,
       h.visited_at AS visited_at,
       c.title AS chapter_title
FROM histories h
LEFT JOIN manga_chapter_states s
  ON s.source_id = h.source_id AND s.remote_id = h.remote_id
 AND s.chapter_source_id = h.chapter_source_id
 AND s.chapter_remote_id = h.chapter_remote_id
LEFT JOIN chapters c
  ON c.source_id = h.chapter_source_id
 AND c.remote_id = h.chapter_remote_id
WHERE s.history_reset_at IS NULL OR s.is_read = 1
   OR h.visited_at > s.history_reset_at
UNION ALL
SELECT s.source_id, s.remote_id, s.chapter_source_id, s.chapter_remote_id,
       0.0, CAST(s.total_pages AS REAL), 1, s.updated_at,
       c.title
FROM manga_chapter_states s
LEFT JOIN histories h
  ON h.source_id = s.source_id AND h.remote_id = s.remote_id
 AND h.chapter_source_id = s.chapter_source_id
 AND h.chapter_remote_id = s.chapter_remote_id
LEFT JOIN chapters c
  ON c.source_id = s.chapter_source_id
 AND c.remote_id = s.chapter_remote_id
WHERE s.is_read = 1 AND h.id IS NULL
''',
        readsFrom: {_db.histories, _db.mangaChapterStates, _db.chapters},
      )
      .watch()
      .map((rows) {
        final result =
            <(String, String, String, String), ChapterReadingProgress>{};
        for (final row in rows) {
          final data = row.data;
          final rawVisited = data['visited_at'];
          final visitedAt = switch (rawVisited) {
            final DateTime value => value,
            final int value => DateTime.fromMillisecondsSinceEpoch(
              value * 1000,
            ),
            final String value => DateTime.tryParse(value),
            _ => null,
          };
          final key = (
            data['work_source_id']! as String,
            data['work_remote_id']! as String,
            data['chapter_source_id']! as String,
            data['chapter_remote_id']! as String,
          );
          result[key] = ChapterReadingProgress(
            position: (data['position'] as num?)?.toDouble() ?? 0,
            totalUnits: (data['total_units'] as num?)?.toDouble(),
            isComplete: data['is_complete'] == 1,
            visitedAt: visitedAt,
            chapterTitle: (data['chapter_title'] as String?) ?? '',
          );
        }
        return result;
      });

  /// 某作品最近读到哪一章（用于「继续阅读」）。
  Future<HistoryView?> lastReadOf(String sourceId, String remoteId) async {
    final query = _db.select(_db.histories)
      ..where(
        (table) =>
            table.sourceId.equals(sourceId) & table.remoteId.equals(remoteId),
      )
      ..orderBy([(table) => OrderingTerm.desc(table.visitedAt)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return HistoryView(
      sourceId: row.sourceId,
      remoteId: row.remoteId,
      chapterRemoteId: row.chapterRemoteId,
      chapterTitle: '',
      position: row.position,
      visitedAt: row.visitedAt,
      isComplete: row.isComplete,
      totalUnits: row.totalUnits,
    );
  }

  Future<void> clearHistory({MediaType? type}) async {
    await _db.transaction(() async {
      var clearedAt = DateTime.now();
      final histories = await _db.select(_db.histories).get();
      for (final history in histories) {
        final item = await itemByKey(history.sourceId, history.remoteId);
        if (type != null && item?.type != type) continue;
        if (!clearedAt.isAfter(history.visitedAt)) {
          clearedAt = history.visitedAt.add(const Duration(seconds: 1));
        }
      }
      await setHistoryClearedAt(type, clearedAt);
      if (type == null) {
        await _db.delete(_db.histories).go();
      } else {
        await _db.customStatement(
          'DELETE FROM histories WHERE EXISTS (SELECT 1 FROM media_items '
          'WHERE media_items.source_id = histories.source_id '
          'AND media_items.remote_id = histories.remote_id AND media_items.type = ?)',
          [type.name],
        );
        _db.notifyUpdates({
          TableUpdate.onTable(_db.histories, kind: UpdateKind.delete),
        });
      }
    });
  }

  // ------------------------------------------------------------ 映射

  MediaItem _toItem(MediaItemRow row) => MediaItem(
    sourceId: row.sourceId,
    remoteId: row.remoteId,
    type: row.type,
    title: row.title,
    url: row.url,
    coverUrl: row.coverUrl,
    author: row.author,
    description: row.description,
    tags: _decodeTags(row.tagsJson),
    rating: row.rating,
    status: row.status,
    localMangaMetadata: row.type == MediaType.manga
        ? MangaMetadataOverride.readOptionalDetailJson(row.detailJson)
        : null,
    sourceMetadata: SourceMetadata.fromStorage(row.sourceMetadataJson),
  );

  Chapter _toChapter(ChapterRow row) => Chapter(
    sourceId: row.sourceId,
    remoteId: row.remoteId,
    title: row.title,
    url: row.url,
    number: row.number,
    sortIndex: row.sortIndex,
    volumeTitle: row.volumeTitle,
    releaseDate: row.releaseDate,
    locked: row.locked,
    content: _decodeContent(row.contentJson),
    sourceMetadata: SourceMetadata.fromStorage(row.sourceMetadataJson),
  );

  /// 离线缓存的正文（下载后写入，未下载为 null）。
  ChapterContent? _decodeContent(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return ChapterContent.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  List<String> _decodeTags(String? raw) {
    if (raw == null || raw.isEmpty) return const <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return <String>[
          for (final tag in decoded)
            if (tag != null) tag.toString(),
        ];
      }
    } on FormatException {
      return const <String>[];
    }
    return const <String>[];
  }
}
