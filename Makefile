# HashScope Makefile
# Common development and CI tasks

# Python and pip commands (use python3 -m pip for portability)
PYTHON := python3
PIP := $(PYTHON) -m pip

.PHONY: help
help: ## Show this help message
	@echo "HashScope Development Commands"
	@echo "==============================="
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

# Testing
.PHONY: test
test: test-backend test-agents test-frontend ## Run all tests

.PHONY: test-backend
test-backend: ## Run backend tests
	cd backend && $(PYTHON) -m pytest -v

.PHONY: test-agents
test-agents: ## Run agent tests
	cd agents && $(PYTHON) -m pytest -v || echo "No agent tests yet"

.PHONY: test-frontend
test-frontend: ## Run frontend lint and build
	cd frontend && npm run lint && npm run build

.PHONY: test-docker
test-docker: ## Run tests in Docker
	docker compose run --rm backend $(PYTHON) -m pytest -v

# Coverage
.PHONY: coverage
coverage: coverage-backend coverage-agents ## Generate coverage reports

.PHONY: coverage-backend
coverage-backend: ## Generate backend coverage report
	cd backend && $(PYTHON) -m pytest --cov=hashscope --cov-report=html --cov-report=term
	@echo "Backend coverage report: backend/htmlcov/index.html"

.PHONY: coverage-agents
coverage-agents: ## Generate agent coverage report
	cd agents && $(PYTHON) -m pytest --cov=hashscope_agent --cov-report=html --cov-report=term || echo "No agent tests yet"
	@echo "Agent coverage report: agents/htmlcov/index.html"

# Code Quality
.PHONY: lint
lint: lint-python lint-frontend ## Run all linters

.PHONY: lint-python
lint-python: ## Run Python linters (ruff)
	$(PYTHON) -m ruff check backend/ agents/

.PHONY: lint-python-fix
lint-python-fix: ## Run Python linters with auto-fix
	$(PYTHON) -m ruff check --fix backend/ agents/

.PHONY: lint-frontend
lint-frontend: ## Run frontend linter
	cd frontend && npm run lint

.PHONY: lint-frontend-fix
lint-frontend-fix: ## Run frontend linter with auto-fix
	cd frontend && npm run lint -- --fix

.PHONY: typecheck
typecheck: ## Run type checking
	cd backend && $(PYTHON) -m mypy hashscope/
	cd agents && $(PYTHON) -m mypy hashscope_agent/

.PHONY: format
format: ## Format code (Python with ruff)
	$(PYTHON) -m ruff format backend/ agents/

# Security
.PHONY: security
security: security-python security-frontend ## Run security checks

.PHONY: security-python
security-python: ## Run Python security audit
	$(PYTHON) -m pip_audit -r backend/requirements.txt
	$(PYTHON) -m pip_audit -r agents/requirements.txt

.PHONY: security-frontend
security-frontend: ## Run npm security audit
	cd frontend && npm audit

# Docker
.PHONY: build
build: ## Build all Docker images
	docker compose build

.PHONY: build-backend
build-backend: ## Build backend Docker image
	docker compose build backend

.PHONY: build-frontend
build-frontend: ## Build frontend Docker image
	docker compose build frontend

.PHONY: build-agents
build-agents: ## Build agents Docker image
	docker compose build agents

.PHONY: up
up: ## Start all services
	docker compose up -d

.PHONY: down
down: ## Stop all services
	docker compose down

.PHONY: logs
logs: ## View logs from all services
	docker compose logs -f

.PHONY: ps
ps: ## Show running containers
	docker compose ps

# Installation
.PHONY: install
install: install-backend install-agents install-frontend ## Install all dependencies

.PHONY: install-backend
install-backend: ## Install backend dependencies
	cd backend && $(PIP) install -r requirements.txt

.PHONY: install-agents
install-agents: ## Install agent dependencies
	cd agents && $(PIP) install -r requirements.txt

.PHONY: install-frontend
install-frontend: ## Install frontend dependencies
	cd frontend && npm ci

.PHONY: install-dev
install-dev: ## Install development tools
	$(PIP) install ruff mypy pytest pytest-asyncio pytest-cov pip-audit pre-commit
	pre-commit install

# Cleanup
.PHONY: clean
clean: ## Clean build artifacts and caches
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name "*.egg-info" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".mypy_cache" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name "htmlcov" -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name ".coverage" -delete 2>/dev/null || true
	find . -type f -name "*.pyc" -delete 2>/dev/null || true
	cd frontend && rm -rf dist/ node_modules/.cache/ 2>/dev/null || true

.PHONY: clean-docker
clean-docker: ## Clean Docker containers and volumes
	docker compose down -v
	docker system prune -f

# CI Simulation
.PHONY: ci
ci: install-dev lint typecheck test ## Run full CI pipeline locally

.PHONY: ci-quick
ci-quick: lint test-backend test-frontend ## Run quick CI checks

.PHONY: pre-commit
pre-commit: ## Run pre-commit hooks on all files
	$(PYTHON) -m pre_commit run --all-files

# Development
.PHONY: dev-backend
dev-backend: ## Run backend in development mode
	cd backend && uvicorn hashscope.api.app:app --reload --host 0.0.0.0 --port 8000

.PHONY: dev-frontend
dev-frontend: ## Run frontend in development mode
	cd frontend && npm run dev

.PHONY: dev-agent
dev-agent: ## Run single agent in development mode
	cd agents && python -m hashscope_agent.main

# Documentation
.PHONY: docs
docs: ## Build documentation
	mkdocs build --strict

.PHONY: docs-serve
docs-serve: ## Serve documentation locally
	mkdocs serve

# Health Checks
.PHONY: health
health: ## Check if services are healthy
	@echo "Checking backend..."
	@curl -f http://localhost:8000/api/sessions || echo "Backend not responding"
	@echo "\nChecking frontend..."
	@curl -f http://localhost:3000 || echo "Frontend not responding"

.PHONY: status
status: ## Show comprehensive status
	@echo "=== Docker Status ==="
	@docker compose ps || echo "Docker Compose not running"
	@echo "\n=== Service Health ==="
	@make health
	@echo "\n=== Git Status ==="
	@git status --short
	@echo "\n=== Recent Commits ==="
	@git log --oneline -5

# Quick Start
.PHONY: quickstart
quickstart: install build up ## Quick start: install, build, and run everything
	@echo "\n=== HashScope Started ==="
	@echo "Backend API: http://localhost:8000"
	@echo "API Docs: http://localhost:8000/docs"
	@echo "Frontend: http://localhost:3000"
	@echo "\nRun 'make logs' to view logs"
	@echo "Run 'make down' to stop services"

# Default target
.DEFAULT_GOAL := help
