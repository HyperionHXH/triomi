"""Validate release filenames, architectures, package identity and retained Mihon APIs."""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import re
import subprocess
from zipfile import ZipFile

from check_mihon_abi import check_apk, load_manifest

ABIS = ('arm64-v8a', 'armeabi-v7a', 'x86_64')
PACKAGE = 'io.github.hyperionhxh.triomi'
PRODUCTION_SIGNER = '731ecd30238ecc5b58ab739df0022eb9e1d8ed9a8c30b731fc9409baf8adf309'
ROOT = Path(__file__).resolve().parents[1]


def verify(directory: Path, build_tools: Path, *, acceptance: bool) -> None:
    pubspec = (ROOT / 'pubspec.yaml').read_text(encoding='utf-8')
    version = re.search(r'^version:\s*(\S+)\+(\d+)\s*$', pubspec, re.MULTILINE)
    if version is None:
        raise ValueError('pubspec.yaml is missing the package version and build')
    name, code = version.groups()
    windows = os.name == 'nt'
    aapt = build_tools / ('aapt.exe' if windows else 'aapt')
    apksigner = build_tools / ('apksigner.bat' if windows else 'apksigner')
    required = load_manifest(ROOT / 'tools/mihon_source_api_abi.json')
    variants = {'triomi-android.apk': set(ABIS), **{
        f'triomi-android-{abi}.apk': {abi} for abi in ABIS
    }}
    if {apk.name for apk in directory.glob('*.apk')} != variants.keys():
        raise ValueError('Expected the universal APK and all three architecture APKs')
    signer = None if acceptance else PRODUCTION_SIGNER
    for filename, expected_abis in variants.items():
        apk = directory / filename
        badging = subprocess.check_output([str(aapt), 'dump', 'badging', str(apk)], encoding='utf-8')
        if not badging.startswith(f"package: name='{PACKAGE}' versionCode='{code}' versionName='{name}'"):
            raise ValueError(f'{filename}: unexpected Android package or build identity')
        signature = subprocess.check_output(
            [str(apksigner), 'verify', '--verbose', '--print-certs', str(apk)], encoding='utf-8',
        )
        digests = re.findall(r'^Signer #\d+ certificate SHA-256 digest: ([a-f0-9]{64})\s*$', signature, re.MULTILINE)
        if len(digests) != 1 or signer not in (None, digests[0]) or ' v2 scheme (APK Signature Scheme v2): true' not in signature:
            raise ValueError(f'{filename}: unexpected signer or APK signature scheme')
        signer = digests[0]
        with ZipFile(apk) as archive:
            files = set(archive.namelist())
        abis = {member.split('/')[1] for member in files if re.fullmatch(r'lib/[^/]+/[^/]+\.so', member)}
        if abis != expected_abis or any(
            f'lib/{abi}/{library}' not in files for abi in abis
            for library in ('libapp.so', 'libflutter.so', 'libimagedecoder.so')
        ):
            raise ValueError(f'{filename}: unexpected or incomplete native libraries: {sorted(abis)}')
        _, missing = check_apk(apk, required)
        if missing:
            raise ValueError(f'{filename}: missing Mihon source API descriptors: {missing}')
        print(f'{filename}: {apk.stat().st_size:,} bytes, {name}+{code}, {len(required)} Mihon API descriptors, {sorted(abis)}')


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--build-tools', type=Path)
    parser.add_argument('--acceptance', action='store_true', help='Require one shared signer, allowing a local test certificate')
    args = parser.parse_args()
    tools = args.build_tools
    if tools is None:
        sdk = os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT')
        if not sdk:
            parser.error('Set ANDROID_HOME or pass --build-tools')
        installed = [path for path in (Path(sdk) / 'build-tools').iterdir()
                     if re.fullmatch(r'\d+\.\d+\.\d+', path.name)
                     and (path / ('aapt.exe' if os.name == 'nt' else 'aapt')).is_file()
                     and (path / ('apksigner.bat' if os.name == 'nt' else 'apksigner')).is_file()]
        if not installed:
            parser.error('No stable Android SDK build tools installed')
        tools = max(installed, key=lambda path: tuple(map(int, path.name.split('.'))))
    verify(args.directory, tools, acceptance=args.acceptance)


if __name__ == '__main__':
    main()
