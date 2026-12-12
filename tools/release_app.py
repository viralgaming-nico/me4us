"""Publish a new me4us APK so installed apps offer the update.

Steps:
  1. Bump `version:` in apps/me4us/pubspec.yaml (name+code, e.g. 1.0.2+3). The code MUST go up:
     phones compare versionCode only.
  2. python tools/release_app.py --notes "What changed"
     (add --skip-build to reuse an APK you already built for this version)

It builds the release APK, writes latest.json, and creates GitHub release app-v<name>-<code>
with both files. The app reads
  https://github.com/viralgaming-nico/me4us/releases/latest/download/latest.json
so the newest release must be this kind (don't mark other releases as "latest").

Needs: Flutter (D:\\Dev\\flutter\\bin or on PATH) and the GitHub CLI signed in with write access.
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

REPO = 'viralgaming-nico/me4us'
ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / 'apps' / 'me4us'
APK = APP / 'build' / 'app' / 'outputs' / 'flutter-apk' / 'app-release.apk'
OUT = APP / 'build' / 'release'


def version():
    m = re.search(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$',
                  (APP / 'pubspec.yaml').read_text(encoding='utf8'), re.M)
    if not m:
        sys.exit('pubspec.yaml needs "version: X.Y.Z+CODE"')
    return m.group(1), int(m.group(2))


def flutter():
    local = Path(r'D:\Dev\flutter\bin\flutter.bat')
    return str(local) if local.exists() else (shutil.which('flutter') or sys.exit('flutter not found'))


def run(cmd, **kw):
    print('>', ' '.join(str(c) for c in cmd), flush=True)
    subprocess.run(cmd, check=True, **kw)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--notes', default='', help='Short "what changed", shown in the update prompt')
    ap.add_argument('--skip-build', action='store_true', help='Use the APK already built')
    args = ap.parse_args()

    name, code = version()
    tag = f'app-v{name}-{code}'
    if subprocess.run(['gh', 'release', 'view', tag, '--repo', REPO],
                      capture_output=True).returncode == 0:
        sys.exit(f'{tag} already exists. Bump the version in apps/me4us/pubspec.yaml first.')

    if not args.skip_build:
        run([flutter(), 'build', 'apk', '--release'], cwd=APP)
    if not APK.exists():
        sys.exit(f'No APK at {APK}')

    OUT.mkdir(parents=True, exist_ok=True)
    apk_name = f'me4us-{name}.apk'
    apk = OUT / apk_name
    shutil.copyfile(APK, apk)
    sha = hashlib.sha256(apk.read_bytes()).hexdigest()

    manifest = OUT / 'latest.json'
    manifest.write_text(json.dumps({
        'versionName': name,
        'versionCode': code,
        'apkUrl': f'https://github.com/{REPO}/releases/download/{tag}/{apk_name}',
        'sha256': sha,
        'notes': args.notes,
    }, indent=2, ensure_ascii=False), encoding='utf8')

    run(['gh', 'release', 'create', tag, str(apk), str(manifest), '--repo', REPO,
         '--title', f'me4us {name} ({code})', '--notes', args.notes or f'me4us {name}', '--latest'])
    print(f'\nPublished {tag}. Installed apps will offer {name} on their next launch.')


if __name__ == '__main__':
    os.chdir(ROOT)
    main()
