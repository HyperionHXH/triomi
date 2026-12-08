import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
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
import 'package:triomi/core/source/source_api.dart';
import 'package:triomi/core/source/source_registry.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/library/data/manga_smart_update_policy.dart';
import 'package:triomi/features/library/data/manga_update_service.dart';
import 'package:triomi/features/library/manga_updates_page.dart';

import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

class _StubDetailSource extends DetailProvider {
  _StubDetailSource(this.id, this.onChapters);
  final String id;
  final Future<List<Chapter>> Function(MediaItem item) onChapters;

  @override
  SourceDescriptor get descriptor => SourceDescriptor(
    id: id,
    name: 'Test Manga Source',
    type: MediaType.manga,
    kind: SourceKind.plugin,
  );

  @override
  bool get isReady => true;

  @override
  Future<MediaItem> detail(MediaItem item) async => item;

  @override
  Future<List<Chapter>> chapters(MediaItem item) => onChapters(item);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MangaSmartUpdatePolicy', () {
    final now = DateTime.utc(2026, 6, 15, 12, 0);

    test('skips works with unread chapters even if never checked or stale', () {
      final neverChecked = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 2,
        checkedAt: null,
        now: now,
      );
      expect(neverChecked.shouldCheck, isFalse);
      expect(neverChecked.skipReason, MangaSmartSkipReason.hasUnread);

      final stale = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 1,
        checkedAt: now.subtract(const Duration(days: 30)),
        now: now,
      );
      expect(stale.shouldCheck, isFalse);
      expect(stale.skipReason, MangaSmartSkipReason.hasUnread);
    });

    test('checks never-checked and failed works when caught up', () {
      final neverChecked = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: null,
        now: now,
      );
      expect(neverChecked.shouldCheck, isTrue);
      expect(neverChecked.skipReason, isNull);

      final failed = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: now.subtract(const Duration(hours: 1)),
        lastStatus: 'failed',
        now: now,
      );
      expect(failed.shouldCheck, isTrue);
    });

    test('uses 12h interval for recently active works and 72h for quiet works', () {
      final activeTooSoon = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: now.subtract(const Duration(hours: 11, minutes: 59)),
        lastNewChapterAt: now.subtract(const Duration(days: 3)),
        now: now,
      );
      expect(activeTooSoon.shouldCheck, isFalse);
      expect(activeTooSoon.skipReason, MangaSmartSkipReason.checkedRecently);
      expect(activeTooSoon.interval, MangaSmartUpdatePolicy.activeInterval);

      final activeDue = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: now.subtract(const Duration(hours: 12)),
        lastNewChapterAt: now.subtract(const Duration(days: 3)),
        now: now,
      );
      expect(activeDue.shouldCheck, isTrue);

      final quietTooSoon = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: now.subtract(const Duration(hours: 48)),
        lastNewChapterAt: now.subtract(const Duration(days: 20)),
        now: now,
      );
      expect(quietTooSoon.shouldCheck, isFalse);
      expect(quietTooSoon.skipReason, MangaSmartSkipReason.checkedRecently);
      expect(quietTooSoon.interval, MangaSmartUpdatePolicy.quietInterval);

      final quietDue = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: now.subtract(const Duration(hours: 72)),
        lastNewChapterAt: now.subtract(const Duration(days: 20)),
        now: now,
      );
      expect(quietDue.shouldCheck, isTrue);
    });

    test('handles backward clock skew safely without freezing updates', () {
      final futureCheck = MangaSmartUpdatePolicy.evaluate(
        unreadCount: 0,
        checkedAt: now.add(const Duration(days: 5)),
        now: now,
      );
      expect(futureCheck.shouldCheck, isTrue);
    });
  });

  group('MangaUpdateService smart enqueue hook', () {
    late AppDatabase db;
    late LibraryRepository library;
    late List<MangaUpdateService> services;

    setUp(() {
      db = openTestDatabase();
      library = LibraryRepository(db);
      services = [];
    });

    tearDown(() async {
      for (final service in services) {
        await service.dispose();
      }
      await db.close();
    });

    Future<void> seedWork(
      String remoteId, {
      int unread = 0,
      DateTime? checkedAt,
      int added = 0,
      String status = 'success',
      DateTime? discoveredAt,
    }) async {
      await library.addToLibrary(
        MediaItem(
          sourceId: 's',
          remoteId: remoteId,
          type: MediaType.manga,
          title: 'Title $remoteId',
        ),
      );
      await (db.update(db.libraryEntries)..where(
            (t) => t.sourceId.equals('s') & t.remoteId.equals(remoteId),
          ))
          .write(LibraryEntriesCompanion(unreadCount: Value(unread)));
      if (checkedAt != null || status != 'success') {
        await db
            .into(db.mangaUpdates)
            .insert(
              MangaUpdatesCompanion.insert(
                sourceId: 's',
                remoteId: remoteId,
                status: Value(status),
                added: Value(added),
                checkedAt: Value(checkedAt),
              ),
            );
      }
      if (discoveredAt != null) {
        await db
            .into(db.mangaUpdateChapters)
            .insert(
              MangaUpdateChaptersCompanion.insert(
                sourceId: 's',
                remoteId: remoteId,
                chapterId: '$remoteId-ch1',
                discoveredAt: discoveredAt,
              ),
            );
      }
    }

    MangaUpdateService makeService({
      required MangaUpdateOptions options,
      List<SourceEntry> entries = const [],
    }) {
      final service = MangaUpdateService(
        db: db,
        snapshot: () async =>
            SourceRegistrySnapshot(entries: entries, failures: const []),
        options: options,
        constraintsAllow: () async => true,
      );
      services.add(service);
      return service;
    }

    test('options default smartUpdate=false and round-trip via Preferences', () async {
      final prefs = memoryPreferences();
      expect(MangaUpdateOptions.load(prefs).smartUpdate, isFalse);

      const enabled = MangaUpdateOptions(smartUpdate: true);
      await prefs.set('manga.updates.options', enabled.toJson());
      expect(MangaUpdateOptions.load(prefs).smartUpdate, isTrue);
    });

    test('background smart enqueue skips ineligible works while manual refresh always enqueues all', () async {
      final now = DateTime.utc(2026, 6, 15, 12, 0);
      await seedWork('unread', unread: 3);
      await seedWork(
        'quiet-recent',
        unread: 0,
        checkedAt: now.subtract(const Duration(hours: 24)),
      );
      await seedWork(
        'active-due',
        unread: 0,
        checkedAt: now.subtract(const Duration(hours: 13)),
        discoveredAt: now.subtract(const Duration(days: 2)),
      );
      await seedWork('never-checked', unread: 0);

      final smartService = makeService(
        options: const MangaUpdateOptions(smartUpdate: true),
      );
      await smartService.enqueue(preservePending: true, now: now);

      final afterBg = await db.select(db.mangaUpdates).get();
      final queuedBg = afterBg
          .where((row) => row.status == 'queued')
          .map((row) => row.remoteId)
          .toSet();
      expect(queuedBg, {'active-due', 'never-checked'});
      expect(
        afterBg.where((row) => row.remoteId == 'unread'),
        isEmpty,
        reason: 'Smart-skipped works are not written as failed or queued',
      );

      // Manual refresh always enqueues every work regardless of smartUpdate.
      await smartService.enqueue(now: now);
      final afterManual = await db.select(db.mangaUpdates).get();
      final queuedManual = afterManual
          .where((row) => row.status == 'queued')
          .map((row) => row.remoteId)
          .toSet();
      expect(
        queuedManual,
        {'unread', 'quiet-recent', 'active-due', 'never-checked'},
      );
    });

    test('explicit itemKeys and onlyFailed bypass smart skip, and smartUpdate=false keeps legacy behavior', () async {
      final now = DateTime.utc(2026, 6, 15, 12, 0);
      await seedWork('unread', unread: 2, status: 'failed');
      await seedWork(
        'quiet-recent',
        unread: 0,
        checkedAt: now.subtract(const Duration(hours: 6)),
      );

      final smartService = makeService(
        options: const MangaUpdateOptions(smartUpdate: true),
      );
      await smartService.enqueue(
        onlyFailed: true,
        applySmartPolicy: true,
        now: now,
      );
      expect(
        (await db.select(db.mangaUpdates).get())
            .where((row) => row.status == 'queued')
            .map((row) => row.remoteId),
        ['unread'],
      );

      await smartService.enqueue(
        itemKeys: {'s\u0000quiet-recent'},
        applySmartPolicy: true,
        now: now,
      );
      expect(
        (await db.select(db.mangaUpdates).get())
            .where((row) => row.status == 'queued')
            .map((row) => row.remoteId)
            .toSet(),
        {'unread', 'quiet-recent'},
      );

      // Reset statuses and verify smartUpdate: false enqueues all on preservePending.
      await (db.update(db.mangaUpdates))
          .write(const MangaUpdatesCompanion(status: Value('success')));
      final legacyService = makeService(
        options: const MangaUpdateOptions(smartUpdate: false),
      );
      await legacyService.enqueue(preservePending: true, now: now);
      expect(
        (await db.select(db.mangaUpdates).get())
            .where((row) => row.status == 'queued')
            .map((row) => row.remoteId)
            .toSet(),
        {'unread', 'quiet-recent'},
      );
    });
  });

  testWidgets(
    'MangaUpdatesPage shows smart-skip summary only when enabled and manual check still runs',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync('smart-manga-ui-');
      const paths = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(paths, (_) async => directory.path);
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(paths, null);
        await tester.runAsync(() => directory.delete(recursive: true));
      });

      final db = openTestDatabase();
      final prefs = memoryPreferences();
      final library = LibraryRepository(db);
      const item = MediaItem(
        sourceId: 'src-a',
        remoteId: 'm1',
        type: MediaType.manga,
        title: 'Smart Skipped Manga',
      );
      await library.addToLibrary(item);
      await library.saveChapters(
        itemSourceId: 'src-a',
        itemRemoteId: 'm1',
        chapters: const [
          Chapter(sourceId: 'src-a', remoteId: 'c1', title: 'Ch 1'),
        ],
      );
      await (db.update(db.libraryEntries)..where(
            (t) => t.sourceId.equals('src-a') & t.remoteId.equals('m1'),
          ))
          .write(const LibraryEntriesCompanion(unreadCount: Value(4)));

      var manualCalls = 0;
      final source = _StubDetailSource('src-a', (_) async {
        manualCalls++;
        return const [
          Chapter(sourceId: 'src-a', remoteId: 'c1', title: 'Ch 1'),
        ];
      });
      final service = MangaUpdateService(
        db: db,
        snapshot: () async => SourceRegistrySnapshot(
          entries: [
            SourceEntry(
              descriptor: source.descriptor,
              source: source,
              enabled: true,
            ),
          ],
          failures: const [],
        ),
        options: const MangaUpdateOptions(smartUpdate: true),
        constraintsAllow: () async => true,
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          preferencesProvider.overrideWithValue(prefs),
          mangaUpdateServiceProvider.overrideWithValue(service),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MangaUpdatesPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Default smartUpdate=false: no skip summary shown.
      expect(find.textContaining('后台跳过'), findsNothing);

      // Enable smartUpdate in preferences and rebuild.
      await prefs.set(
        'manga.updates.options',
        const MangaUpdateOptions(smartUpdate: true).toJson(),
      );
      container.invalidate(preferencesProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MangaUpdatesPage(key: ValueKey('on'))),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('后台跳过 1 部'), findsOneWidget);
      expect(find.textContaining('1 部有未读章节'), findsOneWidget);

      await tester.tap(find.text('后台跳过 1 部'));
      await tester.pumpAndSettle();
      expect(find.text('Smart Skipped Manga'), findsOneWidget);
      expect(find.textContaining('有未读章节'), findsWidgets);

      // Manual check from the sheet still runs the skipped work.
      await tester.tap(find.text('手动检查'));
      for (var i = 0; i < 30 && manualCalls == 0; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(manualCalls, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        container.dispose();
        await service.dispose();
        await db.close();
      });
    },
  );
}
