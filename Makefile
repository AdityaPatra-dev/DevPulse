.PHONY: help install uninstall run-local build up down ps logs test clean

help:
	@echo "DevPulse Project Management Commands:"
	@echo "  make install   - Run automated installer (checks ports, builds, starts, verifies health)"
	@echo "  make uninstall - Stop stack via uninstall script"
	@echo "  make run-local - Run locally with Python venv + SQLite (no Docker required)"
	@echo "  make build     - Build multi-stage Docker image"
	@echo "  make up        - Launch complete Compose stack (App, DB, Nginx, Prometheus, Grafana, cAdvisor, node_exporter)"
	@echo "  make down      - Stop Compose stack (preserves volumes)"
	@echo "  make ps        - Check container status"
	@echo "  make logs      - View real-time container logs"
	@echo "  make test      - Run pytest test suite inside local container/environment"
	@echo "  make clean     - Stop stack and remove all named volumes (resets database)"

install:
	./install.sh

uninstall:
	./uninstall.sh

run-local:
	./install.sh --local

build:
	docker compose build

up:
	docker compose up -d

down:
	docker compose down

ps:
	docker compose ps

logs:
	docker compose logs -f

test:
	docker build -t devpulse-test --target builder .
	docker run --rm -v "$(CURDIR):/workspace" -w /workspace devpulse-test /bin/bash -c "/opt/venv/bin/pip install -q pytest httpx && /opt/venv/bin/pytest -v tests/"

clean:
	docker compose down -v
