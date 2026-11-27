# Demo monorepo

## Goal

A small end-to-end Svelte message board backed by FastAPI and a dedicated Firestore database, deployed to Google Cloud Run in one low-cost environment.

## Confirmed decisions

- Repository contains separate `frontend/` and `backend/` directories.
- Frontend: SvelteKit, managed with npm.
- Backend: FastAPI, managed with uv.
- The demo supports creating and listing public-demo messages only.
- Message text is trimmed and limited to 1–280 characters.
- Return the latest 50 messages, newest first.
- Cloud Run is used for both services with minimum instances 0 and maximum instances 1.
- Region is `europe-north1` (Finland).
- One GitHub Actions workflow builds both images and applies Terraform on `main` or manual dispatch.
- GitHub uses Workload Identity Federation; no service-account key is stored in the repository.
- A manually run `gcloud` bootstrap is acceptable.
- Terraform creates a new named Firestore Native database; an existing default database must not be used.
- No dedicated automated test suites are required; keep builds and deployment validation lightweight.

## Security decisions

- The frontend uses standard HTTP Basic Auth with one shared demo credential stored in GCP Secret Manager.
- All frontend routes except `/health` require Basic Auth.
- The backend Cloud Run service is private and can only be invoked by the frontend Cloud Run service account.
- Frontend-to-backend authentication uses a Google ID token issued at runtime.
- The frontend proxy keeps the backend URL away from browser bundles.

## Implementation defaults pending later review

- The named Firestore database is `messages`, as is its collection.
- Firestore records use `text`, `created_at`, and `expires_at`.
- Records expire after 7 days through a Firestore TTL policy; the API also filters expired records still awaiting asynchronous TTL deletion.
- API routes are `GET /health`, `GET /messages`, and `POST /messages`.
- Basic Auth uses a single Secret Manager value in `username:password` form.
- Node 24, Python 3.13, 256 MiB for the frontend, and 512 MiB for the backend.
- Both services use request-based CPU allocation and a single vCPU limit.

## Acceptance criteria

- [x] FastAPI exposes the health, list, and create routes and reads/writes the named Firestore database.
- [x] SvelteKit shows and creates messages through server-side proxy routes behind Basic Auth.
- [x] Terraform manages Cloud Run, Artifact Registry, the named Firestore database, TTL, Secret Manager, service accounts, and IAM.
- [x] One GitHub Actions workflow validates, builds, pushes, and deploys both services.
- [x] Bootstrap and local-development documentation contain no secrets.
- [ ] Terraform provider schema validation completes. Formatting and both application builds pass, but the local macOS sandbox blocks the Google provider's Unix socket.

## Verification

- Svelte check and production build pass with zero production dependency vulnerabilities.
- Backend dependency lock, import, compilation, and model validation checks pass.
- Local process smoke checks return `200` for both health routes, `401` for an unauthenticated frontend page, and `422` for blank backend input.
- Workflow YAML parses and Terraform HCL formatting passes.
- Docker images and live GCP resource creation were not run locally.

## Deferred decisions

The user requested that unresolved questions wait. Before the first GCP deployment, confirm the GCP project ID, GitHub owner/repository, demo login, Terraform state bucket name, and whether Firestore `delete` behavior should abandon or block state removal.
