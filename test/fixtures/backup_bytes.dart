import 'dart:io';
import 'dart:typed_data';

import 'package:triomi/core/backup/backup_service.dart';

extension BackupFixtureBytes on BackupService {
  Future<({Uint8List bytes, BackupSummary summary})> exportFixtureBytes({
    bool includeCovers = true,
    bool includeOfflineContent = true,
  }) async {
    final directory = await Directory.systemTemp.createTemp('triomi-test-backup-');
    try {
      final export = await exportToFile(
        outputDirectory: directory,
        includeCovers: includeCovers,
        includeOfflineContent: includeOfflineContent,
      );
      return (bytes: await File(export.path).readAsBytes(), summary: export.summary);
    } finally {
      await directory.delete(recursive: true);
    }
  }
}
