import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/backup/backup_location.dart';
import 'package:triomi/core/backup/backup_service.dart';
import 'package:triomi/core/backup/download_backup_files.dart';
import 'package:triomi/core/db/database_provider.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/storage/preferences.dart';
import 'package:triomi/core/storage/secure_store.dart';
import 'package:triomi/features/downloads/data/download_repository.dart';
import 'package:triomi/features/library/data/library_providers.dart';
import 'package:triomi/features/library/data/library_repository.dart';
import 'package:triomi/features/profile/data/sync_providers.dart';
import 'package:triomi/features/profile/webdav_page.dart';
import 'package:triomi/features/settings/onboarding_controller.dart';
import 'package:triomi/features/settings/onboarding_page.dart';

import 'fixtures/fake_http_client.dart';
import 'fixtures/fake_preferences.dart';
import 'fixtures/test_database.dart';

void main() {
  testWidgets('completion persists appearance and returns to the settings route', (tester) async {
    final preferences = memoryPreferences();
    await tester.pumpWidget(ProviderScope(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
      child: MaterialApp(home: Builder(builder: (context) => Scaffold(body: Center(child: FilledButton(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OnboardingPage())),
        child: const Text('Open setup'),
      ))))),
    ));
    await tester.tap(find.text('Open setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('完成设置'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsNothing);
    expect(preferences.get<String>(onboardingStateKey), 'complete');
    expect(find.text('Open setup'), findsOneWidget);
  });
  test('new installation remains eligible until completion, then never replays on restart', () async {
    final database = openTestDatabase();
    addTearDown(database.close);
    final preferences = memoryPreferences();
    await initializeOnboarding(preferences, database);
    final first = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    expect(first.read(onboardingProvider), isTrue);
    first.dispose();
    // An interrupted first run is still a first run; an update is not.
    await initializeOnboarding(preferences, database);
    final resumed = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    expect(resumed.read(onboardingProvider), isTrue);
    await resumed.read(onboardingProvider.notifier).complete();
    expect(resumed.read(onboardingProvider), isFalse);
    resumed.dispose();
    await initializeOnboarding(preferences, database);
    final restarted = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    expect(restarted.read(onboardingProvider), isFalse);
    restarted.dispose();
  });

  test('existing settings identify an upgrade and remain unchanged', () async {
    final database = openTestDatabase();
    addTearDown(database.close);
    final preferences = memoryPreferences();
    await preferences.set('appearance.accent', 'violet');
    await initializeOnboarding(preferences, database);
    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    expect(container.read(onboardingProvider), isFalse);
    expect(preferences.get<String>('appearance.accent'), 'violet');
  });

  test('existing business records suppress first-run setup even with an empty preference store', () async {
    final database = openTestDatabase();
    addTearDown(database.close);
    const manga = MediaItem(
      sourceId: 'test-source',
      remoteId: 'retained-work',
      type: MediaType.manga,
      title: 'Retained manga',
    );
    final library = LibraryRepository(database);
    await library.addToLibrary(manga);
    final preferences = memoryPreferences();
    await initializeOnboarding(preferences, database);
    final container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);
    expect(container.read(onboardingProvider), isFalse);
    expect(await library.isInLibrary(manga.sourceId, manga.remoteId), isTrue);
  });

  testWidgets('first-run backup step opens the existing WebDAV setup', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final preferences = memoryPreferences();
    await preferences.set(BackupLocationStore.key, r'C:\triomi-backups');
    await preferences.set(BackupLocationStore.labelKey, r'C:\triomi-backups');
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: OnboardingPage(firstRun: true)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('欢迎使用 Triomi'), findsOneWidget);
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('WebDAV 备份（可选）'), findsOneWidget);
    final setup = find.text('配置 WebDAV 备份');
    await tester.ensureVisible(setup);
    await tester.pumpAndSettle();
    await tester.tap(setup);
    await tester.pumpAndSettle();
    expect(find.byType(WebDavSyncPage), findsOneWidget);
    expect(find.text('服务器地址'), findsOneWidget);
  });

  testWidgets(
    'first-run restore brings back offline pages and refreshes the open library',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('triomi-first-restore-'),
      ))!;
      addTearDown(() => root.delete(recursive: true));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const paths = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(paths, (_) async => root.path);
      addTearDown(() => messenger.setMockMethodCallHandler(paths, null));
      const item = MediaItem(
        sourceId: 'fixture',
        remoteId: 'book',
        type: MediaType.manga,
        title: '离线漫画',
      );
      const chapter = Chapter(
        sourceId: 'fixture',
        remoteId: 'c1',
        title: '第一话',
        number: 1,
      );
      const libraryKey = (sourceId: 'fixture', remoteId: 'book');
      final image = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j2ioAAAAASUVORK5CYII=',
      );
      final http = FakeHttpClient(
        (_) async => throw StateError('Backup must work offline'),
      );
      final backup = (await tester.runAsync(() async {
        final source = openTestDatabase();
        try {
          final library = LibraryRepository(source);
          await library.addToLibrary(item);
          await library.saveChapters(
            itemSourceId: item.sourceId,
            itemRemoteId: item.remoteId,
            chapters: [chapter],
          );
          await library.recordHistory(
            sourceId: item.sourceId,
            remoteId: item.remoteId,
            chapter: chapter,
            position: 1,
          );
          final sourceFiles = Directory('${root.path}/old/downloads');
          final images = await Directory('${sourceFiles.path}/chapter')
              .create(recursive: true);
          await File('${images.path}/0001.png').writeAsBytes(image);
          await DownloadManifest.write(
            directory: images.path,
            files: ['0001.png'],
            title: chapter.title,
          );
          final downloads = DownloadRepository(source);
          final id = await downloads.enqueue(
            sourceId: item.sourceId,
            remoteId: item.remoteId,
            chapter: chapter,
          );
          await downloads.markDone(id, path: images.path);
          final settings = memoryPreferences();
          await settings.set('appearance.themeMode', 'dark');
          return (await BackupService(
                database: source,
                preferences: settings,
                http: http,
                downloadFiles: DownloadBackupFiles(sourceFiles),
              ).exportPortableBackup(
                location: BackupLocation('${root.path}/external', '外部目录'),
                includeApkPackages: false,
              ))
              .path;
        } finally {
          await source.close();
        }
      }))!;
      messenger.setMockMethodCallHandler(backupDocumentsChannel, (call) async {
        expect(call.method, 'pickBackup');
        return {'path': backup, 'uri': backup};
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(backupDocumentsChannel, null),
      );
      final target = openTestDatabase();
      addTearDown(target.close);
      final settings = memoryPreferences();
      await tester.runAsync(() => initializeOnboarding(settings, target));
      final installed = BackupService(
        database: target,
        preferences: settings,
        http: http,
        downloadFiles: DownloadBackupFiles(
          Directory('${root.path}/new/downloads'),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(target),
          preferencesProvider.overrideWithValue(settings),
          backupServiceProvider.overrideWithValue(installed),
        ],
      );
      final favourite = container.listen(
        inLibraryProvider(libraryKey),
        (_, _) {},
      );
      addTearDown(() {
        favourite.close();
        container.dispose();
      });
      expect(
        await tester.runAsync(
          () => container.read(inLibraryProvider(libraryKey).future),
        ),
        isFalse,
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: OnboardingPage(firstRun: true)),
        ),
      );
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('恢复本地备份'));
      await tester.pumpAndSettle();
      final pick = find.text('选择备份 ZIP 恢复');
      await tester.scrollUntilVisible(
        pick,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(pick);
      await tester.pumpAndSettle();
      await tester.tap(pick);

      Future<void> pumpUntil(Finder target) async {
        for (var i = 0; i < 150; i++) {
          await tester.pump(const Duration(milliseconds: 20));
          if (target.evaluate().isNotEmpty) return;
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
        }
        expect(target, findsOneWidget);
      }

      final merge = find.text('确认合并当前备份');
      await pumpUntil(merge);
      await tester.pumpAndSettle();
      await tester.tap(merge);
      final keep = find.text('保留备份');
      await pumpUntil(keep);
      await tester.pumpAndSettle();
      await tester.tap(keep);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('上一步'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '深色'))
            .selected,
        isTrue,
      );
      await tester.runAsync(() async {
        expect(
          await container.read(inLibraryProvider(libraryKey).future),
          isTrue,
        );
        final restored = await DownloadRepository(target)
            .localImageDir(item.sourceId, chapter.remoteId);
        expect(restored, isNotNull);
        expect(await File('$restored/0001.png').readAsBytes(), image);
        expect(
          (await LibraryRepository(
            target,
          ).lastReadOf(item.sourceId, item.remoteId))?.position,
          1,
        );
        expect(await File(backup).exists(), isTrue);
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
