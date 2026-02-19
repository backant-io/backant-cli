# Machine-Readable Output (`--report`)

The `--report` flag is a global flag that switches the CLI into machine mode. It is designed for AI agents and MCP servers that invoke the CLI as a subprocess and need to parse the result reliably.

```bash
ant --report generate api <project> --json <spec>
ant --report generate route <name>
ant --report generate subroute <route> <subroute>
```

## Behaviour

- **All human-readable output is suppressed.** No progress messages, no emoji, no warnings are printed to stdout during execution.
- **At the end of execution, a single JSON object is printed to stdout.** This is the only output the caller should read.
- Errors are captured in the `errors` array instead of being printed.

---

## JSON Schema

```json
{
  "status": "success" | "error",
  "project_path": "<string or null>",
  "files": ["<absolute path>", "..."],
  "errors": ["<error message>", "..."]
}
```

| Field | Type | Description |
|-------|------|-------------|
| `status` | `"success"` or `"error"` | `"error"` if the `errors` array is non-empty; otherwise `"success"` |
| `project_path` | string or `null` | Absolute path to the project or working directory. `null` if the operation failed before a path was established. |
| `files` | array of strings | Absolute paths of every **newly created** file. |
| `errors` | array of strings | All error or validation messages. Multiple errors may be present in a single response. |

---

## Files Populated Per Command

| Command | `project_path` | `files` |
|---------|----------------|---------|
| `ant generate api <name>` (no `--json`) | `<cwd>/<name>` | Empty (template copy, no individual file tracking) |
| `ant generate api <name> --json <spec>` | `<cwd>/<name>` | 4 files per route: `_route.py`, `_service.py`, `_repository.py`, `_model.py` |
| `ant generate route <name>` | `<cwd>` | 4 files: `_route.py`, `_service.py`, `_repository.py`, `_model.py` |
| `ant generate subroute <route> <sub>` | `<cwd>` | Empty — modifies existing files, does not create new ones |

---

## Examples

### Successful `ant --report generate api shop --json spec.json`

```json
{
  "status": "success",
  "project_path": "/home/user/projects/shop",
  "files": [
    "/home/user/projects/shop/api/routes/users_route.py",
    "/home/user/projects/shop/api/services/users_service.py",
    "/home/user/projects/shop/api/repositories/users_repository.py",
    "/home/user/projects/shop/api/models/Users_model.py",
    "/home/user/projects/shop/api/routes/products_route.py",
    "/home/user/projects/shop/api/services/products_service.py",
    "/home/user/projects/shop/api/repositories/products_repository.py",
    "/home/user/projects/shop/api/models/Products_model.py"
  ],
  "errors": []
}
```

### Successful `ant --report generate route users`

```json
{
  "status": "success",
  "project_path": "/home/user/projects/shop",
  "files": [
    "/home/user/projects/shop/api/routes/users_route.py",
    "/home/user/projects/shop/api/services/users_service.py",
    "/home/user/projects/shop/api/repositories/users_repository.py",
    "/home/user/projects/shop/api/models/Users_model.py"
  ],
  "errors": []
}
```

### Successful `ant --report generate subroute users profile`

```json
{
  "status": "success",
  "project_path": "/home/user/projects/shop",
  "files": [],
  "errors": []
}
```

Note: `files` is empty because `subroute` modifies existing files — it does not create new ones.

### Validation error

```json
{
  "status": "error",
  "project_path": null,
  "files": [],
  "errors": [
    "Error: Invalid route name 'my-route' (must be a valid Python identifier).",
    "Error: Invalid HTTP method 'PATCH' in route 'users' (must be GET, POST, PUT, or DELETE)."
  ]
}
```

### Directory already exists

```json
{
  "status": "error",
  "project_path": null,
  "files": [],
  "errors": [
    "Error: Directory 'shop' already exists."
  ]
}
```

### Invalid JSON input

```json
{
  "status": "error",
  "project_path": null,
  "files": [],
  "errors": [
    "Error: Invalid JSON format - Expecting value: line 1 column 1 (char 0)"
  ]
}
```

---

## Consuming the Output (Python Example)

```python
import subprocess
import json

result = subprocess.run(
    ["ant", "--report", "generate", "api", "my-shop", "--json", "spec.json"],
    capture_output=True,
    text=True
)

report = json.loads(result.stdout)

if report["status"] == "error":
    print("Generation failed:")
    for err in report["errors"]:
        print(f"  {err}")
else:
    print(f"Created project at: {report['project_path']}")
    print(f"Generated {len(report['files'])} files")
```
