import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/database_provider.dart';
import '../../core/models/media_item.dart';
import '../../core/models/media_type.dart';
import '../../core/source/bangumi_public_client.dart';
import '../../core/source/http_client.dart';

import '../library/data/library_repository.dart';

class AnimeFilter {
  const AnimeFilter({
    this.tags = const <String>[],
    this.year,
    this.quarter,
    this.minScore,
    this.maxScore,
    this.sort = 'heat',
    this.onlyWatching = false,
    this.hideCompleted = false,
    this.hideDropped = false,
  });

  final List<String> tags;
  final int? year, quarter;
  final double? minScore, maxScore;
  final String sort;
  final bool onlyWatching, hideCompleted, hideDropped;

  AnimeFilter withTags(List<String> value) => AnimeFilter(
    tags: value,
    year: year,
    quarter: quarter,
    minScore: minScore,
    maxScore: maxScore,
    sort: sort,
    onlyWatching: onlyWatching,
    hideCompleted: hideCompleted,
    hideDropped: hideDropped,
  );

  bool get active =>
      tags.isNotEmpty ||
      year != null ||
      quarter != null ||
      minScore != null ||
      maxScore != null ||
      sort != 'heat' ||
      onlyWatching ||
      hideCompleted ||
      hideDropped;

  AnimePublicFilter get publicFilter => AnimePublicFilter(
    tags: tags,
    year: year,
    quarter: quarter,
    minScore: minScore,
    maxScore: maxScore,
    sort: sort,
  );

  Map<String, Object?> get body => publicFilter.toBody();

  Map<String, Object?> toJson() => {
    'version': 1,
    'tags': tags,
    'year': year,
    'quarter': quarter,
    'minScore': minScore,
    'maxScore': maxScore,
    'sort': sort,
    'onlyWatching': onlyWatching,
    'hideCompleted': hideCompleted,
    'hideDropped': hideDropped,
  };

  static AnimeFilter fromJson(Object? value) {
    if (value is! Map || value['version'] != 1) return const AnimeFilter();
    final sort = '${value['sort'] ?? 'heat'}';
    return AnimeFilter(
      tags: value['tags'] is List
          ? [
              for (final tag in value['tags'] as List)
                if (tag is String) tag,
            ]
          : const [],
      year: value['year'] is num ? (value['year'] as num).toInt() : null,
      quarter: value['quarter'] is num
          ? (value['quarter'] as num).toInt()
          : null,
      minScore: value['minScore'] is num
          ? (value['minScore'] as num).toDouble()
          : null,
      maxScore: value['maxScore'] is num
          ? (value['maxScore'] as num).toDouble()
          : null,
      sort: const ['heat', 'rank', 'score', 'date'].contains(sort)
          ? sort
          : 'heat',
      onlyWatching: value['onlyWatching'] == true,
      hideCompleted: value['hideCompleted'] == true,
      hideDropped: value['hideDropped'] == true,
    );
  }
}

MediaItem bangumiItem(Map<Object?, Object?> node, {MediaItem? fallback}) {
  final name = '${node['name_cn'] ?? node['nameCN'] ?? ''}'.trim();
  final rawName = '${node['name'] ?? ''}'.trim();
  final images = node['images'];
  final rating = node['rating'];
  final platform = node['platform'];
  final rawTags = node['tags'];
  final tags = <String>[
    for (final tag in rawTags is List ? rawTags : const <Object?>[])
      if (tag is Map && tag['name'] is String)
        '${tag['name']}'
      else if (tag is String)
        tag,
  ];
  final cover = images is Map
      ? '${images['large'] ?? images['common'] ?? ''}'.trim()
      : '';
  final description = node['summary']?.toString().trim() ?? '';
  final status = platform is Map
      ? '${platform['typeCN'] ?? platform['type'] ?? platform['id'] ?? ''}'.trim()
      : '${platform ?? ''}'.trim();
  final id = node['id'];
  return MediaItem(
    sourceId: 'bangumi-anime',
    remoteId: '$id',
    type: MediaType.anime,
    title: name.isNotEmpty
        ? name
        : rawName.isNotEmpty
        ? rawName
        : fallback?.title ?? '',
    url: id == null ? fallback?.url : 'https://bgm.tv/subject/$id',
    coverUrl: cover.isNotEmpty ? cover : fallback?.coverUrl,
    rating: rating is Map
        ? double.tryParse('${rating['score']}') ?? fallback?.rating
        : fallback?.rating,
    description: description.isNotEmpty
        ? description
        : fallback?.description,
    status: status.isNotEmpty ? status : fallback?.status,
    tags: tags.isNotEmpty ? tags : fallback?.tags ?? const <String>[],
  );
}

bool _hasContent(Object? value) {
  if (value == null) return false;
  if (value is String) return value.trim().isNotEmpty;
  if (value is Iterable) return value.isNotEmpty;
  if (value is Map) return value.isNotEmpty;
  return true;
}

