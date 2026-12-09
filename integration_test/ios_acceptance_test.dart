import '../test/completion_routes_webdav_test.dart' as route_sync;
import '../test/history_resume_test.dart' as history_resume;
import '../test/ios_plugin_library_test.dart' as ios_plugins;
import '../test/manga_updates_page_test.dart' as manga_updates;
import '../test/novel_illustration_retry_test.dart' as illustration_retry;
import '../test/profile_page_test.dart' as profile_routes;
import '../test/search_isolation_test.dart' as search_parity;
import '../test/tag_rule_update_test.dart' as tag_rule_updates;
import '../test/tag_search_route_test.dart' as tag_routes;
import '../test/webdav_library_sync_ui_test.dart' as webdav_ui;
import 'fixtures/ios_test_binding.dart';
import 'ios_anime_metadata_search_test.dart' as anime_search;
import 'ios_chinese_rules_test.dart' as chinese_rules;
import 'ios_ech_http_test.dart' as native_http;
import 'ios_js_runtime_test.dart' as javascript;
import 'ios_mainline_sync_test.dart' as mainline_sync;
import 'ios_manga_zoom_night_live_test.dart' as manga_zoom;
import 'ios_offline_video_test.dart' as offline_video;
import 'ios_reader_ports_test.dart' as reader_ports;
import 'ios_reader_state_test.dart' as reader_state;
import 'ios_source_recovery_test.dart' as source_recovery;
import 'ios_storage_live_test.dart' as storage;
import 'ios_update_live_test.dart' as update_native;
import 'ios_video_live_test.dart' as video;
import 'novel_layout_live_test.dart' as novel_layout;

/// One simulator launch, all existing real-runtime scenarios. Keep individual
/// entrypoints runnable for focused diagnosis without rebuilding three apps in CI.
void main() {
  native_http.main();
  javascript.main();
  chinese_rules.main();
  reader_ports.main();
  source_recovery.main();
  anime_search.main();
  mainline_sync.main();
  reader_state.main();
  manga_zoom.main();
  manga_updates.main();
  novel_layout.main();
  ios_plugins.main();
  profile_routes.main();
  history_resume.main();
  route_sync.main();
  webdav_ui.main();
  storage.main();
  video.main();
  offline_video.main();
  search_parity.main(capture: captureIosDeviceEvidence);
  illustration_retry.main(capture: captureIosDeviceEvidence);
  tag_routes.main(capture: captureIosDeviceEvidence);
  update_native.main();
  tag_rule_updates.main();
}
