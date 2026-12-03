"""Offline contract tests for the USB acceptance runner; no device is used."""
import json
from pathlib import Path
import plistlib
import stat
import tempfile
import unittest
import zipfile

import run_ios_usb_acceptance as usb

SOURCE = '0123456789abcdef0123456789abcdef01234567'
UDID = '0123456789abcdef0123456789abcdef01234567'


def write_ipa(path, *, package=usb.ACCEPTANCE_BUNDLE,
              version='0.18.11', build='216'):
    with zipfile.ZipFile(path, 'w') as archive:
        archive.writestr(usb.APP_INFO_PATH, plistlib.dumps({
            'CFBundleIdentifier': package,
            'CFBundleShortVersionString': version,
            'CFBundleVersion': build,
        }))
        archive.writestr('Payload/Runner.app/Runner', b'not a real binary')


class ArtifactVerificationTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.artifacts = Path(temporary.name) / 'artifact'
        self.artifacts.mkdir()
        self.ipa = self.artifacts / usb.IPA_NAME

    def write_metadata(self, metadata):
        (self.artifacts / usb.METADATA_NAME).write_text(
            json.dumps(metadata), encoding='utf-8')

    def add_archive_entry(self, name, data=b'entry', mode=None):
        info = zipfile.ZipInfo(name)
        if mode is not None:
            info.external_attr = mode << 16
        with zipfile.ZipFile(self.ipa, 'a') as archive:
            archive.writestr(info, data)
        metadata = json.loads(
            (self.artifacts / usb.METADATA_NAME).read_text(encoding='utf-8'))
        metadata['sha256'] = usb.sha256_file(self.ipa)
        metadata['bytes'] = self.ipa.stat().st_size
        self.write_metadata(metadata)

    def write_artifact(self, *, archive_package=usb.ACCEPTANCE_BUNDLE,
                       metadata_package=None, version='0.18.11', build='216',
                       archive_version=None, archive_build=None, **overrides):
        write_ipa(self.ipa, package=archive_package,
                  version=archive_version or version,
                  build=archive_build or build)
        metadata = {
            'sha': SOURCE,
            'sha256': usb.sha256_file(self.ipa),
            'bytes': self.ipa.stat().st_size,
            'version': version,
            'build': build,
            'packageName': metadata_package or archive_package,
        }
        metadata.update(overrides)
        self.write_metadata(metadata)
        return metadata

    def test_matching_acceptance_artifact_is_verified(self):
        self.write_artifact()
        verified = usb.verify_acceptance_artifact(self.artifacts, SOURCE.upper())
        self.assertEqual(verified['sha'], SOURCE)
        self.assertEqual(verified['packageName'], usb.ACCEPTANCE_BUNDLE)
        self.assertEqual(verified['version'], '0.18.11')
        self.assertEqual(verified['build'], '216')
        self.assertTrue(Path(verified['ipa']).is_file())

    def test_production_identity_is_rejected(self):
        self.write_artifact(archive_package=usb.PRODUCTION_BUNDLE)
        with self.assertRaisesRegex(ValueError, 'isolated acceptance identity'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_metadata_and_archive_identities_must_match(self):
        self.write_artifact(archive_package=usb.PRODUCTION_BUNDLE,
                            metadata_package=usb.ACCEPTANCE_BUNDLE)
        with self.assertRaisesRegex(ValueError, 'CFBundleIdentifier'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_wrong_sha256_is_rejected(self):
        self.write_artifact(sha256='0' * 64)
        with self.assertRaisesRegex(ValueError, 'SHA-256'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_wrong_size_is_rejected(self):
        self.write_artifact(bytes=1)
        with self.assertRaisesRegex(ValueError, 'size'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_wrong_source_commit_is_rejected(self):
        self.write_artifact()
        with self.assertRaisesRegex(ValueError, '--source'):
            usb.verify_acceptance_artifact(self.artifacts, 'f' * 40)

    def test_archive_version_must_match_metadata(self):
        self.write_artifact(archive_version='9.9.9')
        with self.assertRaisesRegex(ValueError, 'CFBundleShortVersionString'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_archive_build_must_match_metadata(self):
        self.write_artifact(archive_build='999')
        with self.assertRaisesRegex(ValueError, 'CFBundleVersion'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_metadata_build_must_be_a_string(self):
        self.write_artifact(build=216)
        with self.assertRaisesRegex(ValueError, 'build must be a numeric string'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_missing_metadata_field_is_rejected(self):
        metadata = self.write_artifact()
        metadata.pop('build')
        self.write_metadata(metadata)
        with self.assertRaisesRegex(ValueError, 'missing build'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_malformed_archive_is_rejected(self):
        metadata = self.write_artifact()
        self.ipa.write_bytes(b'not a zip')
        metadata['sha256'] = usb.sha256_file(self.ipa)
        metadata['bytes'] = self.ipa.stat().st_size
        self.write_metadata(metadata)
        with self.assertRaisesRegex(ValueError, 'Invalid IPA'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_archive_entry_outside_runner_app_is_rejected(self):
        self.write_artifact()
        self.add_archive_entry('Payload/Other.app/Info.plist')
        with self.assertRaisesRegex(ValueError, 'outside Payload/Runner.app'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_archive_backslash_alias_is_rejected(self):
        metadata = self.write_artifact()
        self.add_archive_entry('Payload/Runner.app/file-alias')
        # zipfile normalizes separators on Windows when writing. Change the
        # name in the local and central headers to model an incoming archive.
        self.ipa.write_bytes(self.ipa.read_bytes().replace(
            b'Payload/Runner.app/file-alias', b'Payload/Runner.app\\file-alias'))
        metadata['sha256'] = usb.sha256_file(self.ipa)
        metadata['bytes'] = self.ipa.stat().st_size
        self.write_metadata(metadata)
        with self.assertRaisesRegex(ValueError, 'path alias'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_archive_dot_dot_alias_is_rejected(self):
        self.write_artifact()
        self.add_archive_entry('Payload/Runner.app/../escape')
        with self.assertRaisesRegex(ValueError, 'path alias'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)

    def test_archive_symlink_is_rejected(self):
        self.write_artifact()
        self.add_archive_entry('Payload/Runner.app/link', mode=stat.S_IFLNK | 0o777)
        with self.assertRaisesRegex(ValueError, 'symbolic link'):
            usb.verify_acceptance_artifact(self.artifacts, SOURCE)


class DeviceSelectionTests(unittest.TestCase):
    @staticmethod
    def device(udid, connection='USB'):
        return {'UniqueDeviceID': udid, 'ConnectionType': connection}

    def test_single_usb_device_is_selected_automatically(self):
        selected = usb.select_usb_device([self.device(UDID)])
        self.assertEqual(selected['UniqueDeviceID'], UDID)

    def test_multiple_usb_devices_require_an_explicit_selection(self):
        with self.assertRaisesRegex(ValueError, 'Exactly one USB'):
            usb.select_usb_device([self.device(UDID), self.device('a' * 40)])

    def test_explicit_udid_selects_the_matching_usb_device(self):
        other = 'b' * 40
        selected = usb.select_usb_device(
            [self.device(UDID), self.device(other)], other.upper())
        self.assertEqual(selected['UniqueDeviceID'], other)

    def test_explicit_network_device_is_not_eligible(self):
        with self.assertRaisesRegex(ValueError, 'not connected over USB'):
            usb.select_usb_device(
                [self.device(UDID), self.device('c' * 40, 'Network')], 'c' * 40)

    def test_unknown_explicit_udid_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'not connected over USB'):
            usb.select_usb_device([self.device(UDID)], 'd' * 40)


class ReportTests(unittest.TestCase):
    def report(self, **updates):
        data = {
            'runId': 'run-1',
            'passed': True,
            'results': {'suite': {'passed': True}},
            'failures': [],
            'diagnostics': [],
        }
        data.update(updates)
        return data

    def test_clean_report_passes(self):
        self.assertEqual(usb.report_passed(self.report(), 'run-1'), (True, []))

    def test_stale_run_id_fails(self):
        passed, problems = usb.report_passed(self.report(runId='older'), 'run-1')
        self.assertFalse(passed)
        self.assertIn('runId', problems[0])

    def test_device_failure_fails(self):
        passed, problems = usb.report_passed(self.report(passed=False), 'run-1')
        self.assertFalse(passed)
        self.assertIn('did not pass', problems[0])

    def test_failures_and_diagnostics_fail(self):
        passed, problems = usb.report_passed(
            self.report(failures=['boom'], diagnostics=['stale state']), 'run-1')
        self.assertFalse(passed)
        self.assertTrue(any('failures' in problem for problem in problems))
        self.assertTrue(any('diagnostics' in problem for problem in problems))

    def test_empty_results_fail(self):
        passed, problems = usb.report_passed(self.report(results={}), 'run-1')
        self.assertFalse(passed)
        self.assertIn('no results', problems[0])

    def test_missing_failure_lists_fail(self):
        report = self.report()
        report.pop('failures')
        report.pop('diagnostics')
        passed, problems = usb.report_passed(report, 'run-1')
        self.assertFalse(passed)
        self.assertEqual(len(problems), 2)


class SafetyTests(unittest.TestCase):
    def test_capture_names_are_scoped_to_evidence_files(self):
        for name in ('avplayer-ios-212-menu', '01-copy-search', 'a'):
            self.assertEqual(usb.capture_name(name), name)
        for name in ('../escape', 'nested/path', 'Name', 'x.png', ''):
            with self.assertRaisesRegex(ValueError, 'unsafe screenshot name'):
                usb.capture_name(name)

    def test_production_cleanup_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'production Triomi'):
            usb.require_disposable_bundle(usb.PRODUCTION_BUNDLE)
        with self.assertRaisesRegex(ValueError, 'non-acceptance'):
            usb.require_disposable_bundle('io.github.hyperionhxh.triomi.other')
        usb.require_disposable_bundle(usb.ACCEPTANCE_BUNDLE)

    def test_evidence_output_must_be_empty(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        artifacts = Path(temporary.name) / 'artifact'
        artifacts.mkdir()
        output = Path(temporary.name) / 'evidence'
        output.mkdir()
        (output / 'old.png').write_bytes(b'old')
        with self.assertRaisesRegex(ValueError, 'must be empty'):
            usb.prepare_output(output, artifacts)

    def test_evidence_output_must_not_overlap_artifacts(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        artifacts = Path(temporary.name) / 'artifact'
        artifacts.mkdir()
        with self.assertRaisesRegex(ValueError, 'must not overlap'):
            usb.prepare_output(artifacts / 'evidence', artifacts)

    def test_evidence_output_is_created_empty(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        artifacts = root / 'artifact'
        artifacts.mkdir()
        output = usb.prepare_output(root / 'evidence', artifacts)
        self.assertTrue(output.is_dir())
        self.assertEqual(list(output.iterdir()), [])

    def test_push_and_pull_scope_documents_and_device(self):
        push = usb.usb_command('apps', 'push', usb.ACCEPTANCE_BUNDLE,
                               'local', '/Documents/x', udid=UDID)
        self.assertIn('--documents', push)
        self.assertEqual(push[-2:], ['--udid', UDID])
        launch = usb.usb_command('developer', 'dvt', 'launch',
                                 usb.ACCEPTANCE_BUNDLE, udid=UDID)
        self.assertNotIn('--documents', launch)


if __name__ == '__main__':
    unittest.main()
