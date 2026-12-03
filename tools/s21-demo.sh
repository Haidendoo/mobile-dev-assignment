#!/usr/bin/env bash
# Build in WSL; use existing Windows ADB for the USB phone. Never clear app data.
set -euo pipefail
forest_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
forest_action="${1:-open}"
case "$forest_action" in
  build)
    source "$forest_root/tools/env-wsl.sh"
    cd "$forest_root/app"
    flutter --no-version-check build apk --release --dart-define-from-file=config/supabase.hosted.json
    cd "$forest_root"
    python3 tools/package-demo.py
    exit 0
    ;;
  devices|open|install) ;;
  *) echo 'Usage: bash tools/s21-demo.sh [devices|open|install|build] [APK path]' >&2; exit 2 ;;
esac
forest_adb="${FOREST_ADB:-}"
if [[ -z "$forest_adb" ]]; then
  shopt -s nullglob
  forest_candidates=(/mnt/c/Users/*/AppData/Local/Android/Sdk/platform-tools/adb.exe)
  if [[ ${#forest_candidates[@]} -eq 1 ]]; then
    forest_adb="${forest_candidates[0]}"
  elif command -v adb >/dev/null 2>&1; then
    forest_adb="$(command -v adb)"
  else
    echo 'Set FOREST_ADB to the existing Windows adb.exe path; no SDK download is needed.' >&2
    exit 1
  fi
fi
forest_port="${FOREST_ADB_PORT:-5067}"
forest_adb_args=("$forest_adb" -P "$forest_port")
if [[ "$forest_action" == devices ]]; then
  "${forest_adb_args[@]}" devices
  exit 0
fi
forest_device="${FOREST_DEVICE_ID:-}"
if [[ -z "$forest_device" ]]; then
  forest_devices=()
  while read -r forest_id forest_state _; do
    forest_state="${forest_state//$'\r'/}"
    if [[ "$forest_state" == device && "$forest_id" != emulator-* ]]; then
      forest_devices+=("$forest_id")
    fi
  done < <("${forest_adb_args[@]}" devices)
  if [[ ${#forest_devices[@]} -ne 1 ]]; then
    echo 'Connect and unlock one USB phone, allow USB debugging, then retry.' >&2
    echo 'For multiple devices, set FOREST_DEVICE_ID explicitly. Use the devices command to inspect.' >&2
    exit 1
  fi
  forest_device="${forest_devices[0]}"
fi
forest_adb_args+=(-s "$forest_device")
if [[ "$forest_action" == install ]]; then
  forest_apk="${2:-}"
  if [[ -z "$forest_apk" ]]; then
    forest_apk="$(python3 - "$forest_root" <<'PY'
import json,sys
from pathlib import Path
root=Path(sys.argv[1]);p=root/'deliverables/a02/release.json'
if not p.exists():raise SystemExit('Run the build command first, or pass the APK path.')
print(root/json.loads(p.read_text())['apk'])
PY
)"
  fi
  [[ -f "$forest_apk" ]] || { echo 'APK file is missing; run build or pass its path.' >&2; exit 1; }
  if [[ "$forest_adb" == *.exe ]]; then forest_apk="$(wslpath -w "$(realpath "$forest_apk")")"; fi
  "${forest_adb_args[@]}" install -r "$forest_apk"
fi
"${forest_adb_args[@]}" shell am start -n edu.hcmut.forest_sokoban/.MainActivity
