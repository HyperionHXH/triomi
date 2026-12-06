import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triomi/core/models/chapter.dart';
import 'package:triomi/core/models/media_item.dart';
import 'package:triomi/core/models/media_type.dart';
import 'package:triomi/core/models/video_resolve_cancellation.dart';
import 'package:triomi/features/detail/chapter_download_picker.dart';

void main() {
  Future<void> openPicker(
    WidgetTester tester, {
    required MediaType type,
    required List<Chapter> chapters,
    required ValueChanged<Set<String>?> onResult,
    bool supportsContent = true,
    bool enlargedPhone = false,
    String? initialPlaybackList,
    Future<Set<int>> Function(Chapter, VideoResolveCancellation)? probeQuality,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(enlargedPhone ? 2 : 1),
            viewInsets: enlargedPhone
                ? const EdgeInsets.only(bottom: 180)
                : EdgeInsets.zero,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => onResult(
                (await showChapterDownloadPicker(
                  context,
                  item: MediaItem(
                    sourceId: 'site',
                    remoteId: 'book',
                    type: type,
                    title: 'Book',
                  ),
                  chapters: chapters,
                  supportsContent: supportsContent,
                  initialPlaybackList: initialPlaybackList,
                  probeQuality: probeQuality,
                ))?.ids,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'late quality results cannot overwrite a newer episode selection',
    (tester) async {
      final late = Completer<Set<int>>();
      late VideoResolveCancellation obsolete;
      await openPicker(
        tester,
        type: MediaType.anime,
        chapters: const [
          Chapter(sourceId: 'site', remoteId: 'one', title: 'One'),
          Chapter(sourceId: 'site', remoteId: 'two', title: 'Two'),
        ],
        onResult: (_) {},
        probeQuality: (chapter, owner) async {
          if (chapter.remoteId == 'one') {
            obsolete = owner;
            return late.future;
          }
          return {720, 480};
        },
      );
      final first = find.byKey(const ValueKey('download-chapter:0'));
      await tester.tap(first);
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(first);
      expect(obsolete.isCancelled, isTrue);
      await tester.tap(find.byKey(const ValueKey('download-chapter:1')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      late.complete({1080, 360});
      await tester.pumpAndSettle();
      final options = find.byKey(const ValueKey('detail-download-quality'));
      await tester.tap(options);
      await tester.pumpAndSettle();
      expect(find.text('720p').hitTestable(), findsOneWidget);
      expect(find.text('1080p').hitTestable(), findsNothing);
    },
  );

  for (final type in MediaType.values) {
    testWidgets(
      '$type starts empty, rejects locked and returns only chosen identity',
      (tester) async {
        Set<String>? result;
        await openPicker(
          tester,
          type: type,
          chapters: const [
            Chapter(sourceId: 'site', remoteId: 'one', title: 'One'),
            Chapter(sourceId: 'site', remoteId: 'two', title: 'Two'),
            Chapter(
              sourceId: 'site',
              remoteId: 'locked',
              title: 'Locked',
              locked: true,
            ),
          ],
          onResult: (value) => result = value,
        );
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const ValueKey('download-chapter:2')),
              )
              .onChanged,
          isNull,
        );
        await tester.tap(find.byKey(const ValueKey('download-chapter:1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(result, {'two'});
      },
    );
  }

  testWidgets('cancel never produces a default full-directory selection', (
    tester,
  ) async {
    var returned = false;
    Set<String>? result = {'must-be-replaced'};
    await openPicker(
      tester,
      type: MediaType.novel,
      chapters: const [
        Chapter(sourceId: 'site', remoteId: 'one', title: 'One'),
      ],
      onResult: (value) {
        returned = true;
        result = value;
      },
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
  });

  testWidgets(
    'anime playlist switch clears selection and duplicate episode titles do not mix',
    (tester) async {
      Set<String>? result;
      await openPicker(
        tester,
        type: MediaType.anime,
        chapters: const [
          Chapter(
            sourceId: 'site',
            remoteId: 'a:1',
            title: 'Episode 1',
            volumeTitle: 'List A',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'b:1',
            title: 'Episode 1',
            volumeTitle: 'List B',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'b:2',
            title: 'Episode 2',
            volumeTitle: 'List B',
            locked: true,
          ),
        ],
        onResult: (value) => result = value,
      );
      await tester.tap(find.byKey(const ValueKey('download-chapter:0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('List B · 2集').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text('全选当前列表'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(result, {'b:1'});
    },
  );

  for (final type in [MediaType.manga, MediaType.novel]) {
    testWidgets('$type supports cross-volume subset and explicit clear', (
      tester,
    ) async {
      Set<String>? result;
      await openPicker(
        tester,
        type: type,
        chapters: const [
          Chapter(
            sourceId: 'site',
            remoteId: 'a:1',
            title: 'A1',
            volumeTitle: 'Volume A',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'b:1',
            title: 'B1',
            volumeTitle: 'Volume B',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'b:2',
            title: 'B2',
            volumeTitle: 'Volume B',
          ),
        ],
        onResult: (value) => result = value,
      );
      await tester.tap(find.text('全选当前卷'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('清空选择'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('download-chapter:0')));
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volume B · 2章').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('download-chapter:2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(result, {'a:1', 'b:2'});
    });
  }

  testWidgets(
    'ambiguous, foreign, empty and unavailable identities cannot be selected',
    (tester) async {
      await openPicker(
        tester,
        type: MediaType.anime,
        chapters: const [
          Chapter(
            sourceId: 'site',
            remoteId: 'same',
            title: 'A',
            volumeTitle: 'List A',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'same',
            title: 'B',
            volumeTitle: 'List B',
          ),
          Chapter(
            sourceId: 'other',
            remoteId: 'foreign',
            title: 'Foreign',
            volumeTitle: 'List A',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: '',
            title: 'Empty',
            volumeTitle: 'List A',
          ),
        ],
        onResult: (_) {},
      );
      for (final tile in tester.widgetList<CheckboxListTile>(
        find.byType(CheckboxListTile),
      )) {
        expect(tile.onChanged, isNull);
      }
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await openPicker(
        tester,
        type: MediaType.novel,
        supportsContent: false,
        chapters: const [
          Chapter(sourceId: 'site', remoteId: 'one', title: 'One'),
        ],
        onResult: (_) {},
      );
      expect(
        tester
            .widget<CheckboxListTile>(find.byType(CheckboxListTile))
            .onChanged,
        isNull,
      );
    },
  );

  testWidgets('large catalog stays lazy on a 200 percent phone with keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await openPicker(
      tester,
      type: MediaType.novel,
      enlargedPhone: true,
      chapters: [
        for (var index = 0; index < 5000; index++)
          Chapter(
            sourceId: 'site',
            remoteId: '$index',
            title: 'Chapter $index',
          ),
      ],
      onResult: (_) {},
    );
    expect(find.byType(CheckboxListTile).evaluate().length, lessThan(30));
    expect(find.text('Chapter 4999'), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a live picker source change clears an earlier selection', (
    tester,
  ) async {
    final identity = ValueNotifier('old');
    addTearDown(identity.dispose);
    final chapters = const [
      Chapter(sourceId: 'site', remoteId: 'one', title: 'One'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: identity,
            builder: (_, remoteId, _) => ChapterDownloadPicker(
              item: MediaItem(
                sourceId: 'site',
                remoteId: remoteId,
                type: MediaType.novel,
                title: 'Book',
              ),
              chapters: chapters,
              supportsContent: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    identity.value = 'new';
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets(
    'anime download picker starts on the requested playback list and can switch',
    (tester) async {
      Set<String>? result;
      await openPicker(
        tester,
        type: MediaType.anime,
        initialPlaybackList: 'List B',
        chapters: const [
          Chapter(
            sourceId: 'site',
            remoteId: 'a:1',
            title: 'Episode A1',
            volumeTitle: 'List A',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'a:2',
            title: 'Episode A2',
            volumeTitle: 'List A',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'b:1',
            title: 'Episode B1',
            volumeTitle: 'List B',
          ),
          Chapter(
            sourceId: 'site',
            remoteId: 'b:2',
            title: 'Episode B2',
            volumeTitle: 'List B',
            locked: true,
          ),
        ],
        onResult: (value) => result = value,
      );
      expect(find.text('List B · 2集'), findsOneWidget);
      expect(find.byKey(const ValueKey('download-chapter:0')), findsNothing);
      expect(find.byKey(const ValueKey('download-chapter:2')), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('download-chapter:3')),
            )
            .onChanged,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('download-chapter:2')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('List A · 2集').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('download-chapter:1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(result, {'a:2'});
    },
  );

  testWidgets('unknown initial playback list falls back to the first road', (
    tester,
  ) async {
    Set<String>? result;
    await openPicker(
      tester,
      type: MediaType.anime,
      initialPlaybackList: ' Missing ',
      chapters: const [
        Chapter(
          sourceId: 'site',
          remoteId: 'a:1',
          title: 'Episode A1',
          volumeTitle: 'List A',
        ),
        Chapter(
          sourceId: 'site',
          remoteId: 'b:1',
          title: 'Episode B1',
          volumeTitle: 'List B',
        ),
      ],
      onResult: (value) => result = value,
    );
    expect(find.text('List A · 1集'), findsOneWidget);
    expect(find.byKey(const ValueKey('download-chapter:0')), findsOneWidget);
    expect(find.byKey(const ValueKey('download-chapter:1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('download-chapter:0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(result, {'a:1'});
  });
}
