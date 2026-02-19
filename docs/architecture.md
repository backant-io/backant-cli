# Generated Backend Architecture

This document describes the structure and rules of a backant-generated Flask backend. Follow these rules when extending or modifying a generated project.

---

## Layer Overview

```
HTTP Request
     │
     ▼
┌─────────────┐
│   Route     │  Receives request, calls service, returns jsonify(response)
│  (Flask BP) │  Location: api/routes/<name>_route.py
└──────┬──────┘
       │
       ▼
┌─────────────┐
│   Service   │  Business logic. Calls repository. Never touches the DB directly.
│             │  Location: api/services/<name>_service.py
└──────┬──────┘
       │
       ▼
┌─────────────┐
│ Repository  │  All DB queries. Returns model instances. No business logic.
│             │  Location: api/repositories/<name>_repository.py
└──────┬──────┘
       │
       ▼
┌─────────────┐
│    Model    │  SQLAlchemy dataclass. Defines table schema. No methods.
│             │  Location: api/models/<Name>_model.py
└─────────────┘
```

**Rules:**
- Business logic goes in **services**. Do not put business logic in routes or repositories.
- DB queries go in **repositories**. Do not query the database from routes or services.
- Routes only call the service and return `jsonify()`. No logic, no imports from repositories.
- Models only define the table schema. No methods beyond what SQLAlchemy provides.

---

## File Locations

| Layer | Directory | Naming |
|-------|-----------|--------|
| Routes | `api/routes/` | `<name>_route.py` |
| Services | `api/services/` | `<name>_service.py` |
| Repositories | `api/repositories/` | `<name>_repository.py` |
| Models | `api/models/` | `<Name>_model.py` (capitalized) |
| Schemas | `api/schemas/` | `Post<Name>_schema.py` |
| Helpers | `api/helper/` | See below |
| Decorators | `api/decorators/` | `token_required.py` |
| AWS clients | `api/apis/aws/` | `AWSClient.py` |
| Startup | `api/startup/` | `Alchemy.py`, `Environment.py` |

---

## Application Factory

**File:** `api/app.py`

The Flask app is created via `create_app()`. On startup it:
1. Creates the Flask instance
2. Enables CORS (all origins, `Content-Type` header)
3. Calls `init_db()` — connects to PostgreSQL, creates all tables
4. Loads `.env` via `python-dotenv`
5. Registers all blueprints
6. Registers teardown: `db_session.remove()` is called after every request
7. Registers error handler: `APIException` → `jsonify(exception.to_dict()), status_code`
8. Registers `SIGTERM` handler for graceful shutdown

When `ant generate route <name>` runs, it injects two lines into `app.py`:
```python
from routes.<name>_route import <name>_bp    # after load_dotenv import
app.register_blueprint(<name>_bp)            # after load_dotenv()
```

---

## Database

**File:** `api/startup/Alchemy.py`

- **Engine**: `postgresql+psycopg2://<user>:<password>@<host>/<db>`
- **Session**: `scoped_session` — thread-safe, one session per thread
- **Base**: `declarative_base()` — all models inherit from this
- **`init_db()`**: Imports all model files (to register them with `Base.metadata`), then calls `Base.metadata.create_all(engine)`
- **`CLEAR_DB=True`**: Drops all tables before recreating — useful for development, dangerous in production

When `ant generate route <name>` runs, it injects into `init_db()`:
```python
import models.<Name>_model
```

**File:** `api/helper/DBSession.py`

The `DBSession` wrapper around `scoped_session` used by all repositories:

| Method | Description |
|--------|-------------|
| `execute(stmt)` | SELECT query; logs warning on error |
| `execute_commit(stmt)` | Execute + commit; rolls back on error |
| `add(item)` | INSERT + commit; rolls back on error |
| `delete(item)` | DELETE + commit; rolls back on error |
| `add_all(items)` | Bulk insert; rolls back on error |

Global singleton: `myDB = DBSession(db_session)` — injected into repositories.

---

## Models

Every generated model is a SQLAlchemy `@dataclass` with two base columns:

```python
@dataclass
class Users(Base):
    __tablename__ = "users"

    id: int = Column(Integer, primary_key=True)
    model: String = Column(String)
```

The `model` column is intentionally generic — replace it with real domain fields for production use.

---

## Repositories

Every repository inherits from `Repository`:

```python
class Repository:
    def __init__(self, db: DBSession, logger: Logger): ...
    def add(self, item): ...
    def add_all(self, items): ...
    def delete(self, item): ...
```

Generated repositories add:
- `get_by_id(id)` — fetch single record by primary key
- `add_<name>(model)` — create a new record
- `delete_<name>(id)` — delete a record by ID

All methods catch `IntegrityError` and re-raise after logging.

Instantiated at module level: `my<Name>Repository = <Name>Repository(myDB, myLogger)`

---

## Services

Services receive a repository via constructor injection:

```python
class UsersService:
    def __init__(self, users_repository: UsersRepository) -> None:
        self.users_repository = users_repository

    def get_users(self):
        return self.users_repository.get_by_id(...)  # call repo here
```

Instantiated at module level: `myUsersService = UsersService(myUsersRepository)`

---

## Schemas (Request Validation)

**File:** `api/schemas/`
**Library:** `marshmallow`

Used to validate request bodies on POST/PUT endpoints. The default schema:

