# MON-04: CLI Telemetry System (Opt-in)

## Context
You are an autonomous agent working on the **backant-cli** repository — a Python CLI tool (`ant` command) built with Click and Pydantic. Your task is to build an opt-in anonymous telemetry system using PostHog Python SDK.

## Repository Structure
- `ant/cli.py` — main CLI entry point (Click-based)
- `ant/commands/` — CLI subcommands
- `ant/utils/` — utility modules
- `setup.py` — package config (entry point: `ant=ant.cli:main`)
- `requirements.txt` — dependencies

## Instructions

### 1. Add PostHog Python SDK
- Add `posthog` to `requirements.txt`
- Update `setup.py` install_requires

### 2. First-Run Consent Prompt
- Show: "Help improve BackAnt by sharing anonymous usage data? (y/n)"
- Store consent in `~/.backant/config.json`
- Respect `DO_NOT_TRACK` env var

### 3. Anonymous Device ID
- Generate UUID, store in `~/.backant/config.json`
- Use `hashlib.sha256(machine_id + salt)` for PostHog `distinct_id`
- **NEVER send PII**

### 4. Create `ant/utils/telemetry.py`
Track events via PostHog Python SDK:
- `cli_installed` — first run
- `command_executed` — command name + success/failure only
- `api_generated` — first successful generation
- `error_occurred` — error type only, no stack traces
- `session_duration`
- `onboarding_completed`

### 5. Click Integration
- Add Click callback/decorator wrapping commands with telemetry
- Add `--no-telemetry` global flag
- Add `--privacy` flag that prints telemetry info

### 6. Async & Non-Blocking
- Use PostHog batching + `atexit` flush
- Never block CLI operation
- Silent fail on network errors

### 7. Privacy Documentation
- Create `docs/telemetry.md`
- Update README.md

## Acceptance Criteria
- [ ] First-run prompt works and saves preference
- [ ] `DO_NOT_TRACK` env var respected
- [ ] Events reach PostHog when consent given
- [ ] CLI performance unchanged (async, non-blocking)
- [ ] `--no-telemetry` and `--privacy` flags work
- [ ] Privacy docs written

## Guardrails
- **NO PII** — no file paths, project names, usernames, IPs, stack traces
- Must be opt-in, NOT opt-out
- Do NOT block CLI operations
- Do NOT modify existing command behavior
- Do NOT hardcode API keys
- This is **Python** — use `posthog` Python SDK
- Run existing tests before creating PR
