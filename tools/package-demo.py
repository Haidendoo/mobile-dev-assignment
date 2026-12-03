"""Verify and copy the current release APK to the local demo delivery directory."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess


def main():
    root = Path(__file__).resolve().parents[1]
    pubspec = (root / 'app/pubspec.yaml').read_text()
    version = re.search(r'^version:\s*(\S+)', pubspec, re.M).group(1)
    name, code = version.split('+')
    source = root / 'app/build/app/outputs/flutter-apk/app-release.apk'
    if not source.exists():
        raise SystemExit('Build the release APK before packaging.')
    sdk = Path(os.environ.get('ANDROID_HOME', root / '.toolchains/android-sdk'))
    signer = sdk / 'build-tools/36.0.0/apksigner'
    aapt = sdk / 'build-tools/36.0.0/aapt'
    signed = subprocess.check_output([str(signer), 'verify', '--verbose', str(source)], text=True)
    if 'Verified using v2 scheme (APK Signature Scheme v2): true' not in signed:
        raise SystemExit('APK v2 signature verification failed.')
    metadata = subprocess.check_output([str(aapt), 'dump', 'badging', str(source)], text=True)
    if f"versionCode='{code}'" not in metadata or f"versionName='{name}'" not in metadata:
        raise SystemExit('APK metadata differs from pubspec; rebuild before packaging.')
    target = root / f'deliverables/a02/Forest-Sokoban-{name}.apk'
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, target)
    sha = hashlib.file_digest(target.open('rb'), 'sha256').hexdigest()
    manifest = {
        'version': version, 'apk': str(target.relative_to(root)),
        'bytes': target.stat().st_size, 'sha256': sha,
        'signature_v2_verified': True,
        'private_signing_config_present': (root / 'app/android/key.properties').exists(),
        'source_commit': subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=root, text=True).strip(),
        'tracked_source_dirty': bool(subprocess.check_output(['git', 'status', '--porcelain', '--untracked-files=no'], cwd=root, text=True).strip()),
    }
    (target.parent / 'SHA256SUMS').write_text(f'{sha}  {target.name}\n')
    (target.parent / 'release.json').write_text(json.dumps(manifest, indent=2) + '\n')
    print(f'Ready: {target.relative_to(root)} ({version}, {manifest["bytes"]} bytes)')
    print(f'SHA256: {sha}')


if __name__ == '__main__':
    main()
