#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORKSPACE="$ROOT_DIR/workspace"

echo "[!] This will delete ALL files inside: $WORKSPACE"
read -rp "Are you sure? (yes/no) " CONFIRM

if [[ "$CONFIRM" != "yes" ]]; then
  echo "Aborted."
  exit 1
fi

rm -rf "$WORKSPACE"/*
rm -rf "$WORKSPACE"/.[!.]* "$WORKSPACE"/..?* 2>/dev/null || true

echo "[+] Workspace cleared."
