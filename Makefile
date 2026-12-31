.ONESHELL:
SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c

COMPOSE ?= docker compose
PROJECT ?= fedi-chess
NODE_IMAGE := $(shell sed -n 's/^FROM \(.*\) AS build$$/\1/p' Dockerfile)
BUILD_IMAGE = $(or $(NODE_IMAGE),$(error the Dockerfile names no build stage))

.DEFAULT_GOAL := help

.PHONY: help build up down restart logs clean

help:
	@echo ""
	@echo "fedi-chess development commands"
	@echo ""
	@echo "  make build     Build the Docker image"
	@echo "  make up        Start the stack (detached)"
	@echo "  make down      Stop the stack"
	@echo "  make restart   Restart the stack"
	@echo "  make logs      Follow container logs"
	@echo "  make clean     Remove containers and volumes"
	@echo "  make e2e       Build the stack and wait for HTTP 200"
	@echo "  make test-e2e-volumes  The same, beside a stopped and a running stack"
	@echo "  make test-e2e-ports  Test that the stacks of that test take ports of their own"
	@echo "  make test-patch Test the dependency patch step of the build"
	@echo "  make test-fetch Test the upstream fetch step of the build"
	@echo "  make test-env  Test that .env stays out of git"
	@echo "  make test-args Test that the Dockerfile reads every build argument"
	@echo "  make test-health  Test the health check of the database"
	@echo "  make scan-gate Fail on a critical finding with a fix (needs trivy)"
	@echo "  make test-gate Test that gate (needs trivy)"
	@echo ""

# ------------------------------------------------------------
# Build image
# ------------------------------------------------------------
build:
	$(COMPOSE) build --pull

# ------------------------------------------------------------
# Start services
# ------------------------------------------------------------
up:
	$(COMPOSE) up -d

# ------------------------------------------------------------
# Stop services
# ------------------------------------------------------------
down:
	$(COMPOSE) down

restart:
	$(COMPOSE) down
	$(COMPOSE) up -d

# ------------------------------------------------------------
# Logs
# ------------------------------------------------------------
logs:
	$(COMPOSE) logs -f --tail=200

# ------------------------------------------------------------
# Clean everything (incl. volumes)
# ------------------------------------------------------------
clean:
	$(COMPOSE) down -v --remove-orphans

.PHONY: e2e
e2e:
	bash tests/e2e.sh

.PHONY: test-patch
test-patch:
	docker run --rm -v "$(CURDIR)/patch-dependencies.sh":/repo/patch-dependencies.sh:ro -v "$(CURDIR)/tests/patch-dependencies.sh":/repo/tests/patch-dependencies.sh:ro -v "$(CURDIR)/tests/registry.mjs":/repo/tests/registry.mjs:ro $(BUILD_IMAGE) bash /repo/tests/patch-dependencies.sh

.PHONY: test-fetch
test-fetch:
	docker run --rm -v "$(CURDIR)/fetch-upstream.sh":/repo/fetch-upstream.sh:ro -v "$(CURDIR)/tests/fetch-upstream.sh":/repo/tests/fetch-upstream.sh:ro $(BUILD_IMAGE) bash /repo/tests/fetch-upstream.sh

.PHONY: scan-gate
scan-gate:
	sh scan-gate.sh image fedi-chess:local

.PHONY: test-gate
test-gate:
	bash tests/scan-gate.sh

.PHONY: test-env
test-env:
	bash tests/env-file.sh

.PHONY: test-args
test-args:
	bash tests/build-args.sh

.PHONY: test-health
test-health:
	bash tests/postgres-health.sh

.PHONY: test-e2e-ports
test-e2e-ports:
	bash tests/e2e-ports.sh

.PHONY: test-e2e-volumes
test-e2e-volumes: test-e2e-ports
	bash tests/e2e-keeps-volumes.sh