Map<String, Object?> _mergeSubject(
  Map<String, Object?>? base,
  Map<String, Object?> overlay,
) {
  final merged = <String, Object?>{...?base};
  for (final entry in overlay.entries) {
    final value = entry.value;
    final current = merged[entry.key];
    if (value is Map && current is Map) {
      merged[entry.key] = _mergeSubject(
        Map<String, Object?>.from(current),
        Map<String, Object?>.from(value),
      );
    } else if (_hasContent(value)) {
      merged[entry.key] = value;
    } else if (!merged.containsKey(entry.key)) {
      merged[entry.key] = value;
    }
  }
  return merged;
}

Map<String, Object?>? _cachedSubject(Object? saved, {required String id}) {
  if (saved is! Map || saved['format'] != 'bangumi-public-v1') return null;
  final payload = saved['payload'];
  final Object? value = payload is List
      ? payload.firstOrNull
      : payload is Map
      ? (payload['data'] is List
            ? (payload['data'] as List).firstOrNull
            : payload)
      : null;
  if (value is! Map) return null;
  final row = Map<String, Object?>.from(value);
  if ('${row['id']}' != id) return null;
  if (row['type'] != null && row['type'] != 2) return null;
  return row;
}

Map<String, Object?> _normalizeNextSubject(Map<Object?, Object?> raw) {
  final row = Map<String, Object?>.from(raw);
  final nameCn = row['name_cn'] ?? row['nameCN'];
  if (!_hasContent(row['name_cn']) && _hasContent(nameCn)) {
    row['name_cn'] = nameCn;
  }
  final image = row['image'];
  if (!_hasContent(row['images']) && _hasContent(image)) {
    row['images'] = <String, Object?>{'large': image, 'common': image};
  }
  final platform = row['platform'];
  if (platform is Map) {
    row['platform'] =
        platform['typeCN'] ?? platform['type'] ?? platform['id'];
  }
  final airtime = row['airtime'];
  if (!_hasContent(row['date']) && airtime is Map) {
    row['date'] = airtime['date'];
  }
  final infobox = row['infobox'];
  if (infobox is List) {
    row['infobox'] = [
      for (final value in infobox)
        if (value is Map)
          Map<String, Object?>.from(value)
            ..['value'] = value['value'] ?? value['values']
        else
          value,
    ];
  }
  return row;
}

void _validateSubject(Map<String, Object?> row, String id) {
  if ('${row['id']}' != id || (row['type'] != null && row['type'] != 2)) {
    throw const FormatException('公开资料的番剧身份不一致');
  }
}

class AnimeInfoPage {
  const AnimeInfoPage(
    this.rows, {
    this.nextOffset = 0,
    this.hasMore = false,
    this.cached = false,
    this.refreshError,
    this.canonical,
  });
  final List<Map<String, Object?>> rows;
  final int nextOffset;
  final bool hasMore, cached;
  final Object? refreshError;

  /// Full v0 subject enrichment for a fast Next overview. Null when the
  /// returned page is already canonical or no background enrichment applies.
  final Future<AnimeInfoPage?>? canonical;
}

class AnimeInfoRepository {
  AnimeInfoRepository(this.publicClient, this.db);
  final BangumiPublicClient publicClient;
  final AppDatabase db;
  final _inflight =
      <
        (String, String, int, SourceRequestCancellation?, bool, bool),
        Future<AnimeInfoPage>
      >{};

  Future<Map<String, Object?>> character(String id) =>
      publicClient.character(id);

  Future<AnimeInfoPage> section(
    String id,
    String section, {
    int offset = 0,
    MediaItem? subject,
    bool refresh = false,
    bool fastOverview = false,
  }) {
    final key = (
      id,
      section,
      offset,
      SourceRequestCancellation.current,
      refresh,
      fastOverview,
    );
    return _inflight.putIfAbsent(key, () async {
      try {
        return await _section(
          id,
          section,
          offset: offset,
          refresh: refresh,
          subject: subject,
          fastOverview: fastOverview,
        );
      } finally {
        unawaited(_inflight.remove(key));
      }
    });
  }

  Future<AnimeInfoPage> _section(
    String id,
    String section, {
    int offset = 0,
    MediaItem? subject,
    bool refresh = false,
    bool fastOverview = false,
  }) async {
    final owner = SourceRequestCancellation.current;
    final query = db.select(
      db.mediaItems,
    )..where((t) => t.sourceId.equals('bangumi-anime') & t.remoteId.equals(id));
    var item = await query.getSingleOrNull();
    if (item == null && subject != null) {
      if (subject.sourceId != 'bangumi-anime' ||
          subject.remoteId != id ||
          subject.type != MediaType.anime) {
        throw ArgumentError('公开资料缓存的番剧身份不一致');
      }
      await LibraryRepository(db).cacheItem(subject);
      item = await query.getSingleOrNull();
    }
    if (SourceRequestCancellation.current?.cancelled == true) {
      throw StateError('公开资料请求已取消');
    }
    final cache = item?.detailJson == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(item!.detailJson!) as Map);
    final key = '$section:$offset';

