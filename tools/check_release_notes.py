"""Require real, version-matched notes for GitHub and the app bundle."""

import argparse
from pathlib import Path
import re


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    pubspec = (root / 'pubspec.yaml').read_text(encoding='utf-8')
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tag')
    args = parser.parse_args()
    version = re.search(r'^version: (\d+\.\d+\.\d+)\+(\d+)$', pubspec, re.MULTILINE)
    notes = (root / 'assets/release_notes.md').read_text(encoding='utf-8').strip()
    heading, _, body = notes.partition('\n')
    if not version or heading != f'# {version[1]}':
        raise SystemExit('Update assets/release_notes.md to match pubspec.yaml.')
    if args.tag is not None and args.tag not in (
        f'v{version[1]}', f'v{version[1]}-test.{version[2]}'
    ):
        raise SystemExit('The release tag does not match pubspec.yaml.')
    if not re.search(r'^- +(?!https?://|\[|\*\*Full Changelog\*\*:)\S', body, re.MULTILINE):
        raise SystemExit('Add at least one concrete change to assets/release_notes.md.')
    if len(notes) > 128 * 1024:
        raise SystemExit('Release notes exceed the in-app update limit.')
    print(f'Release notes verified for {version[1]}')


if __name__ == '__main__':
    main()
