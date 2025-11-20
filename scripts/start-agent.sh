#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "[+] Building agent image..."
docker compose build

echo "[+] Starting agent container..."
docker compose up -d

echo "[+] Running containers:"
docker ps

echo
echo "[✓] Agent container 'ai-agent' is up."
echo "    Attach with: docker exec -it ai-agent /bin/bash"
echo "    Workspace on host: $ROOT_DIR/workspace"
