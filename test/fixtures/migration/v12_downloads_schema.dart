import 'v11_downloads_schema.dart';

/// Download queue schema released from v12 through v16, before video quality.
const v12DownloadQueueColumns = [
  'queue_position INTEGER NOT NULL DEFAULT 0',
  'retry_count INTEGER NOT NULL DEFAULT 0',
  'retry_at INTEGER NULL',
  'received_bytes INTEGER NOT NULL DEFAULT 0',
  'total_bytes INTEGER NULL',
  'completed_pages INTEGER NOT NULL DEFAULT 0',
  'total_pages INTEGER NULL',
  'speed_bytes_per_second REAL NOT NULL DEFAULT 0.0',
];

Iterable<String> v12DownloadsCreateStatements() sync* {
  yield v11DownloadsCreateStatement;
  for (final column in v12DownloadQueueColumns) {
    yield 'ALTER TABLE downloads ADD COLUMN $column';
  }
}
