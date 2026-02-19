# Getting Started

End-to-end walkthrough: install the CLI, scaffold a project, run it, and extend it.

---

## 1. Install the CLI

```bash
# From source (development)
pip install -e /path/to/backant-cli

# Verify
ant --help
```

---

## 2. Scaffold a Project

### Option A: Bare scaffold (empty project)

```bash
ant generate api my-api
cd my-api
```

This copies the base template — Flask app, Docker setup, default route — with no custom routes.

### Option B: Full project from a spec (recommended)

Create a spec file (or use the provided golden sample):

```bash
ant generate api my-api --json /path/to/backant-cli/ant/commands/spec_example_full.json
cd my-api
```

Validate first without generating any files:

```bash
ant generate api my-api --json my-spec.json --dry-run
```

See what's happening step by step:

```bash
ant generate api my-api --json my-spec.json --verbose
```

---

## 3. Configure Environment

The project ships with a `.env` file pre-populated for local Docker development:

```
POSTGRES_USER=postgres
POSTGRES_PASSWORD=test
POSTGRES_DB=postgres
DB_URL=postgres
CLEAR_DB=False
TESTING=True
```

For local development without Docker, set `DB_URL=localhost` and ensure PostgreSQL is running.

---

## 4. Run with Docker Compose

```bash
# From inside the project root
docker-compose up --build
```

This starts:
- PostgreSQL on `localhost:5432`
- Flask backend on `localhost:5000`

On first start, `init_db()` creates all tables automatically.

Test the default route:

```bash
curl http://localhost:5000/
# → "Your backant backend is working"
```

Test a generated route (if you used `--json`):

```bash
curl http://localhost:5000/users
curl http://localhost:5000/products
```

---

## 5. Add a Route to an Existing Project

Navigate into the project root, then:

```bash
# Basic route
ant generate route orders

# Route with mock data
ant generate route orders --mock '[{"id": 1, "status": "pending", "total": 49.99}]'
```

Rebuild and test:

```bash
docker-compose up --build
curl http://localhost:5000/orders
```

---

## 6. Add a Subroute

```bash
# GET subroute
ant generate subroute orders items

# POST subroute with mock
ant generate subroute orders create --type POST --mock '{"id": 2, "status": "created"}'
```

Test:

```bash
curl http://localhost:5000/orders/items
curl -X POST http://localhost:5000/orders/create -H "Content-Type: application/json" -d '{}'
```

---

## 7. Replace Mock Data with Real Logic

Mock data is embedded in the generated service. Open the service file and replace it:

**Before** (`api/services/orders_service.py`):
```python
def get_orders(self):
    mock_data = [{"id": 1, "status": "pending"}]
    return mock_data
```

**After**:
```python
def get_orders(self):
    return self.orders_repository.get_all_orders()
```

Then add `get_all_orders()` to the repository (`api/repositories/orders_repository.py`):
```python
def get_all_orders(self):
    stmt = select(Orders)
    return myDB.execute(stmt).scalars().all()
```

---

## 8. Use the Machine-Readable Output

For AI/MCP integration, use `--report` to get JSON output:

```bash
ant --report generate api shop --json my-spec.json
```

Output:
```json
{
  "status": "success",
  "project_path": "/home/user/shop",
  "files": [
    "/home/user/shop/api/routes/users_route.py",
    "..."
  ],
  "errors": []
}
```

On validation failure:
```json
{
  "status": "error",
  "project_path": null,
  "files": [],
  "errors": ["Error: Invalid route name 'my-route' (must be a valid Python identifier)."]
}
```

---

## 9. Production Deployment

Update `docker-compose-prod.yml` with your ECR image URL, then:

```bash
# Build and push to ECR (handled by GitHub Actions on push to main)
# or manually:
docker build -t my-backend .
docker tag my-backend <your-ecr-url>:latest
docker push <your-ecr-url>:latest

# Deploy
docker-compose -f docker-compose-prod.yml up -d
```

Make sure `CLEAR_DB=False` in your production `.env`.

---

## Common Errors

| Error | Cause | Fix |
|-------|-------|-----|
| `Error: Directory 'my-api' already exists.` | Project folder already exists | Delete it or use a different name |
| `Error: Route 'users' does not exist.` | Running `subroute` before `route` | Run `ant generate route users` first |
| `Error: Invalid route name 'my-route'` | Hyphens in route name | Use `my_route` instead |
| `JSON validation failed` | Malformed spec | Check error messages — each one points to the exact field |
| DB connection refused | PostgreSQL not running | Run `docker-compose up postgres` first, or check `DB_URL` |
| Tables not found | `init_db()` not called | Ensure `app.py` calls `init_db()` on startup |

---

## Quick Reference

```bash
# Scaffold
ant generate api <name>
ant generate api <name> --json <spec>
ant generate api <name> --json <spec> --dry-run
ant generate api <name> --json <spec> --verbose

# Add to existing project (run from project root)
ant generate route <name>
ant generate route <name> --mock '<json>'
ant generate subroute <route> <sub>
ant generate subroute <route> <sub> --type POST --mock '<json>'

# Machine output
ant --report generate api <name> --json <spec>
ant --report generate route <name>
```
