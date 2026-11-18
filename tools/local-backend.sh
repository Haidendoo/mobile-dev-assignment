#!/usr/bin/env bash
# Start the project's loopback-only stack and export the public app configuration.
set -euo pipefail
cd "$(dirname "$0")/.."
cli=${SUPABASE_CLI:-supabase}
if ! command -v "$cli" >/dev/null && [[ -x .toolchains/supabase/supabase ]]; then
  cli=.toolchains/supabase/supabase
fi
if ! command -v "$cli" >/dev/null; then
  echo 'Install Supabase CLI 2.75.0 or set SUPABASE_CLI to its executable.' >&2
  exit 1
fi
network=forest-sokoban-local
if ! docker network inspect "$network" >/dev/null 2>&1; then
  docker network create --opt com.docker.network.bridge.host_binding_ipv4=127.0.0.1 "$network" >/dev/null
fi
binding=$(docker network inspect --format '{{index .Options "com.docker.network.bridge.host_binding_ipv4"}}' "$network")
if [[ "$binding" != 127.0.0.1 ]]; then
  echo 'Expected the Forest Sokoban Docker network to bind local ports to 127.0.0.1.' >&2
  exit 1
fi
umask 077
mkdir -p .toolchains/supabase
"$cli" start --network-id "$network" -x postgres-meta,imgproxy,supavisor >/dev/null
"$cli" migration up --local >/dev/null
"$cli" status -o json | python3 -c '
import json, sys
from pathlib import Path
status = json.load(sys.stdin)
assert status["API_URL"] == "http://127.0.0.1:55321"
path = Path(".toolchains/supabase/emulator.json")
path.write_text(json.dumps({
    "SUPABASE_URL": "http://10.0.2.2:55321",
    "SUPABASE_PUBLISHABLE_KEY": status.get("PUBLISHABLE_KEY") or status["ANON_KEY"],
}) + "\n")
'
echo 'Local game API ready on 127.0.0.1:55321. Public emulator config is in .toolchains/supabase/emulator.json.'