```python
class PostDefaultSchema(Schema):
    model = fields.String(required=True)
```

To validate a request in a service:
```python
from helper.functions.validation_error import validation_error
from marshmallow import ValidationError

schema = PostDefaultSchema()
try:
    data = schema.load(request.get_json())
except ValidationError as e:
    raise validation_error(e)   # raises APIException(status_code=400)
```

---

## Error Handling

**File:** `api/helper/execution_tracking/APIException.py`

```python
raise APIException(status_code=404, message="User not found")
```

The Flask error handler in `app.py` catches `APIException` and returns:
```json
{"message": "User not found"}
```
with HTTP status 404.

Default values: `status_code=500`, `message="Ocurrió un error"`.

---

## Logging

**File:** `api/helper/execution_tracking/Logger.py`

Global singleton: `myLogger = Logger()`

```python
myLogger.info("Fetching users")
myLogger.warning("Cache miss")
myLogger.exception(e)
```

Output format: `2024-01-01 12:00:00 - INFO - UsersService::get_users<Fetching users>`

The logger automatically prepends the calling class and method name via `inspect.stack()`.

---

## Authentication

**File:** `api/decorators/token_required.py`

Two decorators are available:

```python
@users_bp.get("/me")
@token_required
def get_me():
    ...

@users_bp.get("/admin")
@role_required("admin")
def admin_only():
    ...
```

Both read the `Authorization` header and raise `APIException(status_code=401)` if missing. The JWT decoding logic is a placeholder — integrate with your auth provider (e.g. AWS Cognito via `flask-cognito`).

---

## Environment Variables

Loaded from `.env` at project root via `python-dotenv`. All defined in `api/startup/Environment.py`.

| Variable | Required | Description |
|----------|----------|-------------|
| `POSTGRES_USER` | Yes | PostgreSQL username |
| `POSTGRES_PASSWORD` | Yes | PostgreSQL password |
| `POSTGRES_DB` | Yes | PostgreSQL database name |
| `DB_URL` | Yes | PostgreSQL host (`postgres` in Docker, `localhost` for local) |
| `CLEAR_DB` | No | `"True"` drops and recreates all tables on startup |
| `FLASK_APP` | No | Flask app module (`app.py`) |
| `FLASK_ENV` | No | `development` or `production` |
| `TESTING` | No | `"True"` in test environment |
| `COGNITO_REGION` | No | AWS Cognito region |
| `COGNITO_USERPOOL_ID` | No | AWS Cognito User Pool ID |
| `COGNITO_APP_CLIENT_ID` | No | AWS Cognito App Client ID |
| `S3_ACCESS_KEY` | No | AWS S3 access key |
| `S3_SECRET_KEY` | No | AWS S3 secret key |

Default `.env` values (development):
```
POSTGRES_USER=postgres
POSTGRES_PASSWORD=test
POSTGRES_DB=postgres
DB_URL=postgres
CLEAR_DB=False
TESTING=True
```

---

## Docker

### Development (`docker-compose.yml`)

```bash
docker-compose up
```

Starts two containers:
- `postgres` — PostgreSQL on port `5432`
- `flask_backend` — Flask via gunicorn on port `5000`

The backend starts with `CLEAR_DB=False` from `.env` — tables are preserved between restarts.

### Production (`docker-compose-prod.yml`)

```bash
docker-compose -f docker-compose-prod.yml up
```

Starts only `flask_backend`. Uses a pre-built image from ECR. No local PostgreSQL — connects to an external managed database. Update the `image:` field with your ECR repository URL.

### Dockerfile Defaults

The `Dockerfile` sets `CLEAR_DB=True` by default, meaning a fresh container build will **drop and recreate all tables**. Override this in `docker-compose.yml`:
```yaml
environment:
  CLEAR_DB: "False"
```

### Gunicorn Configuration

```
gunicorn --log-level debug --timeout 0 -k gthread --workers 4 --bind 0.0.0.0:5000 app:create_app()
```

- 4 gthread workers
- No request timeout
- Port 5000

---

## Generated Project Directory Structure

```
<project_name>/
├── .env                          # Local dev environment variables
├── .gitignore
├── docker-compose.yml            # Dev: Flask + PostgreSQL
├── docker-compose-prod.yml       # Prod: Flask only (ECR image)
├── Dockerfile
├── requirements.txt
├── pylintrc
├── README.md
└── api/
    ├── app.py                    # Flask application factory
    ├── __init__.py
    ├── startup/
    │   ├── Alchemy.py            # SQLAlchemy engine, session, init_db()
    │   └── Environment.py        # os.environ.get() for all env vars
    ├── models/
    │   └── Default_model.py      # Base model template
    ├── repositories/
    │   ├── Repository.py         # Base repository class
    │   └── default_repository.py
    ├── routes/
    │   └── default_route.py      # GET / → "Your backant backend is working"
    ├── services/
    │   └── default_service.py
    ├── schemas/
    │   └── PostDefault_schema.py # Base marshmallow schema
    ├── helper/
    │   ├── DBSession.py          # SQLAlchemy session wrapper
    │   └── execution_tracking/
    │       ├── APIException.py
    │       └── Logger.py
    │   └── functions/
    │       ├── extract_fields.py
    │       ├── validation_error.py
    │       └── update_dict.py
    ├── decorators/
    │   └── token_required.py
    └── apis/
        └── aws/
            └── AWSClient.py
```
