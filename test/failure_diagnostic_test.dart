import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/db/app_database.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/source_descriptor.dart';
import 'package:triomi/core/models/source_exception.dart';
import 'package:triomi/core/source/kazumi_source.dart';
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_providers.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/detail/anime_source_sheet.dart';
import 'package:triomi/features/diagnostics/failure_diagnostic.dart';
import 'package:triomi/features/downloads/data/download_providers.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/downloads/downloads_page.dart';
import 'package:triomi/features/player/data/player_settings.dart';
import 'package:triomi/features/player/player_page.dart';
import 'package:triomi/features/search/search_page.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _FailingSearchSource implements SearchProvider, DetailProvider, ContentProvider {
  _FailingSearchSource({
    required this.id,
    required this.name,
    required this.type,
    required this.error,
  });

  final String id;
  final String name;
  final MediaType type;
  final Object error;

  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: name,
    type: type,
    kind: SourceKind.plugin,
    capabilities: const {
      SourceCapability.search,
      SourceCapability.detail,
      SourceCapability.content,
    },
  );

  @override
  bool get isReady => true;

  @override
  Future<List<MediaItem>> search(String keyword, {int page = 1}) async {
    throw error;
  }

  @override
  Future<MediaItem> detail(MediaItem item) async => item;

  @override
  Future<List<Chapter>> chapters(MediaItem item) async => const [];

  @override
  Future<ChapterContent> content(Chapter chapter) => throw error;
}

class _StubSources extends SourceRegistryController {
  _StubSources(this.snapshot);
  final SourceRegistrySnapshot snapshot;

  @override
  Future<SourceRegistrySnapshot> build() async => snapshot;
}

class _StubDownloadQueue extends DownloadController {
  @override
  Future<List<DownloadGroup>> build() async => const [];

  @override
  Future<void> resume() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FailureDiagnostic common formatter', () {
    test('formats strictly phase + safe source + enum category + numeric status + retryability', () {
      final diagnostic = FailureDiagnostic(
        phase: DiagnosticPhase.sourceSearch,
        sourceName: '轻之国度',
        category: FailureDiagnosticCategory.rateLimited,
        statusCode: 429,
        retryability: DiagnosticRetryability.retryable,
      );
      expect(
        diagnostic.format(),
        'phase: source_search\n'
        'source: 轻之国度\n'
        'category: rate_limited\n'
        'status: 429\n'
        'retryable: retryable',
      );
    });

