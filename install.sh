#!/usr/bin/env bash
set -euo pipefail

# DevPulse One-Command Installer
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/AdityaPatra-dev/DevPulse/main/install.sh | bash
#   ./install.sh [--minimal | --local] [--port 8088] [--dir ~/DevPulse] [-y]

REPO_URL="${DEVPULSE_REPO_URL:-https://github.com/AdityaPatra-dev/DevPulse.git}"
VERSION="${DEVPULSE_VERSION:-main}"
INSTALL_DIR="${DEVPULSE_DIR:-$HOME/DevPulse}"
MODE="full" # full | minimal | local
CUSTOM_PORT=""
NON_INTERACTIVE=false

# Colors (disabled if not a TTY)
if [[ -t 1 ]]; then
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[1;33m'
  BLUE='\033[0;34m'
  BOLD='\033[1m'
  NC='\033[0m'
else
  RED='' GREEN='' YELLOW='' BLUE='' BOLD='' NC=''
fi

info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[OK]${NC} $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*" >&2; }

usage() {
  cat <<EOF
DevPulse Installer

Usage:
  ./install.sh [OPTIONS]

Options:
  --minimal         Start core stack only (App + PostgreSQL + Nginx, no monitoring)
  --local           Run locally with Python venv + SQLite (no Docker required)
  --port <PORT>     HTTP port for DevPulse (default: 80 for Docker, 8000 for --local)
  --dir <PATH>      Install directory when run remotely (default: ~/DevPulse)
  --version <REF>   Git branch or release tag to install (default: main)
  -y, --yes         Non-interactive mode (accept defaults)
  -h, --help        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --minimal)  MODE="minimal"; shift ;;
    --local)    MODE="local"; shift ;;
    --port)     CUSTOM_PORT="${2:-}"; shift 2 ;;
    --dir)      INSTALL_DIR="${2:-}"; shift 2 ;;
    --version)  VERSION="${2:-}"; shift 2 ;;
    -y|--yes)   NON_INTERACTIVE=true; shift ;;
    -h|--help)  usage; exit 0 ;;
    *)          error "Unknown option: $1"; usage; exit 1 ;;
  esac
done

echo -e "${BOLD}==========================================${NC}"
echo -e "${BOLD}   DevPulse — Automated Setup & Launch    ${NC}"
echo -e "${BOLD}==========================================${NC}"
echo

# 1. Ensure we are inside a DevPulse repository, or clone/download it
if [[ -f "docker-compose.yml" && -d "app" ]]; then
  WORK_DIR="$(pwd)"
  info "Detected existing DevPulse repository at: ${WORK_DIR}"
else
  info "DevPulse source not found in current directory."
  if ! command -v git >/dev/null 2>&1; then
    error "git is required to clone DevPulse. Please install git and re-run."
    exit 1
  fi

  if [[ -d "${INSTALL_DIR}/.git" ]]; then
    info "Updating existing installation at ${INSTALL_DIR}..."
    git -C "${INSTALL_DIR}" fetch --tags --quiet
    git -C "${INSTALL_DIR}" checkout "${VERSION}" --quiet
    git -C "${INSTALL_DIR}" pull --ff-only --quiet || true
  else
    info "Cloning DevPulse (${VERSION}) into ${INSTALL_DIR}..."
    git clone --branch "${VERSION}" --depth 1 "${REPO_URL}" "${INSTALL_DIR}"
  fi
  WORK_DIR="${INSTALL_DIR}"
  cd "${WORK_DIR}"
fi

# Helper: check if a TCP port is free
is_port_free() {
  local port="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c "
import socket, sys
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
try:
    s.bind(('0.0.0.0', int(sys.argv[1])))
    s.close()
    sys.exit(0)
except OSError:
    sys.exit(1)
" "$port" 2>/dev/null
    return $?
  elif command -v ss >/dev/null 2>&1; then
    ! ss -tuln | grep -qE "[:.]${port}[[:space:]]"
    return $?
  fi
  return 0
}

# Helper: upsert key=value in .env
set_env_var() {
  local key="$1"
  local val="$2"
  if grep -qE "^${key}=" .env 2>/dev/null; then
    sed -i.bak "s|^${key}=.*|${key}=${val}|" .env && rm -f .env.bak
  else
    echo "${key}=${val}" >> .env
  fi
}

# 2. Local Python + SQLite Mode (No Docker required)
if [[ "${MODE}" == "local" ]]; then
  info "Setting up DevPulse in local Python mode (SQLite)..."
  if ! command -v python3 >/dev/null 2>&1; then
    error "python3 is required for --local mode."
    exit 1
  fi

  PORT="${CUSTOM_PORT:-8000}"
  if ! is_port_free "${PORT}"; then
    warn "Port ${PORT} is already in use."
    PORT=8088
    while ! is_port_free "${PORT}"; do PORT=$((PORT + 1)); done
    info "Selected available port: ${PORT}"
  fi

  if [[ ! -d ".venv" ]]; then
    info "Creating Python virtual environment (.venv)..."
    python3 -m venv .venv
  fi

  info "Installing Python dependencies..."
  .venv/bin/pip install --upgrade pip --quiet
  .venv/bin/pip install -r requirements.txt --quiet

  export DATABASE_URL="sqlite:///./devpulse.db"
  export ENVIRONMENT="development"

  success "Dependencies installed!"
  echo
  info "Starting DevPulse on http://localhost:${PORT} ..."
  echo -e "  ${BOLD}Web Dashboard:${NC} http://localhost:${PORT}"
  echo -e "  ${BOLD}Swagger Docs:${NC}  http://localhost:${PORT}/docs"
  echo -e "  ${BOLD}Health Check:${NC}  http://localhost:${PORT}/healthz"
  echo
  exec .venv/bin/uvicorn app.main:app --host 0.0.0.0 --port "${PORT}"
