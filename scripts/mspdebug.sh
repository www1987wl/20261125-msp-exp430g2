#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."

root="$PWD/.tools/ubuntu"
if [[ -n "${LD_LIBRARY_PATH:-}" ]]; then
    export LD_LIBRARY_PATH="$root/usr/lib/x86_64-linux-gnu:$LD_LIBRARY_PATH"
else
    export LD_LIBRARY_PATH="$root/usr/lib/x86_64-linux-gnu"
fi
exec "$root/usr/bin/mspdebug" -n "$@"