    test('sanitizes unsafe source display names containing URLs, credentials, or exception text', () {
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('https://user:pass@secret.test/api?token=abc'),
        'unknown',
      );
      for (final address in ['internal.example', '192.0.2.10:8080']) {
        expect(FailureDiagnostic.sanitizeSourceDisplayName(address), 'unknown');
      }
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('Bearer eyJhbGciOiJIUzI1NiJ9'),
        'unknown',
      );
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('Cookie: session=secret123'),
        'unknown',
      );
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('SocketException: failed host'),
        'unknown',
      );
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('  '),
        'unknown',
      );
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('MangaDex\nExtra'),
        'MangaDex Extra',
      );
      expect(
        FailureDiagnostic.sanitizeSourceDisplayName('轻书架'),
        '轻书架',
      );
    });

    test('never leaks exception text, URLs, or credentials across error types', () {
      const secretUrl = 'https://alice:topsecret@private.example.com/v1/search?api_key=XYZ987';
      const secretToken = 'Bearer super-secret-jwt-token';

      final sourceError = SourceException(
        sourceId: 'src-1',
        type: SourceErrorType.auth,
        statusCode: 403,
        message: 'Denied at $secretUrl with $secretToken',
      );
      final fromSource = FailureDiagnostic.fromError(
        phase: DiagnosticPhase.sourceSearch,
        sourceName: '示例站点',
        error: sourceError,
      ).format();
      expect(fromSource, contains('phase: source_search'));
      expect(fromSource, contains('source: 示例站点'));
      expect(fromSource, contains('category: auth'));
      expect(fromSource, contains('status: 403'));
      expect(fromSource, contains('retryable: non_retryable'));
      expect(fromSource, isNot(contains('private.example.com')));
      expect(fromSource, isNot(contains('topsecret')));
      expect(fromSource, isNot(contains('XYZ987')));
      expect(fromSource, isNot(contains('super-secret')));
      expect(fromSource, isNot(contains('Denied')));

      final dioError = DioException(
        requestOptions: RequestOptions(
          path: secretUrl,
          headers: {'Authorization': secretToken},
        ),
        response: Response(
          requestOptions: RequestOptions(path: secretUrl),
          statusCode: 503,
          data: 'Internal traceback $secretToken',
        ),
        type: DioExceptionType.badResponse,
        message: 'Upstream failed at $secretUrl',
      );
      final fromDio = FailureDiagnostic.fromError(
        phase: DiagnosticPhase.playerResolve,
        sourceName: '播放站',
        error: dioError,
      ).format();
      expect(fromDio, contains('phase: player_resolve'));
      expect(fromDio, contains('category: server'));
      expect(fromDio, contains('status: 503'));
      expect(fromDio, contains('retryable: retryable'));
      expect(fromDio, isNot(contains('private.example.com')));
      expect(fromDio, isNot(contains('super-secret')));
      expect(fromDio, isNot(contains('Upstream')));

      final verification = FailureDiagnostic.fromError(
        phase: DiagnosticPhase.sourceSearch,
        sourceName: '验证站',
        error: const KazumiVerificationRequired('k1', secretUrl),
      ).format();
      expect(verification, contains('category: verification'));
      expect(verification, contains('status: none'));
      expect(verification, contains('retryable: non_retryable'));
      expect(verification, isNot(contains('private.example.com')));
      expect(verification, isNot(contains('Cloudflare')));

      final playback = FailureDiagnostic.fromPlaybackMessage(
        sourceName: '播放站',
        message: 'HTTP 404 loading $secretUrl with cookie=secret_cookie',
      ).format();
      expect(playback, contains('phase: player_playback'));
      expect(playback, contains('category: not_found'));
      expect(playback, contains('status: 404'));
      expect(playback, contains('retryable: non_retryable'));
      expect(playback, isNot(contains('private.example.com')));
      expect(playback, isNot(contains('secret_cookie')));

      final download = FailureDiagnostic.fromDownload(
        sourceName: '漫画站',
        sourceId: 'manga-1',
        errorMessage: 'HTTP 502 while fetching $secretUrl ($secretToken)',
      ).format();
      expect(download, contains('phase: download'));
      expect(download, contains('category: server'));
      expect(download, contains('status: 502'));
      expect(download, contains('retryable: retryable'));
      expect(download, isNot(contains('private.example.com')));
      expect(download, isNot(contains('super-secret')));
    });

    test('classifies TimeoutException, SocketException, FileSystemException, and out-of-range status', () {
      final timeout = FailureDiagnostic.fromError(
        phase: DiagnosticPhase.sourceSearch,
        sourceName: '慢站',
        error: TimeoutException('timed out at https://secret.test/x'),
      );
      expect(timeout.category, FailureDiagnosticCategory.timeout);
      expect(timeout.retryability, DiagnosticRetryability.retryable);
      expect(timeout.statusCode, isNull);

      final socket = FailureDiagnostic.fromError(
        phase: DiagnosticPhase.playerCatalog,
        sourceName: '断网站',
        error: const SocketException('Connection refused to 10.0.0.1'),
      );
      expect(socket.category, FailureDiagnosticCategory.network);
      expect(socket.retryability, DiagnosticRetryability.retryable);

      final storage = FailureDiagnostic.fromError(
        phase: DiagnosticPhase.download,
        sourceName: '本地',
        error: const FileSystemException('Disk full', '/data/secret/path'),
      );
      expect(storage.category, FailureDiagnosticCategory.storage);
      expect(storage.retryability, DiagnosticRetryability.nonRetryable);
      expect(storage.format(), isNot(contains('/data/secret')));

      final badStatus = FailureDiagnostic(
        phase: DiagnosticPhase.download,
        sourceName: '测试',
        category: FailureDiagnosticCategory.unknown,
        statusCode: 999,
        retryability: DiagnosticRetryability.nonRetryable,
      );
      expect(badStatus.statusCode, isNull);
      expect(badStatus.format(), contains('status: none'));
    });
  });

  group('UI diagnostic copy actions', () {
    String? copiedText;

    setUp(() {
      copiedText = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('SearchPage copies sanitized structured diagnostic without secrets', (
      tester,
    ) async {
      final db = openTestDatabase();
      final source = _FailingSearchSource(
        id: 'search-broken',
        name: '公开漫画源',
        type: MediaType.manga,
        error: const SourceException(
          sourceId: 'search-broken',
          type: SourceErrorType.network,
          statusCode: 503,
          message: 'Failed https://user:secret@hidden.host/q?token=abc123',
        ),
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(memoryPreferences()),
          sourcesProvider.overrideWith(
            () => _StubSources(
              SourceRegistrySnapshot(
                entries: [
                  SourceEntry(
                    descriptor: source.descriptor,
                    source: source,
                    enabled: true,
                  ),
                ],
                failures: const [],
              ),
            ),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: SearchPage(type: MediaType.manga, initialQuery: '海贼王'),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }

      await tester.tap(find.text('复制诊断'));
      await tester.pump();

      expect(copiedText, isNotNull);
      expect(copiedText, contains('phase: source_search'));
      expect(copiedText, contains('source: 公开漫画源'));
      expect(copiedText, contains('category: server'));
      expect(copiedText, contains('status: 503'));
      expect(copiedText, contains('retryable: retryable'));
      expect(copiedText, isNot(contains('hidden.host')));
      expect(copiedText, isNot(contains('secret')));
      expect(copiedText, isNot(contains('abc123')));
    });

    testWidgets('DownloadsPage error details copies structured diagnostic without secrets', (
      tester,
    ) async {
      final entry = DownloadEntry(
        row: DownloadRow(
          id: 1,
          sourceId: 'manga-src',
          remoteId: 'w1',
          chapterSourceId: 'manga-src',
          chapterRemoteId: 'c1',
          status: DownloadStatus.failed.value,
          progress: 0.2,
          queuePosition: 0,
          retryCount: 1,
          retryAt: null,
          receivedBytes: 100,
          totalBytes: 1000,
          completedPages: 1,
          totalPages: 10,
          speedBytesPerSecond: 0,
          preferredHeight: null,
          videoHeight: null,
          path: null,
          errorMessage:
              'HTTP 429 at https://user:pw@cdn.secret.test/p.jpg?token=tok999',
          createdAt: DateTime(2026),
          finishedAt: null,
        ),
        chapterTitle: '第1话',
        volumeTitle: null,
        itemTitle: '测试漫画',
        type: MediaType.manga,
      );
      final group = DownloadGroup(
        sourceId: 'manga-src',
        remoteId: 'w1',
        title: '测试漫画',
        type: MediaType.manga,
        entries: [entry],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            downloadsProvider.overrideWith(_StubDownloadQueue.new),
            downloadGroupsProvider.overrideWith((_) => Stream.value([group])),
            downloadWifiOnlyProvider.overrideWithValue(false),
            downloadNotificationVisibilityProvider.overrideWith(
              (_) => Stream<bool?>.value(true),
            ),
          ],
          child: const MaterialApp(home: DownloadsPage(type: MediaType.manga)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('download-group-header')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('查看下载错误与详情'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('复制诊断'));
      await tester.pump();

      expect(copiedText, isNotNull);
      expect(copiedText, contains('phase: download'));
      expect(copiedText, contains('source: unknown'));
      expect(copiedText, contains('category: rate_limited'));
      expect(copiedText, contains('status: 429'));
      expect(copiedText, contains('retryable: retryable'));
      expect(copiedText, isNot(contains('cdn.secret.test')));
      expect(copiedText, isNot(contains('tok999')));
      expect(copiedText, isNot(contains('pw')));
    });

    testWidgets('AnimeSourceSheet copies structured diagnostic for failed source search', (
      tester,
    ) async {
      final db = openTestDatabase();
      final source = _FailingSearchSource(
        id: 'kazumi:broken',
        name: '番剧站A',
        type: MediaType.anime,
        error: const SourceException(
          sourceId: 'kazumi:broken',
          type: SourceErrorType.timeout,
          message: 'Timeout https://token@anime.secret.test/s?key=999',
        ),
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sourcesProvider.overrideWith(
            () => _StubSources(
              SourceRegistrySnapshot(
                entries: [
                  SourceEntry(
                    descriptor: source.descriptor,
                    source: source,
                    enabled: true,
                  ),
                ],
                failures: const [],
              ),
            ),
          ),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: AnimeSourceSheet(
                item: MediaItem(
                  sourceId: 'bangumi-anime',
                  remoteId: '1',
                  type: MediaType.anime,
                  title: '测试番剧',
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }

      await tester.tap(find.text('番剧站A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('复制诊断'));
      await tester.pump();

      expect(copiedText, isNotNull);
      expect(copiedText, contains('phase: source_search'));
      expect(copiedText, contains('source: 番剧站A'));
      expect(copiedText, contains('category: timeout'));
      expect(copiedText, contains('status: none'));
      expect(copiedText, contains('retryable: retryable'));
      expect(copiedText, isNot(contains('anime.secret.test')));
      expect(copiedText, isNot(contains('key=999')));
    });

    testWidgets('PlayerPage error overlay copies structured diagnostic without secrets', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        (_) async => 0,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final db = openTestDatabase();
      final prefs = memoryPreferences();
      await const PlayerSettings(autoPip: false).save(prefs);
      final source = _FailingSearchSource(
        id: 'kazumi:stream',
        name: '番剧播放站',
        type: MediaType.anime,
        error: const SourceException(
          sourceId: 'kazumi:stream',
          type: SourceErrorType.auth,
          statusCode: 403,
          message:
              'Forbidden https://user:pw@stream.secret.test/ep1.m3u8?token=sec',
        ),
      );
      final entry = SourceEntry(
        descriptor: source.descriptor,
        source: source,
        enabled: true,
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          secureStoreProvider.overrideWithValue(MemorySecureStore()),
          sourcesProvider.overrideWith(
            () => _StubSources(
              SourceRegistrySnapshot(entries: [entry], failures: const []),
            ),
          ),
        ],
      );

      const item = MediaItem(
        sourceId: 'kazumi:stream',
        remoteId: 'a1',
        type: MediaType.anime,
        title: '测试番剧',
      );
      const chapter = Chapter(
        sourceId: 'kazumi:stream',
        remoteId: 'ep1',
        title: '第1集',
      );

      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: PlayerPage(
                args: PlayerArgs(
                  item: item,
                  chapters: const [chapter],
                  initialIndex: 0,
                  catalogSource: entry,
                ),
              ),
            ),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }

        expect(find.text('重新加载').hitTestable(), findsOneWidget);
        expect(find.byType(BackButton).hitTestable(), findsOneWidget);
        final copyAction = find.text('复制诊断').hitTestable();
        expect(copyAction, findsOneWidget);
        await tester.tap(copyAction);
        await tester.pump();

        expect(copiedText, isNotNull);
        expect(copiedText, contains('phase: player_resolve'));
        expect(copiedText, contains('source: 番剧播放站'));
        expect(copiedText, contains('category: auth'));
        expect(copiedText, contains('status: 403'));
        expect(copiedText, contains('retryable: non_retryable'));
        expect(copiedText, isNot(contains('stream.secret.test')));
        expect(copiedText, isNot(contains('Forbidden')));
        expect(copiedText, isNot(contains('token=sec')));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
        await tester.runAsync(() async {
          container.dispose();
          await db.close();
        });
      }
    });
  });
}