fi

# 3. Docker Mode (full or minimal)
if ! command -v docker >/dev/null 2>&1; then
  error "Docker is not installed. Install Docker Desktop / Docker Engine or run: ./install.sh --local"
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  error "Docker daemon is not running (or current user lacks permission). Start Docker and try again."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  error "Docker Compose v2 ('docker compose') is required."
  exit 1
fi

# 4. Prepare .env
if [[ ! -f ".env" ]]; then
  if [[ -f ".env.example" ]]; then
    cp .env.example .env
    success "Created .env from .env.example"
  else
    error ".env.example not found."
    exit 1
  fi
else
  info "Using existing .env configuration."
fi

# 5. Resolve HTTP port (handle port 80 conflicts or rootless Docker)
if [[ -n "${CUSTOM_PORT}" ]]; then
  NGINX_PORT="${CUSTOM_PORT}"
else
  # Read from .env if already set, else default 80
  NGINX_PORT="$(grep -E '^NGINX_PORT=' .env 2>/dev/null | tail -n1 | cut -d'=' -f2 || true)"
  NGINX_PORT="${NGINX_PORT:-80}"

  IS_ROOTLESS=false
  if docker info --format '{{.SecurityOptions}}' 2>/dev/null | grep -q 'rootless'; then
    IS_ROOTLESS=true
  fi

  if [[ "${NGINX_PORT}" -lt 1024 && "${IS_ROOTLESS}" == "true" ]]; then
    warn "Rootless Docker detected; privileged port ${NGINX_PORT} cannot be bound without sysctl."
    NGINX_PORT=8088
  elif ! is_port_free "${NGINX_PORT}"; then
    warn "Port ${NGINX_PORT} is already in use on this host."
    NGINX_PORT=8088
    while ! is_port_free "${NGINX_PORT}"; do NGINX_PORT=$((NGINX_PORT + 1)); done
  fi
fi

set_env_var "NGINX_PORT" "${NGINX_PORT}"
info "Configured HTTP entrypoint port: ${NGINX_PORT}"

# 6. Launch Docker Compose stack
echo
if [[ "${MODE}" == "minimal" ]]; then
  info "Starting DevPulse core stack (PostgreSQL, FastAPI App, Nginx)..."
  docker compose up -d --build postgres app nginx
else
  info "Starting full DevPulse stack (App, PostgreSQL, Nginx, Prometheus, Grafana, cAdvisor, node_exporter)..."
  docker compose up -d --build
fi

# 7. Wait for /healthz
echo
info "Waiting for DevPulse healthcheck at http://localhost:${NGINX_PORT}/healthz ..."
HEALTH_OK=false
for _ in $(seq 1 30); do
  if command -v curl >/dev/null 2>&1; then
    if curl -fsS "http://localhost:${NGINX_PORT}/healthz" >/dev/null 2>&1; then
      HEALTH_OK=true
      break
    fi
  elif command -v python3 >/dev/null 2>&1; then
    if python3 -c "import urllib.request; urllib.request.urlopen('http://localhost:${NGINX_PORT}/healthz', timeout=2)" >/dev/null 2>&1; then
      HEALTH_OK=true
      break
    fi
  fi
  sleep 2
done

echo
if [[ "${HEALTH_OK}" == "true" ]]; then
  success "DevPulse is up and healthy!"
else
  warn "DevPulse containers started, but /healthz did not respond within 60s. Check 'docker compose logs -f'."
fi

BASE_URL="http://localhost"
if [[ "${NGINX_PORT}" != "80" ]]; then
  BASE_URL="http://localhost:${NGINX_PORT}"
fi

echo
echo -e "${BOLD}==========================================${NC}"
echo -e "${GREEN}${BOLD}   DevPulse is Ready!                     ${NC}"
echo -e "${BOLD}==========================================${NC}"
echo -e "  ${BOLD}Web Dashboard:${NC}  ${BASE_URL}"
echo -e "  ${BOLD}Swagger API:${NC}    ${BASE_URL}/docs"
echo -e "  ${BOLD}Health Check:${NC}   ${BASE_URL}/healthz"
echo -e "  ${BOLD}Metrics:${NC}        ${BASE_URL}/metrics"
if [[ "${MODE}" == "full" ]]; then
  echo -e "  ${BOLD}Prometheus:${NC}     http://localhost:9090"
  echo -e "  ${BOLD}Grafana:${NC}        http://localhost:3000  (admin / devpulse_admin)"
  echo -e "  ${BOLD}cAdvisor:${NC}       http://localhost:8080"
  echo -e "  ${BOLD}node_exporter:${NC}  http://localhost:9100/metrics"
fi
echo
echo -e "  Manage stack: ${BOLD}cd ${WORK_DIR} && docker compose ps${NC}"
echo -e "  Stop stack:   ${BOLD}cd ${WORK_DIR} && ./uninstall.sh${NC}"
echo
