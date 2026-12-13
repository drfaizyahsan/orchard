.DEFAULT_GOAL := help
.PHONY: help install lint format typecheck test build check clean

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

install: ## Install Python and web dependencies, set up git hooks
	uv sync
	cd web && npm ci
	uv run pre-commit install

lint: ## Lint and format-check Python and web code, type-check both
	uv run ruff check .
	uv run ruff format --check .
	uv run mypy
	cd web && npm run lint
	cd web && npm run typecheck

format: ## Auto-format Python code and apply safe lint fixes
	uv run ruff format .
	uv run ruff check --fix .

typecheck: ## Type-check Python and web code
	uv run mypy
	cd web && npm run typecheck

test: ## Run Python and web tests
	uv run pytest
	cd web && npm test

build: ## Build the web app
	cd web && npm run build

check: lint test ## Everything CI runs

clean: ## Remove caches and build output
	rm -rf .mypy_cache .pytest_cache .ruff_cache web/dist web/coverage
	find . -type d -name __pycache__ -not -path "./.venv/*" -exec rm -rf {} +
