import 'package:drift/drift.dart';

import '../models/media_type.dart';

/// 本地数据库表定义（对齐 PROJECT_SPEC 第 5 章）。
///
/// 核心不变量（继承自 Mixn）：业务键一律是 `(sourceId, remoteId)` 复合键，
/// 禁止只用 remoteId —— 所以下面凡是内容相关表，主键都包含 sourceId。
///
/// 说明：`sourceId` / `remoteId` 用 `(sourceId, remoteId)` 语义命名，
/// 在章节、历史、下载等表里复用同一对列名，保持可读性与一致性。

/// 内容来源（内置适配器 + JS 扩展源）。
@DataClassName('SourceRow')
class Sources extends Table {
  /// 稳定本地标识，非站点数字 ID。
  TextColumn get id => text()();

  TextColumn get name => text()();

  /// 该源提供的内容形态，见 [MediaType]。
  TextColumn get type => textEnum<MediaType>()();

  TextColumn get lang => text().withDefault(const Constant('zh'))();

  /// 来源类型，见 [SourceKind]。
  TextColumn get kind => textEnum<SourceKind>()();

  /// 扩展源版本号（内置源为 null）。
  TextColumn get version => text().nullable()();

  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  /// 规则正文：声明式规则存 JSON，JS 扩展源存脚本源码（内置源为 null）。
  TextColumn get ruleText => text().nullable()();

  /// 扩展源所属仓库地址。
  TextColumn get repoUrl => text().nullable()();

  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// 作品（一部番剧 / 一部漫画 / 一本小说）。
@DataClassName('MediaItemRow')
class MediaItems extends Table {
  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  TextColumn get type => textEnum<MediaType>()();

  TextColumn get title => text()();

  /// 详情页地址（相对地址在入库前已补全为绝对地址）。
  ///
  /// 必须持久化：从书架点进详情要靠它，丢了就得重新搜一次。
  TextColumn get url => text().nullable()();

  TextColumn get coverUrl => text().nullable()();

  TextColumn get author => text().nullable()();

  TextColumn get description => text().nullable()();

  /// 标签 / 题材，JSON 数组字符串。
  TextColumn get tagsJson => text().nullable()();

  RealColumn get rating => real().nullable()();

  /// 连载中 / 已完结 / 未知（原样保留来源文案）。
  TextColumn get status => text().nullable()();

  /// 详情页扩展字段（同书版本、关联推荐等），JSON。
  TextColumn get detailJson => text().nullable()();

  TextColumn get sourceMetadataJson => text().nullable()();

  DateTimeColumn get cachedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId, remoteId};
}

/// 章节 / 剧集。
///
/// 小说沿用 Mixn 的「卷 → 章」两级结构：卷名存在 [volumeTitle]，
/// 番剧与漫画该列为 null。
@DataClassName('ChapterRow')
class Chapters extends Table {
  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  /// 所属作品的外键（复合）。
  TextColumn get itemSourceId => text()();

  TextColumn get itemRemoteId => text()();

  TextColumn get title => text()();

  /// 章节页地址（取正文要用）。
  TextColumn get url => text().nullable()();

  /// 章节号，支持 4.5 / 4.a 这类小数与字母后缀（参考 Mihon 的章节号识别）。
  RealColumn get number => real().nullable()();

  /// 排序用序号，避免章节号缺失时顺序错乱。
  IntColumn get sortIndex => integer().withDefault(const Constant(0))();

  TextColumn get volumeTitle => text().nullable()();

  DateTimeColumn get releaseDate => dateTime().nullable()();

  /// 付费 / 锁定章节：只标注，不绕过、不缓存、不导出。
  BoolColumn get locked => boolean().withDefault(const Constant(false))();

  /// 正文 / 图片列表 / 播放线路，JSON。
  TextColumn get contentJson => text().nullable()();

  TextColumn get sourceMetadataJson => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId, remoteId};
}

/// 书架条目（用户已收藏的内容 + 进度）。
@DataClassName('LibraryEntryRow')
class LibraryEntries extends Table {
  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  TextColumn get type => textEnum<MediaType>()();

