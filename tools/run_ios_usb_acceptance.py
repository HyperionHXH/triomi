"""Run the iOS acceptance suite on one verified USB iPhone.

The positional artifact directory must contain the extracted
``Triomi-acceptance.ipa`` and its ``acceptance-metadata.json``. The IPA's
SHA-256, byte size, isolated acceptance identity, version and build are checked
before any device action. The disposable acceptance app is uninstalled after
the run unless ``--keep-app`` is supplied.

This uses the legacy pymobiledevice3 DVT flow (DeveloperDiskImage auto-mount,
DVT launch and DVT screenshot) because the preserved iPhone runs iOS 15.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import plistlib
import re
import stat
import subprocess
import sys
import time
import uuid
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PMD = [sys.executable, '-X', 'utf8', '-m', 'pymobiledevice3']
PRODUCTION_BUNDLE = 'io.github.hyperionhxh.triomi'
ACCEPTANCE_BUNDLE = 'io.github.hyperionhxh.triomi.acceptance'
IPA_NAME = 'Triomi-acceptance.ipa'
METADATA_NAME = 'acceptance-metadata.json'
RESULT_NAME = 'acceptance-result.json'
APP_INFO_PATH = 'Payload/Runner.app/Info.plist'
DEFAULT_OUTPUT = ROOT / 'build' / 'ios-usb-acceptance'
DEFAULT_TIMEOUT = 2400
POLL_SECONDS = 1
COMMAND_TIMEOUT = 120
PULL_TIMEOUT = 30
SOURCE_SHA = re.compile(r'[0-9a-fA-F]{40}\Z')
SHA256 = re.compile(r'[0-9a-fA-F]{64}\Z')
VERSION = re.compile(r'[0-9]+\.[0-9]+\.[0-9]+\Z')
BUILD = re.compile(r'[0-9]+\Z')
CAPTURE_NAME = re.compile(r'[a-z0-9][a-z0-9-]{0,95}\Z')


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def timestamp() -> str:
    return datetime.now(timezone.utc).isoformat()


def sha256_file(path: Path) -> str:
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def normalized(value: object, field: str, pattern: re.Pattern[str]) -> str:
    require(isinstance(value, str) and pattern.fullmatch(value) is not None,
            f'{field} must be a hexadecimal string of the expected length')
    return value.lower()


def load_metadata(artifact_dir: Path) -> dict:
    artifact_dir = Path(artifact_dir)
    require(artifact_dir.is_dir(), f'Artifact directory does not exist: {artifact_dir}')
    path = artifact_dir / METADATA_NAME
    require(path.is_file(), f'Missing artifact metadata: {path}')
    try:
        data = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise ValueError(f'Invalid artifact metadata: {exc}') from exc
    require(isinstance(data, dict), f'{METADATA_NAME} must contain a JSON object')
    for field in ('sha', 'sha256', 'bytes', 'version', 'build', 'packageName'):
        require(field in data, f'{METADATA_NAME} is missing {field}')
    size = data['bytes']
    require(type(size) is int and size > 0, 'metadata bytes must be a positive integer')
    version = data['version']
    require(isinstance(version, str) and VERSION.fullmatch(version) is not None,
            'metadata version must be an exact numeric version')
    build = data['build']
    require(isinstance(build, str) and BUILD.fullmatch(build) is not None,
            'metadata build must be a numeric string')
    package = data['packageName']
    require(isinstance(package, str) and package, 'metadata packageName must be a non-empty string')
    return {
        'path': path,
        'sha': normalized(data['sha'], 'metadata sha', SOURCE_SHA),
        'sha256': normalized(data['sha256'], 'metadata sha256', SHA256),
        'bytes': size,
        'version': version,
        'build': build,
        'packageName': package,
    }


def validate_archive_entry(entry: zipfile.ZipInfo) -> None:
    name = entry.orig_filename
    require(isinstance(name, str) and name, 'IPA contains an invalid entry name')
    require('\\' not in name and '\x00' not in name,
            f'IPA entry uses a path alias: {name!r}')
    require(name in {'Payload/', 'Payload/Runner.app/'}
            or name.startswith('Payload/Runner.app/'),
            f'IPA entry is outside Payload/Runner.app: {name!r}')
    parts = (name[:-1] if name.endswith('/') else name).split('/')
    require(all(part not in {'', '.', '..'} for part in parts),
            f'IPA entry uses a path alias: {name!r}')
    mode = entry.external_attr >> 16
    require(not mode or not stat.S_ISLNK(mode),
            f'IPA entry is a symbolic link: {name!r}')


def read_app_info(ipa: Path) -> dict:
    try:
        with zipfile.ZipFile(ipa) as archive:
            entries = archive.infolist()
            for entry in entries:
                validate_archive_entry(entry)
            infos = [entry for entry in entries if entry.filename == APP_INFO_PATH]
            require(len(infos) == 1, f'IPA must contain exactly one {APP_INFO_PATH}')
            entry = infos[0]
            require(not entry.is_dir() and 0 < entry.file_size <= 1_000_000,
                    'IPA application Info.plist is missing or unreasonably large')
            payload = archive.read(entry)
    except (zipfile.BadZipFile, OSError, RuntimeError) as exc:
        raise ValueError(f'Invalid IPA archive: {exc}') from exc
    try:
        info = plistlib.loads(payload)
    except Exception as exc:
        raise ValueError(f'Invalid application Info.plist: {exc}') from exc
    require(isinstance(info, dict), 'Application Info.plist must be a dictionary')
    return info


def verify_acceptance_artifact(artifact_dir: Path, source: str) -> dict:
    source = normalized(source, '--source', SOURCE_SHA)
    metadata = load_metadata(artifact_dir)
    require(metadata['sha'] == source,
            f'Artifact source {metadata["sha"]} does not match --source {source}')
    require(metadata['packageName'] == ACCEPTANCE_BUNDLE,
            f'Artifact packageName must be the isolated acceptance identity {ACCEPTANCE_BUNDLE}')
    ipa = Path(artifact_dir) / IPA_NAME
    require(ipa.is_file(), f'Missing acceptance IPA: {ipa}')
    size = ipa.stat().st_size
    require(size == metadata['bytes'],
            f'IPA size {size} does not match metadata bytes {metadata["bytes"]}')
    digest = sha256_file(ipa)
    require(digest == metadata['sha256'],
            'IPA SHA-256 does not match acceptance metadata')
    info = read_app_info(ipa)
    require(info.get('CFBundleIdentifier') == metadata['packageName'],
            'IPA CFBundleIdentifier does not match acceptance metadata')
    require(info.get('CFBundleIdentifier') != PRODUCTION_BUNDLE,
            'Refusing to install the production Triomi identity')
    require(info.get('CFBundleShortVersionString') == metadata['version'],
            'IPA CFBundleShortVersionString does not match acceptance metadata')
    require(info.get('CFBundleVersion') == metadata['build'],
            'IPA CFBundleVersion does not match acceptance metadata')
    return {
        'directory': str(Path(artifact_dir).resolve()),
        'ipa': str(ipa.resolve()),
        'sha': metadata['sha'],
        'sha256': digest,
        'bytes': size,
        'version': metadata['version'],
        'build': metadata['build'],
        'packageName': metadata['packageName'],
    }


def require_disposable_bundle(bundle: str) -> None:
    if bundle == PRODUCTION_BUNDLE:
        raise ValueError('Refusing to install or uninstall production Triomi')
    require(bundle == ACCEPTANCE_BUNDLE,
            f'Refusing to install or uninstall non-acceptance bundle {bundle!r}')


def prepare_output(output: Path, artifact_dir: Path) -> Path:
    output = Path(output).resolve()
    artifacts = Path(artifact_dir).resolve()
    require(output != artifacts and artifacts not in output.parents and output not in artifacts.parents,
            'Evidence output must not overlap the artifact directory')
    if output.exists():
        require(output.is_dir(), f'Evidence output is not a directory: {output}')
    else:
        output.mkdir(parents=True)
    require(not any(output.iterdir()), f'Evidence output directory must be empty: {output}')
    return output


def fixture_directory() -> Path:
    fixtures = ROOT / 'tools' / 'fixture_media'
    require(fixtures.is_dir(), f'Missing fixture media directory: {fixtures}')
    require(any(fixtures.iterdir()), f'Fixture media directory is empty: {fixtures}')
    return fixtures


def select_usb_device(devices: list, requested_udid: str | None = None) -> dict:
    require(isinstance(devices, list), 'usbmux list did not return a JSON array')
    usb = [device for device in devices
           if isinstance(device, dict) and device.get('ConnectionType') == 'USB']
    for device in usb:
        require(isinstance(device.get('UniqueDeviceID'), str) and device['UniqueDeviceID'],
                'A USB device did not report a UniqueDeviceID')
    if requested_udid:
        require(isinstance(requested_udid, str) and requested_udid,
                '--udid must be a non-empty device identifier')
        matches = [device for device in usb
                   if device['UniqueDeviceID'].lower() == requested_udid.lower()]
        if not matches:
            connected = [device.get('UniqueDeviceID') for device in devices
                         if isinstance(device, dict)]
            raise ValueError(
                f'--udid {requested_udid} is not connected over USB; connected devices: {connected}')
        require(len(matches) == 1, f'--udid {requested_udid} matched more than one USB device')
        return matches[0]
    require(len(usb) == 1,
            f'Exactly one USB iPhone is required; found {len(usb)}. Use --udid to select one')
    return usb[0]


def list_devices() -> list:
    try:
        output = subprocess.check_output(
            [*PMD, 'usbmux', 'list'], text=True, encoding='utf-8', timeout=60,
        )
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired, OSError) as exc:
        raise RuntimeError(f'Unable to list USB devices with pymobiledevice3: {exc}') from exc
    try:
        devices = json.loads(output)
    except json.JSONDecodeError as exc:
        raise RuntimeError(f'pymobiledevice3 usbmux list returned invalid JSON: {exc}') from exc
    require(isinstance(devices, list), 'pymobiledevice3 usbmux list did not return an array')
    return devices


def usb_command(*args: str, udid: str) -> list[str]:
    command = [*PMD, *args]
    if args[:2] in {('apps', 'push'), ('apps', 'pull')}:
        command.append('--documents')
    command.extend(['--udid', udid])
    return command


def run_pmd(*args: str, udid: str, timeout: int = COMMAND_TIMEOUT) -> None:
    command = usb_command(*args, udid=udid)
    print('$', ' '.join(command), flush=True)
    subprocess.run(command, check=True, timeout=timeout)


def pull_document(udid: str, remote: str, local: Path) -> bool:
    try:
        result = subprocess.run(
            usb_command('apps', 'pull', ACCEPTANCE_BUNDLE, remote, str(local), udid=udid),
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=PULL_TIMEOUT,
        )
    except (subprocess.TimeoutExpired, OSError):
        return False
    return result.returncode == 0 and local.is_file()


def push_document(udid: str, local: Path, remote: str) -> None:
    run_pmd('apps', 'push', ACCEPTANCE_BUNDLE, str(local), remote, udid=udid, timeout=60)


def read_json(path: Path) -> object | None:
    try:
        return json.loads(path.read_text(encoding='utf-8'))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError):
        return None


def capture_name(value: object) -> str:
    require(isinstance(value, str) and CAPTURE_NAME.fullmatch(value) is not None,
            'Acceptance requested an unsafe screenshot name')
    return value


def handle_capture(udid: str, output: Path, run_id: str, captures: set[str]) -> None:
    marker = output / 'device-capture.json'
    if not pull_document(udid, '/Documents/device-capture.json', marker):
        return
    request = read_json(marker)
    if not isinstance(request, dict) or request.get('runId') != run_id:
        return
    name = capture_name(request.get('name'))
    if name in captures:
        return
    screenshot = output / 'device-evidence' / f'{name}.png'
    require(not screenshot.exists(), f'Refusing to overwrite screenshot evidence: {screenshot}')
    run_pmd('developer', 'dvt', 'screenshot', str(screenshot), udid=udid, timeout=60)
    ack = output / 'device-capture-ack.txt'
    ack.write_text(f'{run_id}:{name}', encoding='utf-8')
    push_document(udid, ack, '/Documents/device-capture-ack.txt')
    captures.add(name)


def report_passed(data: object, run_id: str) -> tuple[bool, list[str]]:
    if not isinstance(data, dict):
        return False, ['Device report is not a JSON object']
    problems = []
    if data.get('runId') != run_id:
        problems.append('Device report runId does not match this run')
    if data.get('passed') is not True:
        problems.append('Device report did not pass')
    results = data.get('results')
    if not isinstance(results, (dict, list)) or not results:
        problems.append('Device report has no results')
    for field in ('failures', 'diagnostics'):
        value = data.get(field)
        if not isinstance(value, list):
            problems.append(f'Device report {field} must be a list')
        elif value:
            problems.append(f'Device report has {len(value)} {field}')
    return not problems, problems


def report_summary(path: Path, data: dict) -> dict:
    results = data.get('results')
    return {
        'path': path.name,
        'sha256': sha256_file(path),
        'runId': data.get('runId'),
        'passed': data.get('passed') is True,
        'results': len(results) if isinstance(results, (dict, list)) else 0,
        'failures': len(data['failures']) if isinstance(data.get('failures'), list) else 0,
        'diagnostics': len(data['diagnostics']) if isinstance(data.get('diagnostics'), list) else 0,
    }


def wait_for_report(udid: str, output: Path, run_id: str, timeout: int) -> tuple[dict, set[str]]:
    require(timeout > 0, '--timeout must be positive')
    report = output / 'device-acceptance.json'
    report.unlink(missing_ok=True)
    captures: set[str] = set()
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        handle_capture(udid, output, run_id, captures)
        if pull_document(udid, '/Documents/device-acceptance.json', report):
            data = read_json(report)
            if isinstance(data, dict) and data.get('runId') == run_id:
                run_pmd('developer', 'dvt', 'screenshot',
                        str(output / 'finished.png'), udid=udid, timeout=60)
                return data, captures
        time.sleep(POLL_SECONDS)
    try:
        run_pmd('developer', 'dvt', 'screenshot', str(output / 'timeout.png'),
                udid=udid, timeout=60)
    except Exception as exc:
        raise RuntimeError(
            'Acceptance did not publish its final report within the deadline; '
            f'timeout screenshot failed: {exc}') from exc
    raise RuntimeError('Acceptance did not publish its final report within the deadline')


def cleanup_acceptance(udid: str, attempted: bool, keep_app: bool, errors: list[str]) -> dict:
    if not attempted:
        return {'action': 'not-installed', 'bundle': ACCEPTANCE_BUNDLE}
    if keep_app:
        command = usb_command('apps', 'uninstall', ACCEPTANCE_BUNDLE, udid=udid)
        print('Retained disposable acceptance app. Remove with: '
              + ' '.join(command), flush=True)
        return {'action': 'retained', 'bundle': ACCEPTANCE_BUNDLE, 'command': command}
    require_disposable_bundle(ACCEPTANCE_BUNDLE)
    try:
        run_pmd('apps', 'uninstall', ACCEPTANCE_BUNDLE, udid=udid, timeout=120)
    except Exception as exc:
        errors.append(f'Cleanup failed: {exc}')
        return {'action': 'uninstall-failed', 'bundle': ACCEPTANCE_BUNDLE, 'error': str(exc)}
    return {'action': 'uninstalled', 'bundle': ACCEPTANCE_BUNDLE}


def run_acceptance(args: argparse.Namespace) -> int:
    artifact = verify_acceptance_artifact(args.artifacts, args.source)
    output = prepare_output(args.output, args.artifacts)
    fixtures = fixture_directory()
    started = timestamp()
    device = select_usb_device(list_devices(), args.udid)
    udid = device['UniqueDeviceID']
    run_id = uuid.uuid4().hex
    evidence = output / 'device-evidence'
    evidence.mkdir()
    errors: list[str] = []
    captures: set[str] = set()
    report: dict | None = None
    summary: dict | None = None
    install_attempted = False
    passed = False
    try:
        install_attempted = True
        require_disposable_bundle(ACCEPTANCE_BUNDLE)
        run_pmd('apps', 'install', artifact['ipa'], udid=udid)
        push_document(udid, fixtures, '/Documents')
        run_pmd('mounter', 'auto-mount', udid=udid)
        run_marker = output / 'device-run-id.txt'
        run_marker.write_text(run_id, encoding='utf-8')
        push_document(udid, run_marker, '/Documents/device-run-id.txt')
        run_pmd('developer', 'dvt', 'launch', ACCEPTANCE_BUNDLE,
                '--kill-existing', udid=udid)
        report, captures = wait_for_report(udid, output, run_id, args.timeout)
        summary = report_summary(output / 'device-acceptance.json', report)
        passed, problems = report_passed(report, run_id)
        errors.extend(problems)
    except (subprocess.CalledProcessError, subprocess.TimeoutExpired,
            ValueError, RuntimeError, OSError) as exc:
        detail = str(exc)
        errors.append(f'{type(exc).__name__}: {detail}' if detail else type(exc).__name__)
        passed = False
    finally:
        cleanup = cleanup_acceptance(udid, install_attempted, args.keep_app, errors)
        result = {
            'startedAt': started,
            'completedAt': timestamp(),
            'passed': False,
            'source': artifact['sha'],
            'artifact': artifact,
            'device': {'udid': udid, 'connectionType': 'USB'},
            'runId': run_id,
            'captures': sorted(captures),
            'report': summary,
            'cleanup': cleanup,
            'errors': errors,
        }
        result['passed'] = bool(passed and not errors
                                and cleanup['action'] in {'uninstalled', 'retained'}
                                and report is not None)
    try:
        (output / RESULT_NAME).write_text(
            json.dumps(result, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    except OSError as exc:
        print(f'error: unable to write {RESULT_NAME}: {exc}', file=sys.stderr, flush=True)
        return 1
    print(json.dumps({'passed': result['passed'], 'result': str(output / RESULT_NAME),
                      'errors': errors}, ensure_ascii=False), flush=True)
    return 0 if result['passed'] else 1


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('artifacts', type=Path,
                        help='extracted directory containing Triomi-acceptance.ipa and acceptance-metadata.json')
    parser.add_argument('--source', required=True,
                        help='40-character source commit SHA recorded in acceptance-metadata.json')
    parser.add_argument('--output', type=Path, default=DEFAULT_OUTPUT,
                        help=f'empty evidence directory (default: {DEFAULT_OUTPUT})')
    parser.add_argument('--udid', help='explicit USB UDID; must match the connected device')
    parser.add_argument('--timeout', type=int, default=DEFAULT_TIMEOUT,
                        help=f'final-report deadline in seconds (default: {DEFAULT_TIMEOUT})')
    parser.add_argument('--keep-app', action='store_true',
                        help='retain the disposable acceptance app and print its exact cleanup command')
    args = parser.parse_args(argv)
    try:
        return run_acceptance(args)
    except (ValueError, RuntimeError, OSError) as exc:
        print(f'error: {exc}', file=sys.stderr, flush=True)
        return 1


if __name__ == '__main__':
    raise SystemExit(main())
