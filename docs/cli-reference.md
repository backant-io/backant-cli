# CLI Reference

## Global Flags

```
ant [--report] <command>
```

| Flag | Description |
|------|-------------|
| `--report` | Suppress all human-readable output. Print a single JSON object to stdout at the end of execution. Designed for machine consumers (MCP servers, CI pipelines). See [report-output.md](./report-output.md). |
| `-h` / `--help` | Show help and exit. Available on every command and subcommand. |

---

## `ant generate route`

Generates a route, service, repository, and model inside an **existing** backant project directory.

```
ant generate route <name> [--mock <json_or_file>]
```

Run this from inside the generated project root (the directory that contains `api/`).

### Arguments

| Argument | Required | Description |
|----------|----------|-------------|
| `name` | Yes | Name of the resource (e.g. `users`, `products`). Lowercased internally. Must be a valid Python identifier. |

### Options

| Option | Required | Default | Description |
|--------|----------|---------|-------------|
| `--mock` | No | — | A raw JSON string or a path to a `.json` file. The generated service's `get_<name>()` method will return this data directly instead of a placeholder string. |

### Files Created

| File | Description |
|------|-------------|
| `api/routes/<name>_route.py` | Flask Blueprint registered at `/<name>` with a `GET ""` endpoint |
| `api/services/<name>_service.py` | Service class with `get_<name>()` method |
| `api/repositories/<name>_repository.py` | Repository class with `get_by_id`, `add_<name>`, `delete_<name>` |
| `api/models/<Name>_model.py` | SQLAlchemy dataclass model with `id` and `model` columns |

### Files Modified

| File | Change |
|------|--------|
| `api/startup/Alchemy.py` | Inserts `import models.<Name>_model` inside `init_db()` |
| `api/app.py` | Inserts blueprint import and `app.register_blueprint(<name>_bp)` |

### Examples

```bash
# Basic route
ant generate route users

# Route with inline mock data
ant generate route users --mock '{"users": [{"id": 1, "name": "Alice"}]}'

# Route with mock data from file
ant generate route users --mock mock_data.json

# Machine-readable output
ant --report generate route users --mock '{"status": "ok"}'
```

### Success Messages

```
Successfully generated route, service, repository, and model for 'users'!
Successfully generated route, service, repository, and model for 'users' with mock data!
```

---

## `ant generate subroute`

Adds a new endpoint to an **existing** route's blueprint, service, and repository. Accessible at `/<route>/<subroute>`.

```
ant generate subroute <route> <subroute> [--type GET|POST] [--mock <json_or_file>]
```

Run this from inside the generated project root.

### Arguments

| Argument | Required | Description |
|----------|----------|-------------|
| `route` | Yes | Name of the parent route that already exists (e.g. `users`) |
| `subroute` | Yes | Name of the new endpoint (e.g. `profile`, `create`) |

### Options

| Option | Required | Default | Description |
|--------|----------|---------|-------------|
| `--type` | No | `GET` | HTTP method. Accepted values: `GET`, `POST` (case-insensitive). |
| `--mock` | No | — | JSON string or file path. Injected as mock return value in the service method. |

### Files Modified

| File | Change |
|------|--------|
| `api/routes/<route>_route.py` | Appends new `@<route>_bp.get("/<subroute>")` or `@<route>_bp.post("/<subroute>")` handler |
| `api/services/<route>_service.py` | Inserts `get_<subroute>()` (GET) or `create_<subroute>(data)` (POST) before the service singleton |
| `api/repositories/<route>_repository.py` | Inserts `get_<subroute>()` (GET) or `add_<subroute>(data)` (POST) before the repository singleton |

### Pre-Conditions

The parent route's three files must already exist. If any are missing, the command exits with an error:

```
Error: Route 'users' does not exist. Please generate the main route first using: ant generate route users
Error: Service file for 'users' does not exist.
Error: Repository file for 'users' does not exist.
```

### Duplicate Detection

If the target method already exists in a file, a warning is printed and that file is left unchanged:

```
Warning: Subroute 'profile' already exists in api/routes/users_route.py
Warning: Method 'get_profile' already exists in api/services/users_service.py
Warning: Method 'get_profile' already exists in api/repositories/users_repository.py
```

