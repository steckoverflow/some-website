# Some Website

A deliberately small monorepo demonstrating SvelteKit → FastAPI → Firestore on Cloud Run.

- `frontend/`: SvelteKit, npm, Basic Auth, and server-side backend proxy
- `backend/`: FastAPI, uv, and Firestore
- `infra/`: Terraform for Google Cloud resources
- `.github/workflows/deploy.yml`: the single build and deploy workflow
- `bootstrap.md`: one-time `gcloud` setup
- `specs/demo-repository.md`: settled decisions and deferred review points

## What it does

The authenticated frontend accepts 1–280 character messages and lists the latest 50. The private backend stores them in a named Firestore database with a seven-day TTL field. Both Cloud Run services scale to zero.

The frontend uses one shared HTTP Basic Auth login. This is suitable for a protected demo, not for multi-user identity management.

## Local development

Terminal 1, with Google Application Default Credentials authorized for the selected project:

```bash
cd backend
uv sync --frozen
export FIRESTORE_PROJECT_ID="your-gcp-project"
export FIRESTORE_DATABASE="messages"
uv run uvicorn app.main:app --reload --port 8080
```

Terminal 2:

```bash
cd frontend
cp .env.example .env
# Keep BACKEND_URL=http://localhost:8080 and choose a local demo:password value.
npm ci
npm run dev
```

Open the local Vite URL and use the Basic Auth credential from `.env`.

## Checks

```bash
cd frontend && npm ci && npm run check && npm run build
cd ../backend && uv sync --frozen && uv run python -m compileall -q app
cd ../infra && terraform fmt -check -recursive && terraform validate
```

Terraform validation requires a configured backend. The deployment workflow initializes it with the GitHub `TF_STATE_BUCKET` variable.

## Deployment

Follow [bootstrap.md](bootstrap.md), then push to `main` or run the **Build and deploy** workflow manually.

Cloud Run scales to zero, but the GCP project can still incur small charges for state storage, Artifact Registry, Secret Manager, Firestore operations/storage, logging, and network traffic.