  /// 看到第几章（番剧为集数）。
  RealColumn get progress => real().withDefault(const Constant<double>(0))();

  /// 用户评分（0~10，未评为 null）。
  IntColumn get score => integer().nullable()();

  /// 在看 / 想看 / 看过 / 搁置 / 抛弃（对齐 Bangumi 五态）。
  TextColumn get status => text().withDefault(const Constant('doing'))();

  BoolColumn get pinned => boolean().withDefault(const Constant(false))();

  /// 来源报告的未读/新增章数（LK 有此能力，其他源靠刷新对比）。
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get addedAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{sourceId, remoteId};
}

/// 书架分类。
@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  /// Owning workspace, persisted as MediaType.name. Real writes set this explicitly.
  TextColumn get module => text().withDefault(const Constant('manga'))();

  IntColumn get sortIndex => integer().withDefault(const Constant(0))();

  BoolColumn get hidden => boolean().withDefault(const Constant(false))();

  /// null 为手动分类；非空为版本化的本地筛选规则。
  TextColumn get rulesJson => text().nullable()();
}

/// 书架条目 ↔ 分类 多对多。
@DataClassName('LibraryCategoryLinkRow')
class LibraryCategoryLinks extends Table {
  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  IntColumn get categoryId => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    sourceId,
    remoteId,
    categoryId,
  };
}

/// 阅读历史。
@DataClassName('HistoryRow')
class Histories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  TextColumn get chapterSourceId => text()();

  TextColumn get chapterRemoteId => text()();

  /// 位置：番剧为秒，漫画为页，小说为段落偏移。
  RealColumn get position => real().withDefault(const Constant<double>(0))();

  /// Manga display region: 0 = whole image, 1 = left half, 2 = right half.
  IntColumn get mangaPart => integer().withDefault(const Constant(0))();

  /// Chapter finished at its actual end. Explicit manga read state wins.
  BoolColumn get isComplete => boolean().withDefault(const Constant(false))();

  /// Total countable units: anime seconds, manga pages, novel layout blocks.
  RealColumn get totalUnits => real().nullable()();

  /// 产生该记录的设备标识（多设备同步时用于冲突判断）。
  TextColumn get device => text().nullable()();

  DateTimeColumn get visitedAt => dateTime()();

  /// 无痕模式产生的记录不参与同步。
  BoolColumn get incognito => boolean().withDefault(const Constant(false))();
}

/// Explicit per-chapter reader state. Histories remain visit/resume records.
@DataClassName('MangaChapterStateRow')
class MangaChapterStates extends Table {
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text()();
  TextColumn get chapterSourceId => text()();
  TextColumn get chapterRemoteId => text()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  BoolColumn get bookmarked => boolean().withDefault(const Constant(false))();
  IntColumn get totalPages => integer().nullable()();

  /// Explicit unread reset; older synchronized positions must not revive.
  DateTimeColumn get historyResetAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {
    sourceId,
    remoteId,
    chapterSourceId,
    chapterRemoteId,
  };
}

/// 下载任务与已下载内容。
@DataClassName('DownloadRow')
class Downloads extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  TextColumn get chapterSourceId => text()();

  TextColumn get chapterRemoteId => text()();

  /// queued / running / done / failed。
  TextColumn get status => text()();

  RealColumn get progress => real().withDefault(const Constant<double>(0))();

  /// Persistent next-task order. A running task is never preempted by reordering.
  IntColumn get queuePosition => integer().withDefault(const Constant(0))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get retryAt => dateTime().nullable()();
  IntColumn get receivedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().nullable()();
  IntColumn get completedPages => integer().withDefault(const Constant(0))();
  IntColumn get totalPages => integer().nullable()();
  RealColumn get speedBytesPerSecond =>
      real().withDefault(const Constant<double>(0))();

  /// 目标分辨率高度（p）；null 表示来源默认线路。
  IntColumn get preferredHeight => integer().nullable()();

  /// 实际下载分辨率高度（p）；null 表示未知，绝不回填偏好值。
  IntColumn get videoHeight => integer().nullable()();

  TextColumn get path => text().nullable()();

  TextColumn get errorMessage => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
}

