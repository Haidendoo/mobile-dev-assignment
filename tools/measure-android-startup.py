"""Measure existing release Activity cold launches without clearing game data.

These are Android Activity launch timings, not first-useful-Home interactivity.
The selected app must be foreground and the phone unlocked before the run.
"""

import argparse
from datetime import datetime, timezone
import json
import math
from pathlib import Path
import re
import statistics
import subprocess
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--adb', default='adb')
    parser.add_argument('--port', type=int, default=5037)
    parser.add_argument('--device', required=True)
    parser.add_argument('--samples', type=int, default=20)
    parser.add_argument('--output', default='.toolchains/s21-startup.json')
    args = parser.parse_args()
    if not 1 <= args.samples <= 50:
        parser.error('Expected 1–50 cold-launch samples.')
    adb = [args.adb, '-P', str(args.port), '-s', args.device]
    package = 'edu.hcmut.forest_sokoban'

    def shell(*command):
        return subprocess.check_output(adb + ['shell', *command], text=True, timeout=30).replace('\r', '')

    def check_foreground():
        if any('showing=true' in line for line in shell('dumpsys', 'window', 'policy').splitlines()):
            raise RuntimeError('Phone locked; unlock before continuing. No lock-screen input was sent.')
        active = [line for line in shell('dumpsys', 'activity', 'activities').splitlines()
                  if 'topResumedActivity' in line or 'mResumedActivity' in line]
        if not any(package in line for line in active):
            raise RuntimeError('Game left foreground; stopped before another launch.')

    check_foreground()
    device = {field: shell('getprop', prop).strip() for field, prop in {
        'model': 'ro.product.model', 'android': 'ro.build.version.release',
        'api': 'ro.build.version.sdk', 'build': 'ro.build.display.id',
    }.items()}
    info = shell('dumpsys', 'package', package)
    version = re.search(r'versionName=(\S+)', info).group(1)
    if re.search(r'flags=\[[^\]]*\bDEBUGGABLE\b', info):
        raise RuntimeError('Use a non-debuggable release APK for this measurement.')
    report = {
        'recorded_at': datetime.now(timezone.utc).isoformat(),
        'device': device, 'app': version,
        'metric': 'Android am start -S -W Activity cold launch',
        'scope_limit': 'Does not measure first-useful-Home interactivity or move/render latency.',
        'data_policy': 'Existing installation, game data and hosted identity retained.',
        'samples': [],
    }
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)

    def save():
        output.write_text(json.dumps(report, indent=2) + '\n')

    for index in range(args.samples):
        check_foreground()
        result = shell('am', 'start', '-S', '-W', '-n', package + '/.MainActivity')
        values = dict(re.findall(r'^(Status|LaunchState|TotalTime|WaitTime):\s*(\S+)', result, re.M))
        if values.get('Status') != 'ok' or values.get('LaunchState') != 'COLD':
            report['interrupted'] = 'Expected a successful COLD Activity launch.'
            save()
            raise RuntimeError(report['interrupted'])
        sample = {'run': index + 1, 'total_ms': int(values['TotalTime']), 'wait_ms': int(values['WaitTime'])}
        report['samples'].append(sample)
        save()
        print(f"Run {index + 1}/{args.samples}: Activity {sample['total_ms']} ms", flush=True)
        time.sleep(.5)
    ordered = sorted(sample['total_ms'] for sample in report['samples'])
    report['summary'] = {
        'count': len(ordered), 'minimum_ms': ordered[0], 'median_ms': statistics.median(ordered),
        'p95_nearest_rank_ms': ordered[math.ceil(.95 * len(ordered)) - 1],
        'maximum_ms': ordered[-1], 'activity_samples_at_most_3000_ms': sum(value <= 3000 for value in ordered),
    }
    save()
    print(json.dumps(report['summary']), flush=True)


if __name__ == '__main__':
    main()
