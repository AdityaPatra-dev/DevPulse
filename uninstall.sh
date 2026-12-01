#!/usr/bin/env bash
set -euo pipefail

# DevPulse Uninstaller
# Usage: ./uninstall.sh [--purge]

PURGE=false
if [[ "${1:-}" == "--purge" ]]; then
  PURGE=true
elif [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: ./uninstall.sh [--purge]"
  echo "  --purge   Also remove Docker volumes (PostgreSQL, Prometheus, Grafana data)"
  exit 0
fi

if [[ ! -f "docker-compose.yml" ]]; then
  echo "Error: Run this script from the DevPulse repository directory." >&2
  exit 1
fi

if [[ "${PURGE}" == "true" ]]; then
  echo "Stopping DevPulse stack and removing all data volumes..."
  docker compose down -v
else
  echo "Stopping DevPulse stack (preserving data volumes)..."
  docker compose down
fi

echo "DevPulse stopped."
