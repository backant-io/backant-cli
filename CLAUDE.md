# CLAUDE.md - Agent Instructions for backant-cli

This file provides instructions for AI agents working on this codebase.

## Project Overview

- **Name**: backant-cli
- **Type**: Python CLI tool
- **Purpose**: Generate backant backend projects
- **Package Manager**: pip/setuptools
- **Entry Point**: `ant` command (`ant/cli.py`)

## CRITICAL: Pre-Commit and CI Workflow

**NEVER push without running local checks first.**

### Required Workflow for All Code Changes

```
1. Make changes
2. Run local checks: ./scripts/ci/run-checks.sh quick
3. Fix any issues: ./scripts/ci/run-checks.sh fix
4. Re-run checks until passing
5. Commit and push
```

### Local Check Commands

```bash
# Quick checks (ALWAYS run before committing)
./scripts/ci/run-checks.sh quick

# Full checks including tests
./scripts/ci/run-checks.sh all

# Auto-fix linting/formatting issues
./scripts/ci/run-checks.sh fix

# Specific checks
./scripts/ci/run-checks.sh lint     # Ruff linting only
./scripts/ci/run-checks.sh format   # Black formatting only
./scripts/ci/run-checks.sh test     # Pytest only
```

## Code Standards

### Python

- **Formatter**: Black (default settings)
- **Linter**: Ruff
- **Tests**: pytest
- **Source Location**: `ant/`

```bash
# Format
black ant/

# Lint
ruff check ant/ --fix

# Test
pytest -v
```

## Development Setup

```bash
# Install in editable mode with dev dependencies
pip install -e ".[dev]"

# Or install dev tools separately
pip install ruff black pytest
```

## Directory Structure

```
backant-cli/
├── ant/                    # Main package
│   ├── cli.py              # CLI entry point
│   ├── commands/           # CLI commands
│   └── utils/              # Utilities
├── scripts/
│   └── ci/
│       └── run-checks.sh   # Pre-commit checks
├── .github/workflows/      # CI/CD
│   ├── build-test.yml      # PR/push checks
│   └── publish.yml         # PyPI publishing
├── setup.py                # Package config
└── CLAUDE.md               # This file
```

## DO NOT

- Push without running `./scripts/ci/run-checks.sh quick`
- Skip linting/formatting checks
- Commit secrets or credentials

## DO

- Run local checks before every commit
- Use `./scripts/ci/run-checks.sh fix` to auto-fix issues
- Write tests for new functionality
- Keep commits focused and atomic
