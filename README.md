# EquiRAG

EquiRAG is a bias-audit workspace for model decisioning systems, built for the Google Solution Challenge 2026 and aligned to SDG 10: Reduced Inequalities.

## Repository Layout

`frontend/`
Flutter Web app for CSV intake, schema tagging, audit configuration, progress monitoring, report dashboards, and remediation simulation.

`backend/`
FastAPI service scaffold for audit orchestration, metrics generation, report rendering, and remediation endpoints.

`infrastructure/`
Firebase rules and deployment scaffolding.

## Current Checkpoint

- Safe `.gitignore` rules are in place before secrets are introduced.
- The repo is pushed to `github.com/RanL703/equirag`.
- The frontend foundation compiles and tests cleanly.
- The backend contract and deployment skeleton are set up for the next implementation slices.

## Local Development

Frontend:

```bash
cd frontend
flutter pub get
flutter run -d chrome --web-port=3000
```

Backend:

```bash
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload --port=8080
```

## Secrets

Do not commit:

- `backend/.env`
- `backend/firebase-adminsdk.json`
- any `*.env` file

The PRD lives in [PRD.md](PRD.md) and is the source of truth for upcoming implementation sections.
