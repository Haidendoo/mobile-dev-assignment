#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
cli=${SUPABASE_CLI:-.toolchains/supabase/supabase}
exec "$cli" functions serve submit-challenge --network-id forest-sokoban-local
