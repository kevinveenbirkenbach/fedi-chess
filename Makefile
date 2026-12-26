.ONESHELL:
SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c

COMPOSE ?= docker compose
PROJECT ?= fedi-chess
NODE_IMAGE := $(shell sed -n 's/^FROM \(.*\) AS build$$/\1/p' Dockerfile)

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
	@echo "  make test-patch Test the dependency patch step of the build"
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
	docker run --rm -v "$(CURDIR)/patch-dependencies.sh":/repo/patch-dependencies.sh:ro -v "$(CURDIR)/tests/patch-dependencies.sh":/repo/tests/patch-dependencies.sh:ro $(or $(NODE_IMAGE),$(error the Dockerfile names no build stage)) bash /repo/tests/patch-dependencies.sh
