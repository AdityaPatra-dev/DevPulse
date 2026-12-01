# Changelog

All notable changes to **DevPulse** will be documented in this file.

## [v1.0.0] - 2026-12-01

### Added
- **FastAPI Backend (`app/`):** Service registry (`/services`), incident management (`/incidents`), database-backed healthcheck (`/healthz`), and static Web Dashboard UI (`/`).
- **Observability Stack (`monitoring/`):** Custom Prometheus middleware (`http_requests_total`, `http_request_duration_seconds` at `/metrics`), auto-provisioned Grafana dashboards & `DevPulseApplicationDown` alert rule, cAdvisor, and `node_exporter`.
- **Multi-Stage Containerization:** Hardened `python:3.12-slim-bookworm` runtime image running as non-root `appuser` (`UID 10001`) with OCI labels and native `HEALTHCHECK`.
- **One-Command Installer (`install.sh`, `uninstall.sh`):**
  - Supports remote one-line install (`curl -fsSL ... | bash`) and local execution (`./install.sh`).
  - Automatic port conflict & rootless Docker detection (`NGINX_PORT` auto-fallback).
  - `--minimal` mode (App + PostgreSQL + Nginx only) and `--local` mode (Python venv + SQLite, no Docker required).
- **CI/CD & Release Automation (`.github/workflows/`):** Automated `flake8` + `pytest` quality gates, GHCR image publishing, and tagged GitHub Releases (`v*.*.*`).
