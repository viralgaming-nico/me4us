"""CLAUDE.md rule: apps/me4us must NEVER depend on any *_intense package (App 2 content).

Checks both what the app asks for (apps/me4us/pubspec.yaml, all dependency sections) and
everything it actually resolves to (the workspace pubspec.lock), so an intense package can't
sneak in through another package. Exit code 1 on a violation. Runs in CI; run it locally with
    python tools/check_no_intense.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP_PUBSPEC = ROOT / 'apps' / 'me4us' / 'pubspec.yaml'
LOCK = ROOT / 'pubspec.lock'
BAD = re.compile(r'intense', re.I)


def declared(pubspec: Path):
    """Package names under dependencies / dev_dependencies / dependency_overrides."""
    names, section = [], None
    for line in pubspec.read_text(encoding='utf8').splitlines():
        if re.match(r'^\S', line):
            section = line.split(':')[0].strip()
            continue
        m = re.match(r'^  ([A-Za-z0-9_]+):', line)
        if m and section in ('dependencies', 'dev_dependencies', 'dependency_overrides'):
            names.append(m.group(1))
    return names


def locked(lock: Path):
    """Every package name in the resolved lockfile (two-space indented keys under packages:)."""
    text = lock.read_text(encoding='utf8')
    body = text.split('\npackages:\n', 1)[1] if '\npackages:\n' in text else text
    return re.findall(r'^  ([A-Za-z0-9_]+):\s*$', body, re.M)


def main():
    problems = []
    for name in declared(APP_PUBSPEC):
        if BAD.search(name):
            problems.append(f'apps/me4us/pubspec.yaml declares "{name}"')
    if LOCK.exists():
        for name in locked(LOCK):
            if BAD.search(name):
                problems.append(f'pubspec.lock resolves "{name}" (pulled in by some package)')
    else:
        problems.append('pubspec.lock is missing; run "flutter pub get" first')

    if problems:
        print('apps/me4us must never depend on *_intense packages:')
        for p in problems:
            print(f'  - {p}')
        sys.exit(1)
    print('OK: apps/me4us has no *_intense dependencies.')


if __name__ == '__main__':
    main()
