import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:triomi/features/anime/local_video_library.dart';

import 'fixtures/fake_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('triomi/platform');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  test('a folder keeps episode identities across refresh and removal leaves originals', () async {
    final base = await Directory.systemTemp.createTemp('triomi-local-video-');
    addTearDown(() => base.delete(recursive: true));
    final show = await Directory(p.join(base.path, '动画 A')).create();
    final season = await Directory(p.join(show.path, 'Season 2')).create();
    final media = <File>[
      for (final name in ['S02E10.mp4', 'S02E2.MP4', 'NaN.mov'])
        await File(p.join(season.path, name)).writeAsString('original: $name'),
    ];
    await File(p.join(season.path, '.hidden.mp4')).create();
    await File(p.join(season.path, 'notes.txt')).create();
    if (!Platform.isWindows) {
      await Link(p.join(season.path, 'linked.mp4')).create(media.first.path);
    }
    final preferences = memoryPreferences();
    final library = LocalVideoLibrary(preferences);
    String? selection = base.path;
    messenger.setMockMethodCallHandler(channel, (_) async => selection);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final chosen = (await library.selectDirectory())!.single;
    expect(chosen.item.title, '动画 A / Season 2');
    expect(chosen.chapters.map((chapter) => chapter.title), [
      'NaN',
      'S02E2',
      'S02E10',
    ]);
    expect(chosen.chapters.map((chapter) => chapter.number), [null, 2, 10]);
    final url = chosen.chapters[1].content!.playSources.single.url;
    expect(isLocalVideoUri(url), isTrue);
    expect(
      await File.fromUri(Uri.parse(url)).readAsString(),
      'original: S02E2.MP4',
    );
    expect(isLocalVideoUri('https://example.org/video.mp4'), isFalse);

    selection = null;
    expect(await library.selectDirectory(), isNull);
    final rescanned = (await LocalVideoLibrary(preferences)
        .find(chosen.item.remoteId))!;
    expect(
      rescanned.chapters.map((chapter) => chapter.remoteId),
      chosen.chapters.map((chapter) => chapter.remoteId),
    );

    selection = p.join(base.path, 'missing');
    await expectLater(
      library.selectDirectory(),
      throwsA(isA<FileSystemException>()),
    );
    expect((await library.scan()).single.item.remoteId, chosen.item.remoteId);
    await library.removeDirectory();
    expect(await library.scan(), isEmpty);
    for (final file in media) {
      expect(await file.readAsString(), 'original: ${p.basename(file.path)}');
    }
  });
}
