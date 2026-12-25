#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created root .env. Set a unique DB_PASSWORD before continuing."
fi

docker compose build setup
docker compose up -d postgres redis
LOCAL_UID="$(id -u)" LOCAL_GID="$(id -g)" docker compose --profile bootstrap run --rm setup
docker compose up -d

echo
echo "Application: http://localhost:${APP_PORT:-8080}"
echo "Vite:        http://localhost:${VITE_PORT:-5173}"
echo "Reverb:      ws://localhost:${REVERB_PORT:-6001}"
