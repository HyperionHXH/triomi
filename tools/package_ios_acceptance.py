"""Package the compiled Runner.app as the isolated USB acceptance IPA.

The app is copied, re-identified as io.github.hyperionhxh.triomi.acceptance and
ad-hoc signed with the same entitlements as vm/device_acceptance.py. The source
Runner.app and the production IPA are never modified. Requires macOS and Xcode.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PRODUCTION_BUNDLE = 'io.github.hyperionhxh.triomi'
ACCEPTANCE_BUNDLE = 'io.github.hyperionhxh.triomi.acceptance'
ACCEPTANCE_NAME = 'Triomi Acceptance'
TEAM_IDENTIFIER = '0000000000'
DEFAULT_APP = ROOT / 'build/ios/iphoneos/Runner.app'
DEFAULT_OUTPUT = ROOT / 'build/ios/acceptance/Triomi-acceptance.ipa'
DEFAULT_METADATA = 'acceptance-metadata.json'
ENTITLEMENTS = {
    'application-identifier': ACCEPTANCE_BUNDLE,
    'com.apple.developer.team-identifier': TEAM_IDENTIFIER,
    'keychain-access-groups': [ACCEPTANCE_BUNDLE],
    'get-task-allow': True,
}


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def run(*args: object) -> None:
    print('$', ' '.join(map(str, args)), flush=True)
    subprocess.run([str(arg) for arg in args], check=True)


def load_info(plist: Path) -> tuple[dict, bytes]:
    require(plist.is_file(), f'Missing bundle metadata: {plist}')
    raw = plist.read_bytes()
    return plistlib.loads(raw), raw


def check_source_info(info: dict) -> tuple[str, str]:
    require(info.get('CFBundlePackageType') == 'APPL', 'Expected an application bundle')
    require(info.get('CFBundleIdentifier') == PRODUCTION_BUNDLE,
            f'Acceptance source must be the production {PRODUCTION_BUNDLE} bundle')
    version = info.get('CFBundleShortVersionString')
    build = info.get('CFBundleVersion')
    require(isinstance(version, str) and bool(re.fullmatch(r'\d+\.\d+\.\d+', version)),
            'Missing/invalid CFBundleShortVersionString')
    require(isinstance(build, str) and bool(re.fullmatch(r'\d+', build)),
            'Missing/invalid CFBundleVersion')
    return version, build


def rewrite_identity(info: dict, raw: bytes, plist: Path) -> None:
    info['CFBundleIdentifier'] = ACCEPTANCE_BUNDLE
    info['CFBundleDisplayName'] = ACCEPTANCE_NAME
    format = plistlib.FMT_BINARY if raw.startswith(b'bplist00') else plistlib.FMT_XML
    plist.write_bytes(plistlib.dumps(info, fmt=format, sort_keys=False))


def read_entitlements(app: Path) -> dict:
    result = subprocess.run(
        ['codesign', '-d', '--entitlements', ':-', str(app)],
        text=True, capture_output=True,
    )
    require(result.returncode == 0, f'Cannot inspect acceptance entitlements: {app}')
    xml = result.stdout
    require('<?xml' in xml, f'Acceptance signature has no entitlement blob: {app}')
    return plistlib.loads(xml[xml.index('<?xml'):].encode('utf-8'))


def sign_acceptance(app: Path, entitlements: Path) -> None:
    frameworks = sorted(
        (path for path in app.rglob('*.framework') if path.is_dir()),
        key=lambda path: len(path.parts), reverse=True,
    )
    require(bool(frameworks), 'Compiled Runner.app has no embedded frameworks')
    for framework in frameworks:
        run('codesign', '--force', '--sign', '-', framework)
    run('codesign', '--force', '--sign', '-', '--entitlements', entitlements, app)
    run('codesign', '--verify', '--deep', app)
    require(read_entitlements(app) == ENTITLEMENTS,
            'Acceptance entitlements differ from vm/device_acceptance.py')


def verify_ipa(archive: Path, version: str, build: str) -> None:
    with zipfile.ZipFile(archive) as zipped:
        require(zipped.testzip() is None, 'Acceptance IPA zip integrity check failed')
        names = zipped.namelist()
        for name in names:
            member = PurePosixPath(name)
            require(member.parts == ('Payload',) or
                    (member.parts[:2] == ('Payload', 'Runner.app') and '..' not in member.parts),
                    f'Unexpected acceptance IPA entry: {name}')
        info_path = 'Payload/Runner.app/Info.plist'
        require(info_path in names, 'Acceptance IPA is missing the standard payload')
        require('Payload/Runner.app/_CodeSignature/CodeResources' in names,
                'Acceptance app has no resource signature')
        require('Payload/Runner.app/embedded.mobileprovision' not in names,
                'Acceptance IPA must not contain a provisioning profile')
        info = plistlib.loads(zipped.read(info_path))
    require(info.get('CFBundleIdentifier') == ACCEPTANCE_BUNDLE,
            'Packaged acceptance bundle identifier changed')
    require(info.get('CFBundleDisplayName') == ACCEPTANCE_NAME,
            'Packaged acceptance display name changed')
    require(info.get('CFBundleShortVersionString') == version and
            info.get('CFBundleVersion') == build,
            'Packaged acceptance version/build changed')


def resolve_sha(value: str | None) -> str:
    sha = value or os.environ.get('GITHUB_SHA')
    if not sha:
        sha = subprocess.check_output(
            ['git', '-C', str(ROOT), 'rev-parse', 'HEAD'], text=True,
        ).strip()
    require(bool(re.fullmatch(r'[0-9a-f]{40}', sha)), 'Expected a full lowercase commit SHA')
    return sha


def package(app: Path, output: Path, metadata: Path, sha: str) -> None:
    require(sys.platform == 'darwin', 'Acceptance packaging requires macOS and Xcode')
    app = app.resolve()
    output = output.resolve()
    metadata = metadata.resolve()
    require(app.is_dir() and app.name == 'Runner.app', f'Expected built Runner.app: {app}')
    require(output.name == 'Triomi-acceptance.ipa', 'Use the canonical Triomi-acceptance.ipa name')
    require(metadata.name == DEFAULT_METADATA, f'Use the canonical {DEFAULT_METADATA} name')
    require(not output.is_relative_to(app) and not metadata.is_relative_to(app),
            'Acceptance outputs must be outside Runner.app')

    info, raw = load_info(app / 'Info.plist')
    version, build = check_source_info(info)
    output.parent.mkdir(parents=True, exist_ok=True)
    metadata.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix='triomi-acceptance-', dir=output.parent) as temporary:
        stage = Path(temporary)
        payload = stage / 'Payload'
        payload.mkdir()
        staged_app = payload / 'Runner.app'
        shutil.copytree(app, staged_app, symlinks=True)
        rewrite_identity(info, raw, staged_app / 'Info.plist')
        entitlements = stage / 'acceptance.entitlements'
        entitlements.write_bytes(plistlib.dumps(ENTITLEMENTS))
        sign_acceptance(staged_app, entitlements)
        archive = stage / output.name
        print(f'$ zip -qry {archive} Payload', flush=True)
        subprocess.run(['zip', '-qry', str(archive), 'Payload'], cwd=stage, check=True)
        verify_ipa(archive, version, build)
        archive.replace(output)

    digest = hashlib.sha256()
    with output.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(chunk)
    result = {
        'sha': sha,
        'sha256': digest.hexdigest(),
        'bytes': output.stat().st_size,
        'version': version,
        'build': build,
        'packageName': ACCEPTANCE_BUNDLE,
    }
    metadata.write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
    print(f'Packaged USB acceptance IPA: {output}')
    print(f'Metadata: {metadata}')
    print(json.dumps(result, indent=2))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--app', type=Path, default=DEFAULT_APP)
    parser.add_argument('--output', type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument('--metadata', type=Path)
    parser.add_argument('--sha')
    args = parser.parse_args()
    metadata = args.metadata or args.output.with_name(DEFAULT_METADATA)
    package(args.app, args.output, metadata, resolve_sha(args.sha))


if __name__ == '__main__':
    main()