/// 追踪服务绑定（Bangumi / AniList）。
@DataClassName('TrackBindRow')
class TrackBinds extends Table {
  TextColumn get sourceId => text()();

  TextColumn get remoteId => text()();

  /// bangumi / anilist / mal。
  TextColumn get service => text()();

  /// 远端条目 ID。
  TextColumn get remoteTrackId => text()();

  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{
    sourceId,
    remoteId,
    service,
  };
}

/// Durable compensation record; deleted in the same transaction as imported
/// database rows. Its presence means Hive settings must be restored on startup.
class BackupImportJournals extends Table {
  IntColumn get id => integer()();
  TextColumn get previousValuesJson => text()();
  TextColumn get missingKeysJson => text()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// 人工确认的资料作品与播放站映射；不通过标题自动合并。
@DataClassName('AnimeSourceLinkRow')
class AnimeSourceLinks extends Table {
  TextColumn get subjectSourceId => text()();
  TextColumn get subjectRemoteId => text()();
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get alias => text().withDefault(const Constant(''))();
  TextColumn get lastChapterId => text().nullable()();
  DateTimeColumn get selectedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {
    subjectSourceId,
    subjectRemoteId,
    sourceId,
  };
}

@DataClassName('MangaFeedRow')
class MangaFeeds extends Table {
  TextColumn get id => text()();
  TextColumn get sourceId => text()();
  TextColumn get name => text()();
  TextColumn get kind => text()();
  TextColumn get feedId => text().withDefault(const Constant('popular'))();
  TextColumn get query => text().withDefault(const Constant(''))();
  TextColumn get filtersJson => text().withDefault(const Constant('[]'))();
  BoolColumn get hidden => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MangaUpdateRow')
class MangaUpdates extends Table {
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text()();
  TextColumn get status => text().withDefault(const Constant('queued'))();
  TextColumn get error => text().nullable()();
  IntColumn get added => integer().withDefault(const Constant(0))();
  IntColumn get generation => integer().withDefault(const Constant(0))();
  IntColumn get notifiedGeneration =>
      integer().withDefault(const Constant(0))();
  DateTimeColumn get checkedAt => dateTime().nullable()();
  DateTimeColumn get notifiedAt => dateTime().nullable()();
  @override
  Set<Column<Object>> get primaryKey => {sourceId, remoteId};
}

/// Recently discovered chapters, independent of the latest check result.
@DataClassName('MangaUpdateChapterRow')
class MangaUpdateChapters extends Table {
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text()();
  TextColumn get chapterId => text()();
  DateTimeColumn get discoveredAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sourceId, remoteId, chapterId};
}

/// A committed discovery that still needs a download task.
class MangaAutoDownloadIntents extends Table {
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text()();
  TextColumn get chapterId => text()();

  @override
  Set<Column<Object>> get primaryKey => {sourceId, remoteId, chapterId};
}

@DataClassName('MigrationPlanRow')
class MigrationPlans extends Table {
  TextColumn get id => text()();
  TextColumn get payload => text()();
  TextColumn get status => text().withDefault(const Constant('ready'))();
  TextColumn get error => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('MergedMangaReferenceRow')
class MergedMangaReferences extends Table {
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text()();
  TextColumn get membersJson => text()();
  TextColumn get chapterGroupsJson => text()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {sourceId, remoteId};
}

/// Durable sync clocks, including legacy anime deletions, local membership
/// decisions and namespaced library/history-clear records. Reuse preserves
/// existing backups without changing the schema. Namespace/account identifiers
/// are SHA-256 digests and never contain credentials or executable source data.
@DataClassName('AnimeFollowSyncStateRow')
class AnimeFollowSyncStates extends Table {
  TextColumn get accountKey => text()();
  TextColumn get sourceId => text()();
  TextColumn get remoteId => text()();
  DateTimeColumn get changedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  @override
  Set<Column<Object>> get primaryKey => {accountKey, sourceId, remoteId};
}
