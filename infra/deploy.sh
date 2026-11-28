#!/usr/bin/env bash
# Upload the nc_* resources to the server. Usage: infra/deploy.sh nc_core nc_hello
# Doesn't restart the server; restart and edits to resources.load are separate steps.
set -euo pipefail
HOST="${OPEN77_HOST:-ubuntu@13.61.241.221}"
KEY="${OPEN77_KEY:-$HOME/.ssh/parastoo-aws}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)/open77-server/resources/gamemodes"
REMOTE=/opt/open77/resources/gamemodes
[ $# -gt 0 ] || { echo "usage: $0 <resource>..."; exit 1; }
for r in "$@"; do
  [[ "$r" =~ ^nc_[a-z0-9_]+$ ]] || { echo "only nc_* resources: $r"; exit 1; }
  [ -f "$ROOT/$r/open77.lua" ] || { echo "missing $ROOT/$r/open77.lua"; exit 1; }
done
# data/ (runtime files) is never overwritten
tar -C "$ROOT" --exclude='*/data/*.jsonl' -czf - "$@" | ssh -i "$KEY" -o BatchMode=yes "$HOST" \
  "sudo tar -C $REMOTE -xzf - && sudo chown -R open77:open77 $(printf "$REMOTE/%s " "$@") && echo uploaded: $*"
