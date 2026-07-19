.DEFAULT_GOAL := help

install: ## Install dependencies
	{{INSTALL_COMMAND}}

dev: ## Run in watch/dev mode
	{{DEV_COMMAND}}

test: ## Run the test suite
	{{TEST_COMMAND}}

lint: ## Run the linter
	{{LINT_COMMAND}}

format: ## Auto-format the codebase
	{{FORMAT_COMMAND}}

build: ## Build the project
	{{BUILD_COMMAND}}

run: ## Run the project
	{{RUN_COMMAND}}

clean: ## Remove build artifacts
	{{CLEAN_COMMAND}}

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

.PHONY: install dev test lint format build run clean help
