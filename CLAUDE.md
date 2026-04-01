# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository layout

- `server/`: FastAPI backend. `server/app/main.py` mounts separate admin and client routers at `/api/v1/admin` and `/api/v1/client`.
- `client/flutter_app/`: cross-platform Flutter client. `client/flutter_app/lib/main.dart` creates a local AIDE data-home before the app starts.
- `web_admin/`: Vue 3 + Vite admin SPA.
- `infra/`: local MySQL/Redis/Nginx stack.
- `docs/`: short architecture, API, deploy, and client encoding notes.

There is no root workspace toolchain; install and run each subsystem from its own directory.

## Common commands

### Infra (from repo root)

- Start local services: `docker compose -f infra/docker-compose.yml up -d`
- Stop local services: `docker compose -f infra/docker-compose.yml down`

### Backend (`server/`)

- Install package: `python -m pip install -e .`
- Dev server: `uvicorn app.main:app --reload --host 0.0.0.0 --port 8000`
- Lint: `ruff check app`
- Run tests: `pytest -q`
- Run one test file: `pytest -q tests/unit/test_health.py`
- Run one test case: `pytest -q tests/unit/test_health.py::test_placeholder`

Windows PowerShell helper scripts are checked in:

- `./scripts/dev.ps1`
- `./scripts/lint.ps1`
- `./scripts/test.ps1`

Backend config comes from `.env` via `pydantic-settings`; see `server/.env.example`.

### Web admin (`web_admin/`)

- Install deps: `npm install`
- Dev server: `npm run dev`
- Build: `npm run build`
- Preview build: `npm run preview`

`web_admin/package.json` currently defines no test or lint scripts.

The admin frontend reads `VITE_API_BASE_URL`; see `web_admin/.env.example`.

### Flutter client (`client/flutter_app/`)

- Install deps: `flutter pub get`
- Run app: `flutter run`
- Run tests: `flutter test`
- Run one test file: `flutter test test/widget_test.dart`
- Point at local backend: `flutter run --dart-define=API_BASE_URL=http://localhost:8000`

The Flutter client reads `API_BASE_URL` from `String.fromEnvironment`, not from a runtime `.env` loader; see `client/flutter_app/lib/core/network/dio_client.dart`.

If you edit Chinese text in the client, run the repository UTF-8 check from the repo root:

- `powershell -ExecutionPolicy Bypass -File tools/check_client_utf8.ps1`

## High-level architecture

### Backend request flow

- `server/app/main.py` is the entrypoint and mounts:
  - admin routes from `server/app/api/admin/router.py`
  - client routes from `server/app/api/client/router.py`
- The intended layering is route -> service -> repository -> model, matching `项目结构.md`.
- `server/app/core/config.py` loads `.env`, `server/app/core/database.py` sets up SQLAlchemy sessions, and `server/app/tasks/celery_app.py` configures Redis-backed Celery.

Important current-state note: several backend modules are still scaffolded or return hardcoded data rather than true DB-backed behavior. Examples:

- `server/app/repositories/user_repo.py`
- `server/app/api/admin/dashboard.py`
- `server/app/api/client/home.py`
- `server/tests/unit/test_health.py`
- `server/tests/integration/test_api.py`

Do not assume a route is already wired to MySQL just because `core/database.py` exists.

### Auth/scope model

- Admin login in `server/app/api/admin/auth.py` creates tokens with scope `admin`.
- Protected routes currently enforce scope through `server/app/api/deps.py`, which checks the `X-Scope` header.
- The clients mirror this design today:
  - Flutter client sends `X-Scope: client` in `client/flutter_app/lib/core/network/api_client.dart`
  - Web admin sends `X-Scope: admin` in `web_admin/src/api/user.ts` and `web_admin/src/api/dashboard.ts`

When changing auth, treat the header-based scope checks and token generation as a coupled system.

### Web admin architecture

- Entry point: `web_admin/src/main.ts`
- Router: `web_admin/src/app/router.ts`
- Route guard: `web_admin/src/app/permission.ts`
- HTTP client: `web_admin/src/api/http.ts`
- Token storage: `web_admin/src/app/store.ts`

The admin UI is not organized as `.vue` single-file components. The current code uses `defineComponent(...)` and render functions in `.ts` files under `src/views/`. When editing the admin UI, expect TypeScript render trees instead of templates.

### Flutter client architecture

- Entry point: `client/flutter_app/lib/main.dart`
- App shell: `client/flutter_app/lib/app/app.dart`
- Routing: `client/flutter_app/lib/app/router.dart`
- Main screen: `client/flutter_app/lib/features/home/home_page.dart`

`home_page.dart` is the main aggregation point and pulls in many `part` files plus mixins under `presentation/`, `domain/`, and `data/`. For work in the client, start from `home_page.dart` and follow its `part` declarations instead of searching for a single small widget tree.

The Flutter app is not only a thin API client:

- `client/flutter_app/lib/core/storage/app_data_home.dart` creates a persistent local data-home under the user's documents folder (`aide/`) for config, conversations, logs, task runs, generated projects, installed skills, and temp files.
- `client/flutter_app/lib/core/ai/services/ai_gateway_service.dart` supports both Anthropic and OpenAI-compatible providers locally.
- `client/flutter_app/lib/features/home/presentation/view_models/home_controller.dart` loads dashboard data from the backend but can also rebuild stats from local token logs as a fallback.

That local data-home is a core part of the product architecture, not just a cache directory.

## Docs and repo-specific guidance

- `docs/api-spec.md` defines the local backend base URL as `http://localhost:8000` and the two API prefixes.
- `docs/deploy.md` assumes: infra containers, production ASGI backend, built Flutter Web/Admin static assets, and Nginx as the reverse proxy.
- `项目结构.md` explicitly asks for detailed Chinese comments on new/changed code, especially business intent, input/output, edge cases, and key implementation logic.
- `项目结构.md` also says not to introduce new tech stacks or infrastructure components without explicit approval.
- `docs/client-encoding-constraints.md` is important: client `.dart/.yaml/.md` files must stay UTF-8 and must not contain `�` (U+FFFD).
