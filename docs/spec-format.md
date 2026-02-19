# API Spec Format

The spec file is a JSON document passed to `ant generate api <name> --json <file>`. It describes the full API structure to generate in one shot.

A golden sample covering every supported feature is at:
```
ant/commands/spec_example_full.json
```

---

## Top-Level Structure

```json
{
  "project": { ... },
  "routes": { ... }
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `routes` | object | **Yes** | Map of route names to route configs. Cannot be empty. |
| `project` | object | No | Metadata. Currently only `description` is used (printed in `--verbose` mode). |

---

## Route Object

```json
"<route_name>": {
  "type": "GET",
  "mock": <any JSON value>,
  "subroutes": { ... }
}
```

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `type` | string | No | `"GET"` | HTTP method for the root `GET /<route>` endpoint. |
| `mock` | any | No | `null` | Any JSON value. Returned directly from `get_<route>()` in the service. If omitted, returns a placeholder string. |
| `subroutes` | object | No | `null` | Map of subroute names to subroute configs. |

---

## Subroute Object

```json
"<subroute_name>": {
  "type": "POST",
  "mock": <any JSON value>
}
```

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `type` | string | No | `"GET"` | HTTP method for the `/<route>/<subroute>` endpoint. |
| `mock` | any | No | `null` | Any JSON value. Returned from the generated service method. |

---

## Allowed HTTP Methods

`GET`, `POST`, `PUT`, `DELETE`

Values are case-insensitive at parse time and normalized to uppercase internally.

---

## Naming Rules

Route and subroute names must be **valid Python identifiers**:
- Must start with a letter or underscore
- Can only contain letters, digits, and underscores
- No hyphens, spaces, or dots

```json
"users"      ✓ valid
"user_posts" ✓ valid
"my-route"   ✗ invalid — hyphens not allowed
"1users"     ✗ invalid — cannot start with digit
"my route"   ✗ invalid — spaces not allowed
```

---

## Validation Error Messages

When validation fails, errors are printed (or returned in `errors[]` in `--report` mode) with the following exact formats. These are designed to be self-correctable by an AI.

| Condition | Error Message |
|-----------|---------------|
| Input is not a JSON object | `Error: Spec must be a JSON object.` |
| Missing `routes` key | `Error: Key 'routes' missing at top level.` |
| `routes` is not an object | `Error: 'routes' must be an object.` |
| `routes` is empty | `Error: 'routes' cannot be empty.` |
| Invalid route name | `Error: Invalid route name '<name>' (must be a valid Python identifier).` |
| Route config is not an object | `Error: Route '<name>' configuration must be an object.` |
| Invalid HTTP method on route | `Error: Invalid HTTP method '<method>' in route '<name>' (must be GET, POST, PUT, or DELETE).` |
| `subroutes` is not an object | `Error: 'subroutes' in route '<name>' must be an object.` |
| Invalid subroute name | `Error: Invalid subroute name '<sub>' in route '<name>' (must be a valid Python identifier).` |
| Subroute config is not an object | `Error: Subroute '<route>/<sub>' configuration must be an object.` |
| Invalid HTTP method on subroute | `Error: Invalid HTTP method '<method>' in subroute '<route>/<sub>' (must be GET, POST, PUT, or DELETE).` |

Multiple errors are collected and returned together — all validation runs before exiting.

---

## Full Annotated Example

```json
{
  "project": {
    "description": "E-commerce backend"
  },
  "routes": {

    "users": {
      "type": "GET",
      "mock": [
        {"id": 1, "name": "Alice", "email": "alice@example.com"},
        {"id": 2, "name": "Bob",   "email": "bob@example.com"}
      ],
      "subroutes": {

        "profile": {
          "type": "GET",
          "mock": {"id": 1, "bio": "Software engineer", "avatar": "https://example.com/avatar.jpg"}
        },

        "create": {
          "type": "POST",
          "mock": {"id": 3, "name": "Charlie", "email": "charlie@example.com"}
        },

        "update": {
          "type": "PUT",
          "mock": {"id": 1, "name": "Alice Updated"}
        },

        "remove": {
          "type": "DELETE",
          "mock": {"deleted": true, "id": 1}
        }
      }
    },

    "products": {
      "type": "GET",
      "mock": [
        {"id": 1, "name": "Widget", "price": 9.99, "stock": 100}
      ],
      "subroutes": {
        "detail": {
          "type": "GET",
          "mock": {"id": 1, "name": "Widget", "description": "A useful widget"}
        },
        "create": {
          "type": "POST",
          "mock": {"id": 2, "name": "Gizmo", "price": 14.99}
        }
      }
    },

    "orders": {
      "type": "GET",
      "subroutes": {
        "items":  {"type": "GET"},
        "submit": {"type": "POST"}
      }
    },

    "health": {
      "type": "GET",
      "mock": {"status": "ok", "uptime": 99.9}
    }

  }
}
```

### What this generates

| Generated | Path | Method |
|-----------|------|--------|
| Route | `GET /users` | Returns mock user list |
| Subroute | `GET /users/profile` | Returns mock profile |
| Subroute | `POST /users/create` | Returns mock created user |
| Subroute | `PUT /users/update` | Returns mock updated user |
| Subroute | `DELETE /users/remove` | Returns mock deletion result |
| Route | `GET /products` | Returns mock product list |
| Subroute | `GET /products/detail` | Returns mock product detail |
| Subroute | `POST /products/create` | Returns mock created product |
| Route | `GET /orders` | Returns placeholder string |
| Subroute | `GET /orders/items` | Returns placeholder string |
| Subroute | `POST /orders/submit` | Returns placeholder string |
| Route | `GET /health` | Returns mock health status |

---

## Minimal Valid Spec

```json
{
  "routes": {
    "health": {
      "type": "GET"
    }
  }
}
```

---

## Mock Data Tips

- `mock` can be any JSON value: object, array, string, number, boolean, or `null`
- Mock data is embedded directly in the generated service as a Python literal — it is not read from a file at runtime
- After generation, replace the mock with real repository calls
- If `mock` is omitted, the service returns `"Your <name> route is working!"` as a placeholder