### Examples

```bash
# GET subroute
ant generate subroute users profile

# POST subroute
ant generate subroute users create --type POST

# POST with mock response
ant generate subroute users create --type POST --mock '{"id": 3, "name": "Charlie"}'

# GET with mock data from file
ant generate subroute orders items --mock items.json
```

### Success Messages

```
Successfully generated GET subroute 'profile' for route 'users'!
Successfully generated POST subroute 'create' for route 'users' with mock data!
```

---

## `ant generate api`

Scaffolds a complete backant project. With `--json`, generates all routes and subroutes from a spec file in one shot.

```
ant generate api <project_name> [--json <json_or_file>] [--verbose] [--dry-run]
```

Run this from the directory where you want the project folder created.

### Arguments

| Argument | Required | Description |
|----------|----------|-------------|
| `project_name` | Yes | Name of the directory to create (e.g. `my-api`, `shop`) |

### Options

| Option | Required | Default | Description |
|--------|----------|---------|-------------|
| `--json` | No | — | JSON string or path to a spec file. Generates a full API from the spec. If omitted, only the base template is copied. |
| `--verbose` / `-v` | No | False | Print step-by-step progress. Has no effect in `--report` mode. |
| `--dry-run` | No | False | Validate the JSON spec and show what would be generated without creating any files. |

### Mode 1: Bare Scaffold (no `--json`)

Copies the base template to `./<project_name>/`. No routes are generated beyond the default template.

```bash
ant generate api my-api
```

### Mode 2: Full Generation (`--json`)

Parses and validates the spec, copies the base template, then generates all routes and subroutes defined in the spec.

```bash
ant generate api shop --json api-spec.json
ant generate api shop --json '{"routes": {"products": {"type": "GET"}}}'
```

### Dry Run

Validates the spec and prints a summary without writing anything:

```
DRY RUN: Would generate project 'shop' with:
   2 main routes:
      - users (GET) (with mock data)
      - products (GET)
   3 subroutes:
      - users/profile (GET)
      - users/create (POST) (with mock data)
      - products/detail (GET)
Dry run completed - no files were created
```

### Error Cases

```
Error: Directory 'shop' already exists.
Error: Template directory '<path>' does not exist.
JSON validation failed:
   - Error: Invalid route name 'my-route' (must be a valid Python identifier).
   - Error: Invalid HTTP method 'PATCH' in route 'users' (must be GET, POST, PUT, or DELETE).
```

### Examples

```bash
# Bare scaffold
ant generate api my-api

# From spec file, verbose
ant generate api ecommerce --json api-spec.json --verbose

# Dry run to validate spec without generating
ant generate api ecommerce --json api-spec.json --dry-run

# Machine-readable full generation
ant --report generate api shop --json api-spec.json
```

### Success Messages

```
Successfully created new project 'my-api'
Successfully generated API project 'shop' from JSON!
   Generated: 3 routes, 5 subroutes
```

---

## Naming Conventions

The CLI applies consistent transforms to the input name throughout all generated code:

| Transform | Example input: `users` | Used for |
|-----------|----------------------|----------|
| `.lower()` | `users` | Filenames, URL prefix, blueprint name, table name, variable names |
| `.capitalize()` | `Users` | Class names, model filename |

### Generated Identifiers

| Identifier | Pattern | Example |
|-----------|---------|---------|
| Route file | `api/routes/<lower>_route.py` | `api/routes/users_route.py` |
| Service file | `api/services/<lower>_service.py` | `api/services/users_service.py` |
| Repository file | `api/repositories/<lower>_repository.py` | `api/repositories/users_repository.py` |
| Model file | `api/models/<Cap>_model.py` | `api/models/Users_model.py` |
| Blueprint variable | `<lower>_bp` | `users_bp` |
| Blueprint URL prefix | `/<lower>` | `/users` |
| DB table name | `<lower>` | `users` |
| Service class | `<Cap>Service` | `UsersService` |
| Repository class | `<Cap>Repository` | `UsersRepository` |
| Model class | `<Cap>` | `Users` |
| Service singleton | `my<Cap>Service` | `myUsersService` |
| Repository singleton | `my<Cap>Repository` | `myUsersRepository` |
