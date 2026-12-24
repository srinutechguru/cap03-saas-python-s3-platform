#!/usr/bin/env bash
set -euo pipefail

chmod +x scripts/*.sh
[[ ! -f .env && -f .env.example ]] && cp .env.example .env || true
echo "[OK] Script permissions set and .env checked."