    AnimeInfoPage parse(
      Object? raw, {
      bool cached = false,
      Object? refreshError,
    }) {
      if (raw is Map && raw['format'] == 'bangumi-public-v1') {
        raw = raw['payload'];
      }
      final values = raw is List
          ? raw
          : raw is Map
          ? raw['data'] ?? raw['list']
          : null;
      if (values is! List) throw const FormatException('资料返回结构有变化');
      final rows = [
        for (final value in values)
          if (value is Map) Map<String, Object?>.from(value),
      ];
      final total = raw is Map ? raw['total'] : null;
      final next = offset + values.length;
      return AnimeInfoPage(
        rows,
        nextOffset: next,
        hasMore:
            raw is Map &&
            values.isNotEmpty &&
            (total is num
                ? next < total
                : values.length >= (section == 'episodes' ? 100 : 20)),
        cached: cached,
        refreshError: refreshError,
      );
    }

    Future<void> enrich(AnimeInfoPage page) async {
      final subject = page.rows.single;
      _validateSubject(subject, id);
      await LibraryRepository(db).cacheItem(bangumiItem(subject));
    }

    final saved = cache[key];
    if (!refresh && saved is Map && saved['format'] == 'bangumi-public-v1') {
      final updatedAt = DateTime.tryParse('${saved['updatedAt']}');
      final age = updatedAt == null
          ? null
          : DateTime.now().difference(updatedAt);
      final complete = saved['canonical'] != false;
      if (complete &&
          age != null &&
          !age.isNegative &&
          age < const Duration(minutes: 5)) {
        final result = parse(saved, cached: true);
        if (!fastOverview && section == 'info') {
          await enrich(result);
        }
        return result;
      }
    }

    Future<void> persistInfo(
      Object? raw, {
      SourceRequestCancellation? owner,
      bool canonical = false,
    }) async {
      await db.transaction(() async {
        if (owner?.cancelled == true) return;
        final current = await query.getSingleOrNull();
        final merged = current?.detailJson == null
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(
                jsonDecode(current!.detailJson!) as Map,
              );
        merged[key] = {
          'format': 'bangumi-public-v1',
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
          'canonical': canonical,
          'payload': raw,
        };
        if (owner?.cancelled == true) return;
        await (db.update(db.mediaItems)..where(
              (t) =>
                  t.sourceId.equals('bangumi-anime') & t.remoteId.equals(id),
            ))
            .write(
              MediaItemsCompanion(detailJson: Value(jsonEncode(merged))),
            );
      });
    }

    if (section == 'info' &&
        fastOverview &&
        publicClient.routes.mirrorEnabled) {
      try {
        final next = await publicClient.subjectP1(id);
        if (owner?.cancelled == true) {
          throw StateError('公开资料请求已取消');
        }
        final nextSubject = Map<String, Object?>.from(next);
        _validateSubject(nextSubject, id);
        final overview = _mergeSubject(
          _cachedSubject(saved, id: id),
          _normalizeNextSubject(nextSubject),
        );
        final result = parse([overview]);

        Future<AnimeInfoPage?> canonicalInfo() async {
          try {
            final raw = owner == null
                ? await publicClient.subjectV0(id)
                : await owner.run(() => publicClient.subjectV0(id));
            if (owner?.cancelled == true) return null;
            final canonical = Map<String, Object?>.from(raw);
            _validateSubject(canonical, id);
            final enriched = _mergeSubject(overview, canonical);
            final page = parse([enriched]);
            await enrich(page);
            if (owner?.cancelled == true) return null;
            await persistInfo([enriched], owner: owner, canonical: true);
            return owner?.cancelled == true ? null : page;
          } catch (_) {
            return null;
          }
        }

        try {
          if (item == null) {
            await LibraryRepository(db).cacheItem(bangumiItem(overview));
            item = await query.getSingleOrNull();
          }
          await persistInfo([overview], owner: owner);
        } catch (_) {
          if (owner?.cancelled == true) rethrow;
        }
        if (owner?.cancelled == true) {
          throw StateError('公开资料请求已取消');
        }

        return AnimeInfoPage(
          result.rows,
          nextOffset: result.nextOffset,
          hasMore: result.hasMore,
          canonical: canonicalInfo(),
        );
      } catch (_) {
        if (owner?.cancelled == true) rethrow;
        // The compact Next route is unavailable; use the full subject path.
      }
    }

    try {
      final Object? raw;
      if (section == 'info') {
        raw = [await publicClient.subject(id, refresh: refresh)];
      } else if (section == 'episodes') {
        raw = {'data': await publicClient.episodes(id, offset: offset)};
      } else {
        raw = await publicClient.section(id, section, offset: offset);
      }
      final result = parse(raw);
      if (owner?.cancelled == true) {
        throw StateError('公开资料请求已取消');
      }
      if (section == 'info') {
        await enrich(result);
      }
      if (item != null || section == 'info') {
        await persistInfo(raw, canonical: true);
      }
      return result;
    } catch (error) {
      if (owner?.cancelled == true) rethrow;
      if (cache.containsKey(key)) {
        return parse(cache[key], cached: true, refreshError: error);
      }
      rethrow;
    }
  }
}

final animeInfoRepositoryProvider = Provider(
  (ref) => AnimeInfoRepository(
    ref.watch(bangumiPublicClientProvider),
    ref.watch(databaseProvider),
  ),
);
