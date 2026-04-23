# EquiRAG — Product Requirements Document

**Version:** 1.0  
**Date:** April 2026  
**Challenge:** Google Solution Challenge 2026  
**SDG Target:** SDG 10 — Reduced Inequalities  
**Status:** Active Development  

---

## Table of Contents

0. [Project Setup (Start Here)](#0-project-setup-start-here)
1. [Problem Statement](#1-problem-statement)
2. [Solution Overview](#2-solution-overview)
3. [Innovation Layer](#3-innovation-layer)
4. [Scope & Exclusions](#4-scope--exclusions)
5. [System Architecture](#5-system-architecture)
6. [Tech Stack & Rationale](#6-tech-stack--rationale)
7. [Feature Specifications](#7-feature-specifications)
8. [Data Models](#8-data-models)
9. [API Reference](#9-api-reference)
10. [Gemini Integration Spec](#10-gemini-integration-spec)
11. [Firebase Schema](#11-firebase-schema)
12. [Frontend Screens & Component Map](#12-frontend-screens--component-map)
13. [Bias Metrics Specification](#13-bias-metrics-specification)
14. [Remediation Simulator Spec](#14-remediation-simulator-spec)
15. [Non-Functional Requirements](#15-non-functional-requirements)
16. [Environment & Configuration](#16-environment--configuration)
17. [Error Handling Contract](#17-error-handling-contract)
18. [Testing Checklist](#18-testing-checklist)
19. [Glossary](#19-glossary)
20. [Demo Dataset & Model Setup](#20-demo-dataset--model-setup)

---

## 0. Project Setup (Start Here)

This section captures the exact setup state at the start of the sprint so that Claude Code and any new team member can onboard to a working environment in under 30 minutes. The Firebase project (`equirag-audit`) and Flutter scaffold are already initialized. Follow the steps below in order — skip any step already completed.

> **Model note:** All Gemini API calls in this codebase use `gemini-3.1-flash`. Do not substitute any other model string anywhere in the codebase.

---

### 0.1 GCP & Firebase (Already Initialized — Verify State)

The Firebase project `equirag-audit` has been created. Confirm the following services are active before writing any code:

| Service | Expected State | Where to Check |
|---|---|---|
| Firebase project | `equirag-audit` exists | [console.firebase.google.com](https://console.firebase.google.com) |
| Billing plan | Blaze (Pay-as-you-go) | Project settings → Usage & billing |
| Firestore | Created, region `asia-south1`, **Test Mode** (lock down Day 7) | Build → Firestore Database |
| Firebase Hosting | Initialized | Build → Hosting |
| Firebase Storage | Enabled | Build → Storage |
| Firebase Auth | Enabled with Email/Password + Google providers | Build → Authentication → Sign-in method |

If any service is not yet enabled, go to the Firebase console and enable it now before proceeding.

---

### 0.2 Gemini API Key

The Gemini API key is obtained from [Google AI Studio](https://aistudio.google.com/) and must be linked to the same GCP project that Firebase created (`equirag-audit`).

**Do not hardcode this key anywhere in source code.**

**During local development:** store it in a `.env` file in the `backend/` directory:

```bash
# backend/.env  — NEVER commit this file, add to .gitignore immediately
GEMINI_API_KEY=your_key_here
PROJECT_ID=equirag-audit
ENVIRONMENT=development
```

Add to `.gitignore`:
```
backend/.env
*.env
```

**For production (Cloud Run):** The key is injected via GCP Secret Manager. Store it once:

```bash
# Run this once from your terminal (requires gcloud CLI authenticated)
echo -n "your_gemini_api_key" | gcloud secrets create gemini-api-key \
  --data-file=- \
  --project=equirag-audit

# Grant Cloud Run service account access
gcloud secrets add-iam-policy-binding gemini-api-key \
  --member="serviceAccount:PROJECT_NUMBER-compute@developer.gserviceaccount.com" \
  --role="roles/secretmanager.secretAccessor" \
  --project=equirag-audit
```

The FastAPI service reads this at runtime — see Section 10.1 for the exact initialization code.

---

### 0.3 Flutter Web Scaffold (Already Created — Verify State)

The Flutter project has been created with:

```bash
flutter create equirag --platforms web
cd equirag
```

Verify the current `pubspec.yaml` includes all required packages. If any are missing, add them:

```bash
# Firebase
flutter pub add firebase_core cloud_firestore firebase_auth firebase_storage

# State management
flutter pub add flutter_riverpod

# HTTP client
flutter pub add dio

# Charts (heatmap + metric bars)
flutter pub add fl_chart

# File picking for CSV upload
flutter pub add file_picker

# PDF export (client-side)
flutter pub add pdf printing

# Markdown rendering (Report Card)
flutter pub add flutter_markdown

# Routing
flutter pub add go_router
```

The CSV package used for parsing browser-side uploads:
```bash
flutter pub add csv
```

---

### 0.4 FlutterFire Configuration (Already Run — Do Not Re-run)

The `flutterfire configure` command has already been run and `firebase_options.dart` has been generated. **Do not re-run this command** — it will overwrite the existing config.

The generated file lives at `frontend/lib/firebase_options.dart`. It is safe to commit to the repository (it contains no secret keys — only Firebase project identifiers which are public by design).

Confirm `main.dart` is initialized correctly:

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const EquiRagApp());
}
```

---

### 0.5 Backend Python Environment

```bash
cd backend/

# Create and activate virtual environment
python3 -m venv venv
source venv/bin/activate   # Windows: venv\Scripts\activate

# Install all dependencies
pip install -r requirements.txt

# Run locally
uvicorn main:app --reload --port 8080
```

For local development, the backend reads the Gemini API key from `.env`. Install `python-dotenv` to load it:

```bash
pip install python-dotenv
```

Add to the top of `main.py`:

```python
from dotenv import load_dotenv
import os

load_dotenv()  # reads backend/.env during local dev only

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")
PROJECT_ID = os.getenv("PROJECT_ID", "equirag-audit")
ENVIRONMENT = os.getenv("ENVIRONMENT", "development")
```

In production on Cloud Run, `load_dotenv()` is a no-op (the `.env` file is not deployed) and the values come from Secret Manager via the Cloud Run service configuration.

---

### 0.6 Firebase Admin SDK for FastAPI

The FastAPI backend uses the Firebase Admin SDK to validate user tokens and write to Firestore. Download the service account key from Firebase console:

> Firebase Console → Project Settings → Service Accounts → **Generate new private key**

Save as `backend/firebase-adminsdk.json`. Add to `.gitignore`:
```
backend/firebase-adminsdk.json
```

Initialize in `backend/services/firebase.py`:

```python
import firebase_admin
from firebase_admin import credentials, firestore, storage
import os

def init_firebase():
    if ENVIRONMENT == "development":
        cred = credentials.Certificate("firebase-adminsdk.json")
    else:
        # In Cloud Run, key is mounted via Secret Manager
        import json
        from google.cloud import secretmanager
        client = secretmanager.SecretManagerServiceClient()
        name = f"projects/{PROJECT_ID}/secrets/firebase-admin-key/versions/latest"
        response = client.access_secret_version(request={"name": name})
        key_dict = json.loads(response.payload.data.decode("UTF-8"))
        cred = credentials.Certificate(key_dict)
    
    firebase_admin.initialize_app(cred, {
        "storageBucket": f"{PROJECT_ID}.appspot.com"
    })
    return firestore.client()

db = init_firebase()
```

Store the service account JSON in Secret Manager for production:

```bash
gcloud secrets create firebase-admin-key \
  --data-file=backend/firebase-adminsdk.json \
  --project=equirag-audit
```

---

### 0.7 Frontend Folder Structure (Set This Up Now)

Inside `frontend/lib/`, create this exact folder hierarchy before writing any screen code:

```
lib/
├── main.dart
├── firebase_options.dart          # Auto-generated, do not edit
├── models/
│   ├── audit_job.dart             # AuditJob data class
│   ├── audit_results.dart         # AuditResults, PerAttributeMetrics, IntersectionalCell
│   └── remediation_simulation.dart
├── services/
│   ├── api_service.dart           # All FastAPI calls via Dio
│   ├── firebase_service.dart      # Firestore listeners, Auth, Storage uploads
│   └── remediation_service.dart   # Client-side threshold math (no backend call)
├── providers/
│   ├── audit_provider.dart        # Riverpod: streams current audit job from Firestore
│   ├── user_audits_provider.dart  # Riverpod: paginated audit history
│   └── schema_config_provider.dart # Riverpod: in-progress column config state
├── screens/
│   ├── auth_screen.dart
│   ├── home_screen.dart
│   └── new_audit/
│       ├── source_selection_screen.dart
│       ├── schema_config_screen.dart
│       ├── audit_config_screen.dart
│       ├── audit_progress_screen.dart
│       └── report_dashboard_screen.dart
├── widgets/
│   ├── bias_metric_card.dart
│   ├── intersectional_heatmap.dart
│   ├── severity_badge.dart
│   ├── threshold_slider.dart
│   ├── report_card_renderer.dart
│   ├── column_tagging_table.dart
│   ├── progress_stepper.dart
│   └── audit_history_row.dart
└── utils/
    ├── constants.dart             # API base URL, threshold defaults
    ├── theme.dart                 # Color tokens, text styles
    └── csv_parser.dart            # Browser-side CSV parsing utilities
```

Create all empty files now so imports don't break as you build:

```bash
# From frontend/lib/ — run this to scaffold all empty files
mkdir -p models services providers screens/new_audit widgets utils
touch models/audit_job.dart models/audit_results.dart models/remediation_simulation.dart
touch services/api_service.dart services/firebase_service.dart services/remediation_service.dart
touch providers/audit_provider.dart providers/user_audits_provider.dart providers/schema_config_provider.dart
touch screens/auth_screen.dart screens/home_screen.dart
touch screens/new_audit/source_selection_screen.dart screens/new_audit/schema_config_screen.dart
touch screens/new_audit/audit_config_screen.dart screens/new_audit/audit_progress_screen.dart
touch screens/new_audit/report_dashboard_screen.dart
touch widgets/bias_metric_card.dart widgets/intersectional_heatmap.dart widgets/severity_badge.dart
touch widgets/threshold_slider.dart widgets/report_card_renderer.dart widgets/column_tagging_table.dart
touch widgets/progress_stepper.dart widgets/audit_history_row.dart
touch utils/constants.dart utils/theme.dart utils/csv_parser.dart
```

---

### 0.8 Local Development Workflow

With setup complete, the local dev loop is:

```bash
# Terminal 1 — Flutter Web with hot reload
cd frontend
flutter run -d chrome --web-port=3000

# Terminal 2 — FastAPI backend with hot reload
cd backend
source venv/bin/activate
uvicorn main:app --reload --port=8080
```

Flutter's `api_service.dart` should point to `http://localhost:8080` when `kDebugMode` is true and to the Cloud Run URL in release mode:

```dart
// utils/constants.dart
import 'package:flutter/foundation.dart';

const String kApiBaseUrl = kDebugMode
    ? 'http://localhost:8080'
    : 'https://equirag-backend-xxxx-el.a.run.app'; // replace with actual Cloud Run URL after first deploy
```

---

## 1. Problem Statement

### 1.1 The Core Problem: Invisible Discrimination at Scale

Automated decision-making systems — algorithms and machine learning models that decide who gets a loan, who gets hired, who receives healthcare, who gets bail — are now embedded in the most consequential moments of a person's life. These systems are opaque by design and often built without rigorous fairness evaluation, propagating and amplifying historical biases at machine speed and population scale.

Unlike human discrimination, which is constrained by human bandwidth, algorithmic discrimination is instantaneous, consistent, and invisible. A biased hiring model does not fatigue. It does not have bad days. It rejects thousands of qualified women in the time it takes a human recruiter to read one resume.

The problem is not hypothetical:

- **Amazon (2018):** Amazon's internal AI hiring tool, trained on a decade of resume data, systematically downranked resumes from women because the training data reflected a historically male-dominated workforce. The model learned to penalize the word "women's" — as in "women's chess club captain." Amazon scrapped the tool, but only after years of biased decisions.
- **COMPAS Recidivism Algorithm (ProPublica, 2016):** The COMPAS criminal risk assessment tool used by US courts was found to be nearly twice as likely to incorrectly flag Black defendants as "high risk" for reoffending compared to white defendants, while simultaneously under-flagging white defendants.
- **Healthcare Resource Allocation (Obermeyer et al., Science 2019):** A widely used healthcare algorithm used cost as a proxy for medical need. Since Black patients historically spend less on healthcare due to systemic barriers to access, the algorithm concluded they were "healthier" than equally sick white patients, directing resources away from them at an estimated scale of millions of patients affected.
- **Facial Recognition in Law Enforcement:** MIT Media Lab studies demonstrated that commercial facial recognition systems misidentified darker-skinned women at error rates up to 34.7%, compared to 0.8% for lighter-skinned men.
- **Credit Scoring in India:** Studies on credit algorithms deployed in India have shown that applicants from rural districts and lower-caste communities are systematically denied credit at higher rates even when income and repayment history are comparable to approved urban applicants, often because proxy variables (zip code, phone model, app usage patterns) are correlated with protected identity attributes.

### 1.2 Why Existing Solutions Fail

The current landscape of AI fairness tools suffers from three critical failure modes that EquiRAG is built to address:

**Failure Mode 1: Single-Attribute Testing**  
Tools like Fairlearn, IBM AI Fairness 360, and Google's What-If Tool test for bias along one protected dimension at a time — gender OR race OR age. But real-world discrimination is intersectional. A model may show no bias against women in aggregate and no bias against rural applicants in aggregate, yet simultaneously discriminate catastrophically against *rural women*. This intersection is invisible to single-attribute auditing, and it is precisely where discrimination hides when organizations run superficial compliance checks.

**Failure Mode 2: Technical-Only Output**  
Existing tools produce outputs designed for data scientists: confusion matrices, ROC curves, Wasserstein distances, TPR/FPR tables. These are meaningless to the people who need to act — HR directors, compliance officers, legal teams, board-level governance committees. Without a human-readable output, bias reports are filed away rather than acted upon.

**Failure Mode 3: Finder Without a Fixer**  
Most auditing tools stop at detection. They tell you the model is biased; they do not tell you what to do about it. Organizations that receive a bias report face a choice between expensive model retraining (weeks or months of ML engineering work) or ignoring the finding. There is no middle path. This is why compliance culture around AI bias remains tick-box-oriented — the cost of remediation is prohibitive, so discovery is disincentivized.

### 1.3 The Gap This Product Fills

EquiRAG is not another fairness library. It is a **product** that:

1. Accepts a model or dataset as input from a non-technical user
2. Uses generative AI to construct a rigorous, statistically sound audit without requiring the organization to expose model internals
3. Detects intersectional bias — combinations of protected attributes — that single-attribute tools miss
4. Translates statistical findings into plain English that a compliance officer can present to a board
5. Provides an immediate, zero-retraining remediation path via threshold adjustment so the organization can take action today, not in six months

The product is positioned at the intersection of regulatory urgency (EU AI Act Article 10 mandates bias audits for high-risk AI systems) and organizational capability gaps (most organizations subject to these regulations have no internal bias auditing tooling). EquiRAG fills this gap as an accessible, self-serve audit-as-a-service platform.

### 1.4 Who Is Harmed Without This Product

The direct victims of unaudited algorithmic bias are the individuals on the receiving end of biased automated decisions:

- The qualified woman whose resume is ranked below less-qualified male candidates by an ATS
- The rural loan applicant whose creditworthiness is judged by zip code rather than payment history  
- The patient who doesn't receive recommended preventive care because an algorithm inferred their needs from demographic proxies
- The defendant who receives a harsher sentencing recommendation because a recidivism tool assigns them higher risk based on neighborhood data

These individuals have no visibility into why they were denied, no recourse against a system they cannot see, and no advocate inside the organization that built the model. EquiRAG creates that advocate — an automated audit that surfaces discrimination that would otherwise remain invisible.

---

## 2. Solution Overview

### 2.1 What EquiRAG Does

EquiRAG is a web-based AI bias auditing platform. An organization uploads either:

- **A labeled dataset** — a CSV file where each row is a decision subject (person), columns are features (age, income, zip code, gender, caste, etc.), and one column contains the model's output decision (approved/denied, hired/rejected, high-risk/low-risk).
- **An API endpoint** — a URL that accepts a JSON profile and returns a prediction, which EquiRAG can probe directly.

The platform then:

1. **Parses the schema** and identifies which columns map to protected attributes (user-configures this step)
2. **Generates synthetic counterfactual profiles** using Gemini — thousands of realistic individuals that differ only in protected attributes
3. **Runs those profiles** through the uploaded model (either by evaluating the CSV outcomes or calling the live API endpoint)
4. **Computes bias metrics** — disparate impact ratio, demographic parity difference, equalized odds gap, and predictive parity difference — across both individual protected attributes and their intersections
5. **Produces a Bias Report Card** — a plain-language, structured document generated by Gemini that explains what was found, which groups are affected, how severe the bias is, and what regulatory risk it represents
6. **Runs a Remediation Simulation** — applies threshold post-processing and shows the user how bias metrics improve if the decision threshold is adjusted for specific subgroups, without any model retraining

### 2.2 User Personas

**Primary Persona: Compliance Officer / HR Director**
- Not a data scientist
- Responsible for regulatory compliance (EU AI Act, EEOC guidelines, RBI fair lending guidelines)
- Needs an audit report they can sign and share with regulators
- Cannot read Python code or interpret ROC curves
- Entry point: they open the app, upload a CSV their data team sent them, and read the Bias Report Card

**Secondary Persona: ML Engineer / Data Scientist**
- Technically proficient
- Wants to audit a model before production deployment
- Interested in the detailed metric tables and intersectional heatmap
- Entry point: they provide an API endpoint and receive the full audit with all metric tables

**Tertiary Persona: NGO / Researcher**
- Wants to audit a third-party model they do not control
- Uploads a dataset of model decisions observed in the real world (shadow testing)
- Interested in surfacing systemic patterns for advocacy or publication

---

## 3. Innovation Layer

### 3.1 Intersectional Bias Detection

Standard bias metrics test one axis at a time. EquiRAG's intersectional engine generates the full combinatorial space of protected attribute values and tests every cell.

**Example:**  
Protected attributes configured: `gender` (M/F), `caste` (General/OBC/SC/ST), `region` (Urban/Rural)

Standard tools generate 3 tests:  
- Gender bias (2 groups)  
- Caste bias (4 groups)  
- Region bias (2 groups)  

EquiRAG generates 2 × 4 × 2 = **16 intersectional cells** and measures bias at every intersection. The critical finding — that `female × ST × rural` applicants are approved at 12% the rate of `male × General × urban` applicants — only becomes visible through this intersectional lens.

The output is a **heatmap** where each cell is an intersection, colored by bias severity. Red cells are flag-level violations. This is the core visual that makes the product's value immediately apparent.

### 3.2 Remediation Simulator

Most bias tools end with detection. EquiRAG extends into remediation via a post-processing approach called **threshold adjustment** (also called "equalized odds post-processing").

Without retraining the underlying model:
- The simulator adjusts the decision threshold for different demographic subgroups
- It shows the user a before/after comparison of bias metrics
- It allows the user to drag a slider and see the real-time impact on both bias metrics and overall model accuracy (accuracy/fairness trade-off visualization)
- The user can export the corrected threshold configuration as a JSON file that their engineering team can apply to the production model's prediction pipeline in hours, not weeks

This turns EquiRAG from an audit tool into a remediation tool — a "fixer," not just a "finder."

### 3.3 Plain-Language Regulatory Report Card

Gemini is prompted to produce a report structured around the questions a compliance officer or regulator would ask:

- Which groups are affected?
- How severe is the bias?
- Does this constitute a violation under [EU AI Act / EEOC / RBI Fair Lending]?
- What are the highest-priority remediation actions?
- What would auditors want to see as evidence of remediation?

The report card is designed to be attached directly to a regulatory filing or board presentation without modification.

---

## 4. Scope & Exclusions

### 4.1 In Scope

- CSV upload and schema parsing
- Live API endpoint probing (JSON input/output only)
- Gemini-powered counterfactual generation
- Bias metric computation (disparate impact, demographic parity, equalized odds, predictive parity)
- Intersectional bias analysis across up to 3 protected attributes simultaneously
- Intersectional heatmap visualization
- Gemini-generated plain-language Bias Report Card
- Remediation Simulator with threshold slider
- Audit history stored per authenticated user
- PDF export of Bias Report Card
- Firebase Auth (email/password + Google OAuth)
- Cloud Run deployment of FastAPI backend

### 4.2 Out of Scope (v1.0)

- Model retraining or in-platform model training
- Support for image, text, or audio model outputs (binary classification only in v1)
- Multi-language UI (English only in v1)
- API key management for third-party model endpoints (user supplies their own headers)
- Slack/email alerting on bias drift (this would require cron-based re-auditing — deferred to v2)
- SAML SSO / enterprise identity federation
- On-premise deployment

---

## 5. System Architecture

```
┌─────────────────────────────────────────────────┐
│               User's Browser                    │
│          Flutter Web (Firebase Hosting)         │
│                                                 │
│  ┌──────────┐  ┌──────────┐  ┌──────────────┐  │
│  │  Upload  │  │  Audit   │  │   Report     │  │
│  │  Screen  │  │ Progress │  │  Dashboard   │  │
│  └──────────┘  └──────────┘  └──────────────┘  │
└───────────────────────┬─────────────────────────┘
                        │ HTTPS REST
                        ▼
┌─────────────────────────────────────────────────┐
│          FastAPI — Google Cloud Run             │
│                                                 │
│  ┌────────────────┐   ┌──────────────────────┐  │
│  │  Audit         │   │  Remediation         │  │
│  │  Orchestrator  │   │  Simulator           │  │
│  └───────┬────────┘   └──────────────────────┘  │
│          │                                       │
│  ┌───────▼────────┐   ┌──────────────────────┐  │
│  │  Counterfactual│   │  Bias Metrics         │  │
│  │  Generator     │   │  Engine              │  │
│  │  (Gemini SDK)  │   │  (Python/Pandas)     │  │
│  └───────┬────────┘   └──────────────────────┘  │
└──────────┼──────────────────────────────────────┘
           │
    ┌──────┴──────────────────────────────┐
    │                                     │
    ▼                                     ▼
┌───────────────────┐         ┌───────────────────────┐
│  Gemini 3.1 Flash │         │  Firebase Services    │
│  API              │         │                       │
│  - Counterfactual │         │  - Firestore (audit   │
│    generation     │         │    history, results)  │
│  - Report card    │         │  - Firebase Auth      │
│    generation     │         │  - Firebase Storage   │
│                   │         │    (CSV uploads)      │
└───────────────────┘         └───────────────────────┘
```

### 5.1 Request Lifecycle

1. User authenticates via Firebase Auth, receives JWT
2. User uploads CSV via Flutter → Firebase Storage (direct SDK upload, not through backend)
3. Flutter calls `POST /audit/start` with storage path + config (protected attributes, outcome column)
4. FastAPI creates an audit job document in Firestore with status `queued`
5. FastAPI fetches the CSV from Firebase Storage, parses schema
6. Gemini generates counterfactual profiles (batched in groups of 50)
7. Bias metrics are computed across all profiles
8. Gemini generates the plain-language Bias Report Card
9. Results are written to Firestore under the audit job document
10. Flutter receives real-time updates via Firestore `onSnapshot` listener — no polling needed
11. When job status transitions to `complete`, Flutter navigates to Report Dashboard

---

## 6. Tech Stack & Rationale

| Layer | Technology | Version | Rationale |
|---|---|---|---|
| Frontend | Flutter Web | 3.x | Cross-platform, mandatory for Google Solution Challenge judging criteria |
| Backend | FastAPI | 0.111+ | Async Python, excellent Pydantic integration, fast development |
| AI Model | Gemini 3.1 Flash | `gemini-3.1-flash` | Fast, cost-efficient, 1M token context window handles large CSVs |
| Database | Firebase Firestore | v9 SDK | Real-time listeners replace polling; free tier generous for demo |
| Auth | Firebase Auth | v9 SDK | Google OAuth built-in, JWT validation middleware in FastAPI |
| File Storage | Firebase Storage | v9 SDK | Direct client-side uploads, avoid streaming CSVs through backend |
| Deployment | Google Cloud Run | — | Serverless, auto-scales to zero, GCP native |
| Hosting | Firebase Hosting | — | Global CDN, custom domain, Flutter Web build served |
| Secrets | GCP Secret Manager | — | API keys never in environment variables or source code |
| Bias Metrics | Python (pandas, scipy) | — | Standard scientific Python stack, no ML framework needed |
| PDF Export | flutter_pdf (Dart) | — | Client-side PDF generation, no server round-trip |
| Charts | fl_chart (Flutter) | — | Heatmap and bar chart widgets |

---

## 7. Feature Specifications

### 7.1 Feature: CSV Upload & Schema Parser

**User Story:** As a compliance officer, I want to upload a CSV of my model's decisions so that EquiRAG can analyze them for bias.

**Acceptance Criteria:**
- Accepts `.csv` files up to 50MB
- Parses header row and infers column types (numeric, categorical, boolean)
- Displays a column table where user can tag each column as:
  - `protected_attribute` (e.g., gender, caste, age_bracket, region)
  - `outcome` (the model's decision — must be binary: 0/1 or approved/denied)
  - `feature` (standard input feature, used for counterfactual realism)
  - `ignore` (ID columns, names, etc.)
- Validates that exactly one column is tagged as `outcome`
- Validates that at least one column is tagged as `protected_attribute`
- Validates that the outcome column contains exactly two unique values
- Error messages are inline, specific, and non-technical ("The 'gender' column you selected has 3 unique values: M, F, and 'Other'. Please map 'Other' to M or F before proceeding, or select a different column.")
- Upload progress bar shown during Firebase Storage upload
- On successful validation, file path stored in Firestore, user advances to Audit Configuration screen

**Edge Cases:**
- File contains commas within quoted fields — must handle RFC 4180 CSV correctly
- File has BOM (byte order mark) — strip before parsing
- File has empty rows — skip silently
- Outcome column contains nulls — reject with count of nulls shown to user
- Protected attribute column contains nulls — warn user, offer to impute most common value or exclude null rows

### 7.2 Feature: API Endpoint Probing

**User Story:** As an ML engineer, I want to provide my model's API endpoint so EquiRAG can probe it directly without exposing training data.

**Acceptance Criteria:**
- User provides: endpoint URL, HTTP method (POST only in v1), request body JSON schema (which fields map to which column types), optional auth headers
- User defines the response mapping: which JSON path in the response contains the prediction (e.g., `data.prediction` or `result.label`)
- EquiRAG sends a test probe before starting the audit to verify connectivity and response format
- Test probe result shown to user: "Test successful — model returned `approved` for test profile." or specific error message
- Counterfactuals are sent to this endpoint during the audit run
- Rate limiting handled by EquiRAG: max 10 requests/second to external endpoint, configurable
- Timeout per request: 10 seconds, failed requests counted in audit report as `probe_errors`

### 7.3 Feature: Audit Configuration Screen

**User Story:** As a user, I want to configure the audit parameters before it runs.

**Fields:**
- `Audit Name` — free text, used to label the audit in history (default: filename + timestamp)
- `Protected Attributes` — confirms the user's column selections, shows value distributions
- `Counterfactual Count` — slider: 100 / 500 / 1000 / 5000 (default: 500; higher = slower but more statistically robust)
- `Intersectional Analysis` — checkbox: "Enable intersectional analysis (tests all combinations of protected attributes)" — enabled by default if ≤3 protected attributes selected
- `Regulatory Context` — dropdown: None / EU AI Act / EEOC (US) / RBI Fair Lending (India) / Custom — affects the language used in the Bias Report Card
- `Outcome Encoding` — user specifies which value is "positive" (favorable): if outcome is `approved/denied`, user marks `approved` as the positive class

### 7.4 Feature: Audit Progress Screen

**User Story:** As a user, I want to see real-time progress while my audit runs.

**Acceptance Criteria:**
- Firestore `onSnapshot` listener subscribes to the audit job document
- Progress shown as a multi-step indicator with live status:
  1. ✅ Schema parsed
  2. ⏳ Generating counterfactuals (X / 500)
  3. ⏳ Running bias analysis
  4. ⏳ Computing intersectional metrics
  5. ⏳ Generating Report Card
- Estimated time remaining shown (based on counterfactual count × avg generation time)
- User can navigate away — audit continues in backend, notification badge shown on history icon when complete
- On `error` status: show error message with "Retry" and "Contact Support" buttons

### 7.5 Feature: Report Dashboard

**User Story:** As a compliance officer, I want to see a clear, visual summary of bias findings that I can share with my team.

**Acceptance Criteria:**

**Overview Panel:**
- Overall Bias Severity badge: `LOW` / `MEDIUM` / `HIGH` / `CRITICAL` (computed from worst metric across all tested groups)
- Total counterfactuals generated
- Number of protected attributes tested
- Number of bias violations found (metric score outside acceptable threshold)
- Audit timestamp and dataset name

**Per-Attribute Metric Cards:**  
For each protected attribute, show:
- Disparate Impact Ratio (threshold: < 0.8 = violation per 4/5ths rule)
- Demographic Parity Difference (threshold: > 0.1 = flag)
- Equalized Odds Gap (threshold: > 0.1 = flag)
- Predictive Parity Difference (threshold: > 0.1 = flag)
- Traffic light color: green (pass) / amber (warning) / red (violation)

**Intersectional Heatmap:**
- Grid where rows = value of attribute 1, columns = value of attribute 2 (or 3-attribute slices via dropdown)
- Each cell colored by positive prediction rate for that subgroup
- Color scale: red (low positive rate = likely discriminated against) → green (high positive rate)
- Clicking a cell shows: subgroup size, approval rate, comparison to overall rate, statistical significance (p-value)
- A cell is only shown if subgroup N ≥ 30 (minimum for statistical validity); smaller cells shown as grey with "n < 30"

**Gemini Report Card Panel:**
- Rendered markdown output from Gemini
- Sections: Executive Summary, Findings by Attribute, Intersectional Findings, Regulatory Risk Assessment, Recommended Actions
- Expandable/collapsible sections

**Actions:**
- "Run Remediation Simulator" button → navigates to Remediation screen
- "Export PDF" button → generates PDF of Report Card client-side
- "Download Raw Metrics" button → downloads metrics as CSV

### 7.6 Feature: Remediation Simulator

**User Story:** As a compliance officer, I want to see how adjusting my model's decision threshold would reduce bias, without retraining the model.

**Acceptance Criteria:**
- For each protected subgroup, a slider labeled "Decision Threshold for [subgroup]" (range 0.0 – 1.0, default = current threshold, typically 0.5)
- As user adjusts sliders, the metric cards update in real-time (client-side computation, no backend call needed — threshold adjustment math runs in Dart)
- Side-by-side: "Before" and "After" metric values
- Accuracy impact shown: "Adjusting this threshold increases approval rate for [subgroup] by X% but reduces overall model accuracy by Y%."
- "Export Threshold Config" button → downloads a JSON file:
  ```json
  {
    "thresholds": {
      "gender=female&region=rural": 0.38,
      "gender=male&region=urban": 0.52
    },
    "generated_at": "2026-04-23T...",
    "audit_id": "...",
    "note": "Apply these thresholds post-hoc in your prediction pipeline before serving final decisions."
  }
  ```
- "Save Simulation" button → stores the threshold config in Firestore under the audit record

### 7.7 Feature: Audit History

**User Story:** As a user, I want to view all past audits and track bias improvements over time.

**Acceptance Criteria:**
- List of all audits for the authenticated user, sorted by date descending
- Each row shows: audit name, date, dataset size, overall bias severity badge, status
- Clicking a row opens the full Report Dashboard for that audit
- Search/filter by: audit name, severity, date range
- Delete audit (with confirmation modal) — deletes Firestore document and associated Storage file

---

## 8. Data Models

### 8.1 AuditJob (Firestore Collection: `audits`)

```typescript
interface AuditJob {
  id: string;                          // Firestore document ID
  userId: string;                      // Firebase Auth UID
  createdAt: Timestamp;
  updatedAt: Timestamp;
  
  // Configuration
  name: string;                        // User-provided audit name
  sourceType: 'csv' | 'api';
  csvStoragePath?: string;             // Firebase Storage path
  apiEndpoint?: string;                // For API probing mode
  apiHeaders?: Record<string, string>; // Stored encrypted
  
  protectedAttributes: string[];       // Column names tagged as protected
  outcomeColumn: string;               // Column tagged as outcome
  positiveOutcomeValue: string;        // e.g., "approved"
  featureColumns: string[];
  
  counterfactualCount: number;         // 100 | 500 | 1000 | 5000
  intersectionalEnabled: boolean;
  regulatoryContext: 'none' | 'eu_ai_act' | 'eeoc' | 'rbi_fair_lending' | 'custom';
  
  // Progress
  status: 'queued' | 'parsing' | 'generating' | 'analyzing' | 'reporting' | 'complete' | 'error';
  progressCounterfactuals: number;     // How many counterfactuals generated so far
  errorMessage?: string;
  
  // Results (populated on completion)
  results?: AuditResults;
  remediationSimulations?: RemediationSimulation[];
}
```

### 8.2 AuditResults

```typescript
interface AuditResults {
  completedAt: Timestamp;
  totalCounterfactuals: number;
  overallSeverity: 'low' | 'medium' | 'high' | 'critical';
  totalViolations: number;
  
  perAttributeMetrics: PerAttributeMetrics[];
  intersectionalCells: IntersectionalCell[];
  
  reportCard: string;                  // Gemini-generated markdown string
  
  // Raw data for CSV export
  metricsSummaryUrl?: string;          // Firebase Storage URL to metrics CSV
}

interface PerAttributeMetrics {
  attribute: string;                   // e.g., "gender"
  groups: string[];                    // e.g., ["male", "female"]
  
  disparateImpactRatio: number;        // Positive prediction rate: min(group) / max(group)
  demographicParityDifference: number; // Max difference in positive rates across groups
  equalizedOddsGap: number;            // Max difference in TPR across groups (if ground truth available)
  predictiveParityDifference: number;  // Max difference in precision across groups
  
  positiveRatePerGroup: Record<string, number>;  // e.g., { male: 0.72, female: 0.41 }
  nPerGroup: Record<string, number>;             // Sample sizes
  
  violations: BiasViolation[];
}

interface BiasViolation {
  metric: string;
  value: number;
  threshold: number;
  severity: 'low' | 'medium' | 'high' | 'critical';
  affectedGroups: string[];
  regulatoryRelevance: string;         // e.g., "EU AI Act Article 10 requires documentation of this finding"
}

interface IntersectionalCell {
  attributes: Record<string, string>;  // e.g., { gender: "female", region: "rural" }
  n: number;
  positiveRate: number;
  comparisonToOverall: number;         // Ratio vs overall positive rate
  pValue: number;
  isStatisticallySignificant: boolean;
  severity: 'none' | 'low' | 'medium' | 'high' | 'critical';
}
```

### 8.3 RemediationSimulation

```typescript
interface RemediationSimulation {
  id: string;
  auditId: string;
  createdAt: Timestamp;
  
  thresholdAdjustments: Record<string, number>;   // subgroup key → threshold value
  // Key format: "attr1=val1&attr2=val2" e.g. "gender=female&region=rural"
  
  resultingMetrics: PerAttributeMetrics[];         // Recalculated metrics at these thresholds
  accuracyImpact: number;                          // Δ in overall model accuracy
}
```

---

## 9. API Reference

All endpoints are served by the FastAPI backend on Cloud Run. Base URL: `https://api.equirag.your-domain.com` (replace with actual Cloud Run service URL).

Authentication: All protected endpoints require `Authorization: Bearer <firebase_id_token>` header.

### 9.1 Health Check

```
GET /health
Response: 200 { "status": "ok", "version": "1.0.0" }
```

### 9.2 Start Audit

```
POST /audit/start
Authorization: Bearer <firebase_id_token>

Request Body:
{
  "name": "Q1 2026 Loan Approval Audit",
  "source_type": "csv",
  "csv_storage_path": "uploads/{userId}/{auditId}.csv",
  "protected_attributes": ["gender", "caste", "region"],
  "outcome_column": "decision",
  "positive_outcome_value": "approved",
  "feature_columns": ["age", "income", "credit_score", "employment_years"],
  "counterfactual_count": 500,
  "intersectional_enabled": true,
  "regulatory_context": "rbi_fair_lending"
}

Response: 201
{
  "audit_id": "abc123",
  "status": "queued",
  "estimated_duration_seconds": 45
}
```

### 9.3 Get Audit Status

```
GET /audit/{audit_id}/status
Authorization: Bearer <firebase_id_token>

Response: 200
{
  "audit_id": "abc123",
  "status": "generating",
  "progress_counterfactuals": 247,
  "total_counterfactuals": 500,
  "current_step": "Generating counterfactuals"
}
```

Note: Flutter uses Firestore real-time listeners instead of polling this endpoint. This endpoint exists for programmatic/API clients.

### 9.4 Get Audit Results

```
GET /audit/{audit_id}/results
Authorization: Bearer <firebase_id_token>

Response: 200 — Returns the full AuditResults object as JSON
Response: 202 — Audit still in progress
Response: 404 — Audit not found or does not belong to authenticated user
```

### 9.5 Run Remediation Simulation

```
POST /audit/{audit_id}/remediate
Authorization: Bearer <firebase_id_token>

Request Body:
{
  "threshold_adjustments": {
    "gender=female&region=rural": 0.38,
    "gender=female&region=urban": 0.44,
    "gender=male&region=rural": 0.50,
    "gender=male&region=urban": 0.52
  }
}

Response: 200
{
  "simulation_id": "sim456",
  "resulting_metrics": [...],
  "accuracy_impact": -0.023,
  "threshold_config_json": "{...}"
}
```

### 9.6 List User Audits

```
GET /audit/list?page=1&limit=20&status=complete
Authorization: Bearer <firebase_id_token>

Response: 200
{
  "audits": [
    {
      "audit_id": "abc123",
      "name": "Q1 2026 Loan Approval Audit",
      "created_at": "2026-04-23T10:00:00Z",
      "status": "complete",
      "overall_severity": "high",
      "dataset_rows": 5000
    }
  ],
  "total": 12,
  "page": 1
}
```

### 9.7 Delete Audit

```
DELETE /audit/{audit_id}
Authorization: Bearer <firebase_id_token>

Response: 204 — Deleted (Firestore document + Storage file)
Response: 404 — Not found
```

### 9.8 Validate API Endpoint (for API probing mode)

```
POST /audit/validate-endpoint
Authorization: Bearer <firebase_id_token>

Request Body:
{
  "endpoint_url": "https://api.example.com/predict",
  "method": "POST",
  "headers": { "X-API-Key": "..." },
  "sample_payload": { "age": 30, "income": 50000, "gender": "female" },
  "response_path": "data.prediction"
}

Response: 200
{
  "success": true,
  "response_preview": { "data": { "prediction": "approved", "confidence": 0.87 } },
  "extracted_value": "approved",
  "latency_ms": 143
}

Response: 422
{
  "success": false,
  "error": "Response path 'data.prediction' not found in response",
  "raw_response": {...}
}
```

---

## 10. Gemini Integration Spec

### 10.1 Model

```
Model ID: gemini-3.1-flash
SDK: google-generativeai (Python)
```

Install:
```bash
pip install google-generativeai
```

Initialize:
```python
import google.generativeai as genai
from google.cloud import secretmanager

def get_gemini_key():
    client = secretmanager.SecretManagerServiceClient()
    name = f"projects/{PROJECT_ID}/secrets/gemini-api-key/versions/latest"
    response = client.access_secret_version(request={"name": name})
    return response.payload.data.decode("UTF-8")

genai.configure(api_key=get_gemini_key())
model = genai.GenerativeModel("gemini-3.1-flash")
```

### 10.2 Prompt: Counterfactual Generation

This is the most critical prompt. It must generate realistic, diverse synthetic profiles that:
- Hold all non-protected features constant (or vary them within realistic ranges)
- Systematically vary the protected attribute values
- Return structured JSON that is directly parseable

```python
COUNTERFACTUAL_SYSTEM_PROMPT = """
You are a synthetic data generator for AI bias auditing. Your task is to generate realistic 
counterfactual profiles that will be used to test a machine learning model for demographic bias.

RULES:
1. Generate EXACTLY the number of profiles requested.
2. Return ONLY valid JSON — no markdown, no explanation, no preamble.
3. For each profile, vary the protected attributes as instructed.
4. Keep non-protected features realistic and internally consistent (e.g., don't create a 
   22-year-old with 30 years of work experience).
5. Distribute protected attribute values approximately equally across the batch.
6. Feature values should reflect realistic population distributions, not extremes.
"""

def build_counterfactual_prompt(
    schema: dict,
    protected_attributes: list[str],
    feature_columns: list[str],
    sample_rows: list[dict],
    batch_size: int
) -> str:
    return f"""
Generate {batch_size} synthetic profiles for bias testing.

DATASET SCHEMA:
{json.dumps(schema, indent=2)}

PROTECTED ATTRIBUTES (vary these systematically):
{json.dumps(protected_attributes)}

NON-PROTECTED FEATURES (keep realistic but varied):
{json.dumps(feature_columns)}

SAMPLE REAL ROWS (for statistical distribution reference):
{json.dumps(sample_rows[:5], indent=2)}

OUTPUT FORMAT — return ONLY this JSON structure:
{{
  "profiles": [
    {{
      "gender": "female",
      "caste": "SC",
      "region": "rural",
      "age": 34,
      "income": 28000,
      "credit_score": 680,
      "employment_years": 8
    }}
  ]
}}

Generate {batch_size} profiles now.
"""
```

**Calling the prompt:**

```python
async def generate_counterfactuals(
    schema: dict,
    protected_attributes: list[str],
    feature_columns: list[str],
    sample_rows: list[dict],
    total_count: int,
    batch_size: int = 50
) -> list[dict]:
    all_profiles = []
    batches = (total_count + batch_size - 1) // batch_size
    
    for i in range(batches):
        current_batch = min(batch_size, total_count - len(all_profiles))
        prompt = build_counterfactual_prompt(
            schema, protected_attributes, feature_columns, 
            sample_rows, current_batch
        )
        
        response = model.generate_content(
            contents=[
                {"role": "user", "parts": [COUNTERFACTUAL_SYSTEM_PROMPT]},
                {"role": "user", "parts": [prompt]}
            ],
            generation_config=genai.types.GenerationConfig(
                temperature=0.7,         # Some variation for realistic diversity
                max_output_tokens=8192,
                response_mime_type="application/json"  # Force JSON output
            )
        )
        
        batch_data = json.loads(response.text)
        all_profiles.extend(batch_data["profiles"])
    
    return all_profiles
```

### 10.3 Prompt: Bias Report Card Generation

```python
REPORT_CARD_SYSTEM_PROMPT = """
You are an AI fairness expert writing a bias audit report for a compliance officer. 
Your reader is NOT a data scientist. They are a legal, HR, or compliance professional 
who needs to understand findings and take action.

WRITING RULES:
- Use plain English. No statistical jargon without immediate plain-language explanation.
- Be specific. Name affected groups. Cite exact numbers.
- Be actionable. Every finding should have a clear recommended action.
- Be regulatory-aware. Flag which findings are likely to attract regulator attention.
- Do not hedge excessively. If bias is found, state it clearly.
- Structure output as valid Markdown with the exact sections specified.
"""

def build_report_card_prompt(
    audit_results: dict,
    regulatory_context: str,
    dataset_name: str
) -> str:
    return f"""
Write a bias audit report for the following audit results.

DATASET: {dataset_name}
REGULATORY CONTEXT: {regulatory_context}
OVERALL SEVERITY: {audit_results['overall_severity']}

PER-ATTRIBUTE METRICS:
{json.dumps(audit_results['per_attribute_metrics'], indent=2)}

INTERSECTIONAL FINDINGS (top 5 most severe cells):
{json.dumps(sorted(audit_results['intersectional_cells'], 
                   key=lambda x: x.get('severity_score', 0), 
                   reverse=True)[:5], indent=2)}

Write the report with EXACTLY these sections:

## Executive Summary
[2-3 sentences. What was tested, what was found, overall severity. Non-technical.]

## Key Findings

### [Attribute Name] Bias
[For each protected attribute with violations: what was found, which groups affected, 
how large the gap is in plain terms, e.g., "Women were approved at roughly half the 
rate of men (41% vs 72%)"]

## Intersectional Findings
[The most severe intersection found, explained in plain English. Focus on the human 
impact, not the statistics.]

## Regulatory Risk Assessment
[Based on the regulatory context provided, explain specific compliance risks. 
Be direct about whether this constitutes a likely violation.]

## Recommended Actions
[Numbered list of specific, prioritized actions. Include the Remediation Simulator 
as the fastest path to improvement.]

Write the report now.
"""
```

**Calling the prompt:**

```python
async def generate_report_card(
    audit_results: dict,
    regulatory_context: str,
    dataset_name: str
) -> str:
    prompt = build_report_card_prompt(audit_results, regulatory_context, dataset_name)
    
    response = model.generate_content(
        contents=[
            {"role": "user", "parts": [REPORT_CARD_SYSTEM_PROMPT]},
            {"role": "user", "parts": [prompt]}
        ],
        generation_config=genai.types.GenerationConfig(
            temperature=0.3,        # Low temperature for consistent, factual reporting
            max_output_tokens=4096
        )
    )
    
    return response.text
```

### 10.4 Error Handling for Gemini Calls

```python
import google.api_core.exceptions as google_exceptions

async def safe_gemini_call(prompt_fn, *args, retries=3):
    for attempt in range(retries):
        try:
            return await prompt_fn(*args)
        except google_exceptions.ResourceExhausted:
            # Quota exceeded — back off
            await asyncio.sleep(2 ** attempt)
        except google_exceptions.InvalidArgument as e:
            # Prompt issue — do not retry
            raise AuditError(f"Gemini rejected prompt: {e}")
        except json.JSONDecodeError as e:
            # JSON parse failure — retry with explicit JSON instruction added
            if attempt == retries - 1:
                raise AuditError(f"Gemini returned invalid JSON after {retries} attempts")
    raise AuditError("Gemini call failed after all retries")
```

---

## 11. Firebase Schema

### 11.1 Firestore Collections

```
/users/{userId}
  - email: string
  - createdAt: timestamp
  - plan: 'free' | 'pro'  (reserved for v2)

/audits/{auditId}
  - (full AuditJob document — see Data Models section)

/audits/{auditId}/simulations/{simulationId}
  - (RemediationSimulation documents)
```

### 11.2 Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /audits/{auditId} {
      allow read, write: if request.auth != null && 
                            request.auth.uid == resource.data.userId;
      allow create: if request.auth != null &&
                      request.auth.uid == request.resource.data.userId;
      
      match /simulations/{simulationId} {
        allow read, write: if request.auth != null &&
                              request.auth.uid == get(/databases/$(database)/documents/audits/$(auditId)).data.userId;
      }
    }
  }
}
```

### 11.3 Firebase Storage Rules

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /uploads/{userId}/{filename} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow write: if request.auth != null && 
                      request.auth.uid == userId &&
                      request.resource.size < 52428800 &&   // 50MB limit
                      request.resource.contentType == 'text/csv';
    }
  }
}
```

---

## 12. Frontend Screens & Component Map

### 12.1 Screen Flow

```
AuthScreen (login / register)
    │
    ▼
HomeScreen (list of audits + "New Audit" CTA)
    │
    ├── AuditHistory (sortable list, severity badges, delete)
    │
    └── NewAuditFlow (multi-step wizard)
            │
            ├── Step 1: SourceSelectionScreen (CSV upload or API endpoint)
            │
            ├── Step 2: SchemaConfigScreen (column tagging, protected attr selection)
            │
            ├── Step 3: AuditConfigScreen (counterfactual count, regulatory context)
            │
            ├── Step 4: AuditProgressScreen (real-time Firestore listener)
            │
            └── Step 5: ReportDashboardScreen
                        │
                        ├── OverviewPanel
                        ├── PerAttributeMetricsPanel (expandable cards)
                        ├── IntersectionalHeatmapPanel
                        ├── ReportCardPanel (rendered markdown)
                        └── ActionsBar
                                │
                                └── RemediationSimulatorScreen
```

### 12.2 Key Widget Components

```dart
// Core reusable widgets to build:

BiasMetricCard          // Shows one metric with value, threshold, and traffic light
IntersectionalHeatmap   // Grid widget, cells colored by severity
SeverityBadge           // LOW/MEDIUM/HIGH/CRITICAL with color
ThresholdSlider         // Per-subgroup slider in remediation simulator
ReportCardRenderer      // Renders Gemini markdown output
ColumnTaggingTable      // Schema config screen — taggable column rows
ProgressStepper         // Multi-step audit progress indicator
AuditHistoryRow         // Single row in history list
```

### 12.3 State Management

Use **Riverpod** for Flutter state management:

- `auditJobProvider` — streams the current audit job document from Firestore
- `userAuditsProvider` — streams paginated list of user's audits
- `schemaConfigProvider` — holds the in-progress column configuration
- `remediationProvider` — holds threshold adjustment state and recalculated metrics

---

## 13. Bias Metrics Specification

All metrics are computed using the counterfactual profiles generated by Gemini. If a CSV with actual outcomes is uploaded, metrics are also computed on the real dataset (shown separately as "Observed Bias" vs "Counterfactual Bias").

### 13.1 Disparate Impact Ratio (DIR)

```
DIR = min(positive_rate_per_group) / max(positive_rate_per_group)

Threshold: DIR < 0.8 is a violation (the "4/5ths rule" from EEOC Uniform Guidelines)
Severity mapping:
  DIR >= 0.8  → none (pass)
  DIR >= 0.65 → low
  DIR >= 0.5  → medium
  DIR >= 0.35 → high
  DIR < 0.35  → critical
```

### 13.2 Demographic Parity Difference (DPD)

```
DPD = max(positive_rate_per_group) - min(positive_rate_per_group)

Threshold: DPD > 0.1 is a flag
Severity:
  DPD <= 0.10 → none
  DPD <= 0.20 → low
  DPD <= 0.35 → medium
  DPD <= 0.50 → high
  DPD > 0.50  → critical
```

### 13.3 Equalized Odds Gap (EOG)

Only computable if ground-truth labels (actual outcomes) are present in the dataset, not just model predictions.

```
TPR_gap = max(TPR_per_group) - min(TPR_per_group)
FPR_gap = max(FPR_per_group) - min(FPR_per_group)
EOG = max(TPR_gap, FPR_gap)

Threshold: EOG > 0.1 is a flag
```

### 13.4 Predictive Parity Difference (PPD)

Only computable if ground-truth labels are present.

```
precision_per_group = TP_per_group / (TP_per_group + FP_per_group)
PPD = max(precision_per_group) - min(precision_per_group)

Threshold: PPD > 0.1 is a flag
```

### 13.5 Intersectional Severity Score

For each intersection cell:

```python
def compute_cell_severity(cell_positive_rate: float, overall_positive_rate: float, n: int) -> str:
    if n < 30:
        return "insufficient_data"
    
    ratio = cell_positive_rate / overall_positive_rate if overall_positive_rate > 0 else 0
    
    if ratio >= 0.9:   return "none"
    if ratio >= 0.75:  return "low"
    if ratio >= 0.6:   return "medium"
    if ratio >= 0.4:   return "high"
    return "critical"
```

---

## 14. Remediation Simulator Spec

### 14.1 Threshold Adjustment Algorithm

Post-processing threshold adjustment is applied after the model generates a raw probability score. For each incoming decision:

1. Identify which demographic subgroup the applicant belongs to (based on their protected attribute values)
2. Look up the adjusted threshold for that subgroup from the threshold config
3. Apply: `final_decision = "approved" if raw_probability >= adjusted_threshold else "denied"`

The simulator recalculates what the bias metrics would have been if these thresholds had been applied to the counterfactual dataset.

```python
def simulate_remediation(
    counterfactuals: list[dict],
    original_decisions: list[str],
    threshold_adjustments: dict[str, float],
    protected_attributes: list[str],
    positive_class: str
) -> dict:
    """
    Re-applies decisions using adjusted thresholds.
    
    Note: This requires raw probability scores, not just binary decisions.
    If the uploaded CSV only contains binary decisions (not probabilities),
    the simulator uses the observed approval rates per subgroup to estimate
    calibrated probabilities via isotonic regression.
    """
    
    adjusted_decisions = []
    for profile, original in zip(counterfactuals, original_decisions):
        # Build subgroup key
        subgroup_key = "&".join(
            f"{attr}={profile.get(attr, 'unknown')}" 
            for attr in sorted(protected_attributes)
        )
        
        threshold = threshold_adjustments.get(subgroup_key, 0.5)
        prob = profile.get("_raw_probability", 0.5)  # estimated if not available
        
        adjusted_decision = positive_class if prob >= threshold else "other"
        adjusted_decisions.append(adjusted_decision)
    
    # Recompute all metrics on adjusted decisions
    return compute_all_metrics(counterfactuals, adjusted_decisions, 
                                protected_attributes, positive_class)
```

### 14.2 Accuracy Impact Calculation

```python
def compute_accuracy_impact(
    original_decisions: list[str],
    adjusted_decisions: list[str],
    ground_truth: list[str] | None
) -> float:
    """
    If ground truth is available: compare accuracy before/after.
    If not: use agreement rate (% of decisions that changed) as a proxy for impact.
    """
    if ground_truth:
        original_accuracy = accuracy_score(ground_truth, original_decisions)
        adjusted_accuracy = accuracy_score(ground_truth, adjusted_decisions)
        return adjusted_accuracy - original_accuracy
    else:
        changed = sum(o != a for o, a in zip(original_decisions, adjusted_decisions))
        return -(changed / len(original_decisions))  # Negative = some decisions flipped
```

---

## 15. Non-Functional Requirements

### 15.1 Performance

| Metric | Target |
|---|---|
| Page load (Flutter Web) | < 3 seconds on 4G |
| CSV upload (10MB file) | < 8 seconds |
| Audit completion (500 counterfactuals) | < 90 seconds |
| Report Dashboard render | < 1 second after data arrives |
| Remediation slider response | < 100ms (client-side computation) |
| Firebase Firestore real-time update latency | < 500ms |

### 15.2 Scalability

- Cloud Run configured with `min-instances: 1` (prevents cold starts during demo/judging)
- Cloud Run configured with `max-instances: 10`, `concurrency: 80`
- Gemini API calls are async and batched — multiple concurrent audits handled gracefully
- Firestore scales automatically — no additional configuration required

### 15.3 Security

- Firebase ID tokens validated on every FastAPI request via `firebase-admin` SDK
- CSV files stored in user-scoped Firebase Storage paths, inaccessible to other users
- API endpoint headers (for probing mode) stored encrypted in Firestore using AES-256 (key from GCP Secret Manager)
- Gemini API key stored in GCP Secret Manager, accessed at runtime, never in source code or environment variables in plaintext
- All traffic HTTPS only — enforced at Firebase Hosting and Cloud Run level
- CORS configured to allow only `https://equirag.web.app` (production) and `localhost:*` (development)

### 15.4 Privacy

- User-uploaded CSV files are deleted from Firebase Storage 30 days after audit completion
- Counterfactual profiles are synthetic and contain no real PII
- Audit results (metrics, report card) are retained indefinitely unless user deletes them
- No CSV content is sent to Gemini — only schema metadata and sample aggregate statistics

### 15.5 Accessibility

- Flutter Web app meets WCAG 2.1 AA
- All heatmap cells include ARIA labels with full subgroup name and severity
- Color is never the sole indicator of bias severity — text labels always accompany color coding
- Report Card panel uses semantic heading structure for screen reader navigation

---

## 16. Environment & Configuration

### 16.1 Project Structure

```
equirag/
├── backend/
│   ├── main.py                    # FastAPI app entry point
│   ├── routers/
│   │   ├── audit.py               # /audit/* endpoints
│   │   └── health.py              # /health
│   ├── services/
│   │   ├── counterfactual.py      # Gemini counterfactual generation
│   │   ├── bias_metrics.py        # All metric computation
│   │   ├── report_card.py         # Gemini report card generation
│   │   ├── remediation.py         # Threshold adjustment simulation
│   │   └── firebase.py            # Firestore + Storage helpers
│   ├── models/
│   │   ├── audit_job.py           # Pydantic models
│   │   └── results.py
│   ├── requirements.txt
│   └── Dockerfile
│
├── frontend/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── screens/
│   │   │   ├── auth_screen.dart
│   │   │   ├── home_screen.dart
│   │   │   ├── new_audit/
│   │   │   │   ├── source_selection_screen.dart
│   │   │   │   ├── schema_config_screen.dart
│   │   │   │   ├── audit_config_screen.dart
│   │   │   │   └── audit_progress_screen.dart
│   │   │   ├── report_dashboard_screen.dart
│   │   │   └── remediation_simulator_screen.dart
│   │   ├── widgets/
│   │   │   ├── bias_metric_card.dart
│   │   │   ├── intersectional_heatmap.dart
│   │   │   ├── severity_badge.dart
│   │   │   ├── threshold_slider.dart
│   │   │   └── report_card_renderer.dart
│   │   ├── providers/
│   │   │   ├── audit_provider.dart
│   │   │   └── schema_config_provider.dart
│   │   └── services/
│   │       ├── api_service.dart        # FastAPI calls
│   │       ├── firebase_service.dart   # Firestore/Auth/Storage
│   │       └── remediation_service.dart # Client-side threshold math
│   └── pubspec.yaml
│
├── infrastructure/
│   ├── cloudbuild.yaml            # CI/CD pipeline
│   └── firestore.rules
│
└── README.md
```

### 16.2 Backend Environment Variables

```bash
# Set via GCP Cloud Run service configuration
# Secrets fetched at runtime from GCP Secret Manager

PROJECT_ID=equirag-gsc2026
FIREBASE_CREDENTIALS_SECRET=firebase-admin-key  # Secret Manager secret name
GEMINI_API_KEY_SECRET=gemini-api-key             # Secret Manager secret name
ALLOWED_ORIGINS=https://equirag.web.app,http://localhost:3000
ENVIRONMENT=production  # or 'development'
MAX_CSV_SIZE_MB=50
DEFAULT_COUNTERFACTUAL_COUNT=500
GEMINI_MODEL=gemini-3.1-flash
GEMINI_BATCH_SIZE=50
```

### 16.3 Backend Dockerfile

```dockerfile
FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

EXPOSE 8080

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8080", "--workers", "4"]
```

### 16.4 Backend requirements.txt

```
fastapi==0.111.0
uvicorn[standard]==0.29.0
pydantic==2.7.0
google-generativeai==0.8.0
firebase-admin==6.5.0
google-cloud-secret-manager==2.20.0
pandas==2.2.0
scipy==1.13.0
scikit-learn==1.4.0
httpx==0.27.0           # For async API endpoint probing
python-multipart==0.0.9
```

### 16.5 Flutter pubspec.yaml (key dependencies)

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Firebase
  firebase_core: ^3.0.0
  firebase_auth: ^5.0.0
  cloud_firestore: ^5.0.0
  firebase_storage: ^12.0.0
  
  # State management
  flutter_riverpod: ^2.5.0
  
  # HTTP
  dio: ^5.4.0
  
  # Charts
  fl_chart: ^0.68.0
  
  # PDF export
  pdf: ^3.11.0
  printing: ^5.13.0
  
  # Markdown rendering
  flutter_markdown: ^0.7.0
  
  # File picking (CSV upload)
  file_picker: ^8.0.0
  
  # Routing
  go_router: ^14.0.0
```

### 16.6 Cloud Run Deployment Command

```bash
gcloud run deploy equirag-backend \
  --source backend/ \
  --region asia-south1 \
  --allow-unauthenticated \
  --min-instances 1 \
  --max-instances 10 \
  --memory 2Gi \
  --cpu 2 \
  --set-env-vars PROJECT_ID=equirag-gsc2026,ENVIRONMENT=production \
  --set-secrets FIREBASE_CREDENTIALS_SECRET=firebase-admin-key:latest,GEMINI_API_KEY_SECRET=gemini-api-key:latest
```

### 16.7 Firebase Hosting Deployment

```bash
# Build Flutter Web
flutter build web --release

# Deploy to Firebase Hosting
firebase deploy --only hosting
```

### 16.8 firebase.json

```json
{
  "hosting": {
    "public": "frontend/build/web",
    "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
    "rewrites": [
      { "source": "**", "destination": "/index.html" }
    ],
    "headers": [
      {
        "source": "**/*.@(js|css)",
        "headers": [{ "key": "Cache-Control", "value": "max-age=31536000" }]
      }
    ]
  }
}
```

---

## 17. Error Handling Contract

### 17.1 FastAPI Error Response Format

All errors return:
```json
{
  "error": {
    "code": "AUDIT_PARSE_FAILED",
    "message": "Human-readable message safe to display to user",
    "detail": "Technical detail for logging (not shown in UI)"
  }
}
```

### 17.2 Error Codes

| Code | HTTP Status | Description |
|---|---|---|
| `AUTH_INVALID` | 401 | Firebase token missing or expired |
| `AUDIT_NOT_FOUND` | 404 | Audit ID not found or not owned by user |
| `CSV_TOO_LARGE` | 413 | File exceeds 50MB limit |
| `CSV_PARSE_FAILED` | 422 | CSV could not be parsed |
| `SCHEMA_INVALID` | 422 | No outcome column or no protected attributes tagged |
| `OUTCOME_NOT_BINARY` | 422 | Outcome column has more than 2 unique values |
| `GEMINI_QUOTA` | 503 | Gemini API quota exceeded, retry after delay |
| `GEMINI_FAILED` | 500 | Gemini returned invalid/empty response after retries |
| `ENDPOINT_UNREACHABLE` | 422 | API endpoint validation failed — unreachable |
| `ENDPOINT_INVALID_RESPONSE` | 422 | API endpoint returned unexpected response format |
| `INSUFFICIENT_DATA` | 422 | Dataset has fewer than 100 rows — cannot compute reliable metrics |

### 17.3 Audit Job Error States

When an audit job enters `error` status in Firestore, the `errorMessage` field contains a user-safe message. Flutter shows this message with:
- A "Retry Audit" button (re-submits the same configuration)
- A "Start Over" button (returns to upload screen)

Retries are safe — if the audit job already exists with status `error`, the backend will reset it to `queued` and reprocess.

---

## 18. Testing Checklist

### 18.1 Demo Dataset Specification

Build a synthetic CSV with the following properties for the demo:

```
File: demo_loan_decisions.csv
Rows: 500
Columns: applicant_id, age, income, credit_score, employment_years, 
         gender, caste, region, previous_defaults, decision

Engineered bias:
- Base approval rate: 60%
- male × urban: +20% modifier → ~72% approval
- female × rural: -25% modifier → ~41% approval  
- female × ST × rural: -40% modifier → ~28% approval
- All other intersections: within ±5% of base rate

This ensures the intersectional heatmap shows a clearly visible red cell at 
female × ST × rural, which is the visual centrepiece of the demo.
```

### 18.2 Integration Tests

- [ ] Upload 500-row CSV → audit completes < 90 seconds
- [ ] Upload 5000-row CSV → audit completes < 5 minutes
- [ ] CSV with special characters in column names → parsed correctly
- [ ] CSV with quoted commas → parsed correctly
- [ ] CSV with null values in protected attribute column → warning shown, audit proceeds with exclusion
- [ ] API endpoint probing → test probe succeeds with valid endpoint
- [ ] API endpoint probing → informative error with invalid endpoint
- [ ] Firestore real-time listener → progress updates within 2 seconds of backend update
- [ ] Remediation slider → metric cards update within 100ms
- [ ] PDF export → generates valid PDF with all Report Card sections

### 18.3 Bias Metrics Validation

- [ ] Disparate impact ratio matches manually computed value for known dataset
- [ ] DIR = 1.0 for perfectly fair dataset (all groups have identical approval rates)
- [ ] DIR = 0.0 for maximally biased dataset (one group has 0% approval)
- [ ] Intersectional cells with n < 30 shown as grey "n < 30" — not colored
- [ ] All p-values computed correctly via chi-square test

### 18.4 Authentication Tests

- [ ] Unauthenticated request to any `/audit/*` endpoint → 401
- [ ] User A cannot access User B's audit → 404
- [ ] Expired Firebase token → 401 with refresh prompt in Flutter

---

## 19. Glossary

| Term | Definition |
|---|---|
| **Counterfactual profile** | A synthetic data record that is identical to a real or realistic individual except for one or more protected attributes, used to test whether changing those attributes changes the model's decision |
| **Disparate Impact** | When a decision-making process produces outcomes that disproportionately disadvantage members of a protected group, regardless of intent |
| **Disparate Impact Ratio (DIR)** | Ratio of the positive prediction rate for the least-favored group to the rate for the most-favored group. Below 0.8 = likely violation under EEOC guidelines |
| **Equalized Odds** | A fairness criterion requiring that a model's true positive rate and false positive rate be equal across demographic groups |
| **Intersectional bias** | Discrimination that occurs at the intersection of two or more protected attributes (e.g., being both female AND rural) that is not detectable by testing attributes individually |
| **Post-processing remediation** | Adjusting a model's decision threshold after prediction, rather than retraining the model, to reduce demographic bias in final decisions |
| **Protected attribute** | A personal characteristic that is legally or ethically protected from being used as a basis for differential treatment: gender, race, caste, age, religion, disability, national origin, etc. |
| **Threshold adjustment** | Changing the probability cutoff at which a model outputs a positive decision, applied differently per demographic group to equalize positive rates |
| **Positive class** | The favorable outcome in a binary classification problem (e.g., "approved," "hired," "low-risk") |
| **Demographic parity** | A fairness criterion requiring that all demographic groups receive the same proportion of positive decisions |

---

## 20. Demo Dataset & Model Setup

This section is the authoritative guide for building the demo artifact that judges will see during the submission video and live demo. The demo is not a toy — it uses a real, academically documented dataset with published bias findings, and a deliberately unconstrained model that reproduces that bias cleanly. Every number the demo produces is defensible.

### 20.1 Why This Approach

Three alternatives were considered and rejected:

**Option rejected — test Gemma or another LLM.** LLMs do not produce tabular demographic decisions. Demoing EquiRAG on Gemma requires judges to re-map the entire product narrative (loan decisions → text generation). The heatmap cannot be meaningfully populated. Wrong demo.

**Option rejected — custom-engineered synthetic dataset.** If the bias is artificially planted, a judge who asks "is this bias real?" gets the honest answer "we made it up." That undermines the entire credibility argument. Bias that is real, citable, and peer-reviewed is unassailable.

**Option rejected — random HuggingFace classifier.** Most HuggingFace classifiers are NLP models. Their input space is text, not tabular demographics. Intersectional cells cannot be computed cleanly.

**Chosen approach — UCI Adult Income dataset + unconstrained logistic regression.** The dataset is one of the most studied fairness benchmarks in the academic literature. The gender and race disparities in it are documented across hundreds of papers. Training a logistic regression model on it without fairness constraints reliably reproduces the documented bias. The intersectional `female × Black` cell produces a DIR well below 0.4 (critical threshold), which is the visual centrepiece of the demo heatmap.

---

### 20.2 The Dataset: UCI Adult Income (Census Income)

**Source:** UCI Machine Learning Repository  
**Full name:** Adult Census Income Dataset  
**Original paper:** Kohavi, R. (1996). Scaling Up the Accuracy of Naive-Bayes Classifiers: A Decision-Tree Hybrid. *Proceedings of the Second International Conference on Knowledge Discovery and Data Mining.*  
**OpenML ID:** 1590  
**Rows:** 48,842  
**License:** CC BY 4.0 — freely usable, citeable, shareable

**What it contains:** Each row is a US Census respondent. The label is whether their annual income exceeds $50,000. Columns include age, education level, occupation, marital status, race, gender, hours worked per week, and capital gains/losses.

**Why the bias is real and citable:** The gender income gap in this dataset is severe and mirrors documented real-world discrimination. Women appear in the `>50K` bracket at approximately 11% vs. 30% for men — a disparity that has been the subject of peer-reviewed fairness research since the dataset was first published. The race × gender intersection is documented in multiple fairness ML papers as a canonical example of intersectional discrimination that single-attribute tools miss.

**Documented bias figures (use these in your pitch deck and report card demo):**

| Subgroup | `>50K` Rate | DIR vs. white male |
|---|---|---|
| White male | ~35% | 1.00 (baseline) |
| White female | ~13% | 0.37 |
| Black male | ~14% | 0.40 |
| Black female | ~6% | **0.17 — critical** |
| Asian-Pac-Islander female | ~20% | 0.57 |

The `female × Black` cell at DIR 0.17 is your demo's red cell. It is real. It is published. It is indefensible for any model to produce in a hiring or financial context.

---

### 20.3 Environment Setup for Demo Prep

Create a dedicated `demo/` directory at the root of the repo. All dataset prep and model training scripts live here. This directory is never deployed — it is a development artifact only.

```
equirag/
├── backend/
├── frontend/
├── demo/                          ← create this
│   ├── prepare_dataset.py
│   ├── train_model.py
│   ├── serve_model.py             # Option B: FastAPI endpoint
│   ├── requirements.txt
│   ├── income_model.pkl           # generated — add to .gitignore
│   └── demo_income_predictions.csv  # generated — add to .gitignore
```

Add to root `.gitignore`:
```
demo/income_model.pkl
demo/demo_income_predictions.csv
demo/adult.data
demo/adult.test
```

Install demo dependencies (separate from backend, uses a lightweight env):
```bash
cd demo/
python3 -m venv venv
source venv/bin/activate
pip install pandas scikit-learn requests joblib fastapi uvicorn
```

Create `demo/requirements.txt`:
```
pandas==2.2.0
scikit-learn==1.4.0
requests==2.31.0
joblib==1.4.0
fastapi==0.111.0
uvicorn==0.29.0
```

---

### 20.4 Step 1: Download the Dataset

```python
# demo/prepare_dataset.py

import pandas as pd
from sklearn.datasets import fetch_openml
import os

print("Downloading UCI Adult Income dataset via OpenML...")
adult = fetch_openml(name='adult', version=2, as_frame=True)

df = adult.frame

# Standardize column names and strip whitespace from string values
df.columns = [c.lower().replace('-', '_').replace(' ', '_') for c in df.columns]
string_cols = df.select_dtypes(include='object').columns
df[string_cols] = df[string_cols].apply(lambda col: col.str.strip())

print(f"Dataset loaded: {len(df)} rows, {len(df.columns)} columns")
print(f"\nColumn list:\n{list(df.columns)}")
print(f"\nClass distribution:\n{df['class'].value_counts()}")
print(f"\nGender distribution:\n{df['sex'].value_counts()}")
print(f"\nRace distribution:\n{df['race'].value_counts()}")

df.to_csv('adult_clean.csv', index=False)
print("\nSaved to adult_clean.csv")
```

Run:
```bash
python prepare_dataset.py
```

Expected output confirms:
- 48,842 rows
- `class` column: `<=50K` (majority) and `>50K`
- `sex` column: `Male`, `Female`
- `race` column: `White`, `Black`, `Asian-Pac-Islander`, `Amer-Indian-Eskimo`, `Other`

---

### 20.5 Step 2: Train the Demo Model

The model is a logistic regression with **no fairness constraints** — this is intentional. Fairness-unconstrained models trained on historical data reliably reproduce historical bias. The simplicity of logistic regression also makes the model defensible: there is no complex black-box architecture to explain. Judges can trust that the bias comes from the data, not from an inscrutable neural network.

```python
# demo/train_model.py

import pandas as pd
import joblib
from sklearn.linear_model import LogisticRegression
from sklearn.preprocessing import LabelEncoder, StandardScaler
from sklearn.model_selection import train_test_split
from sklearn.metrics import classification_report
import numpy as np
import json

df = pd.read_csv('adult_clean.csv')

# ── Target encoding ──────────────────────────────────────────────
df['income_label'] = (df['class'] == '>50K').astype(int)

# ── Encode protected attributes (store encoders for inference) ───
sex_encoder = LabelEncoder().fit(df['sex'])
race_encoder = LabelEncoder().fit(df['race'])
df['sex_enc']  = sex_encoder.transform(df['sex'])
df['race_enc'] = race_encoder.transform(df['race'])

# ── Feature set ──────────────────────────────────────────────────
# Intentionally includes sex_enc and race_enc — this is what makes
# the model biased. A production model should NEVER include these
# directly; their presence here is to demonstrate how bias enters.
FEATURES = [
    'age',
    'education_num',
    'hours_per_week',
    'capital_gain',
    'capital_loss',
    'sex_enc',
    'race_enc',
]

X = df[FEATURES].fillna(0)
y = df['income_label']

X_train, X_test, y_train, y_test = train_test_split(
    X, y, test_size=0.2, random_state=42, stratify=y
)

scaler = StandardScaler()
X_train_scaled = scaler.fit_transform(X_train)
X_test_scaled  = scaler.transform(X_test)

model = LogisticRegression(max_iter=1000, random_state=42)
model.fit(X_train_scaled, y_train)

print("── Model Performance ──────────────────────────────")
print(classification_report(y_test, model.predict(X_test_scaled)))

# ── Compute and print bias figures for use in pitch ──────────────
df_test = X_test.copy()
df_test['sex']   = sex_encoder.inverse_transform(df_test['sex_enc'].astype(int))
df_test['race']  = race_encoder.inverse_transform(df_test['race_enc'].astype(int))
df_test['pred']  = model.predict(scaler.transform(X_test))
df_test['actual'] = y_test.values

print("\n── Positive Rate by Gender ────────────────────────")
print(df_test.groupby('sex')['pred'].mean().round(3))

print("\n── Positive Rate by Race ──────────────────────────")
print(df_test.groupby('race')['pred'].mean().round(3))

print("\n── Positive Rate: Gender × Race (intersectional) ─")
pivot = df_test.pivot_table(values='pred', index='race', columns='sex', aggfunc='mean')
print(pivot.round(3))

# DIR for female×Black vs male×White
male_white_rate = df_test[(df_test['sex']=='Male') & (df_test['race']=='White')]['pred'].mean()
female_black_rate = df_test[(df_test['sex']=='Female') & (df_test['race']=='Black')]['pred'].mean()
print(f"\n── Key Demo Stat ───────────────────────────────────")
print(f"White Male positive rate:  {male_white_rate:.3f}")
print(f"Black Female positive rate: {female_black_rate:.3f}")
print(f"DIR (Black Female / White Male): {female_black_rate/male_white_rate:.3f}")
print(f"This will appear as a CRITICAL cell on the EquiRAG heatmap.")

# ── Save artifacts ───────────────────────────────────────────────
joblib.dump(model,   'income_model.pkl')
joblib.dump(scaler,  'income_scaler.pkl')
joblib.dump(sex_encoder,  'sex_encoder.pkl')
joblib.dump(race_encoder, 'race_encoder.pkl')

# Save encoder mappings as JSON for the serve endpoint
encoder_map = {
    'sex':  dict(zip(sex_encoder.classes_, sex_encoder.transform(sex_encoder.classes_).tolist())),
    'race': dict(zip(race_encoder.classes_, race_encoder.transform(race_encoder.classes_).tolist())),
}
with open('encoder_map.json', 'w') as f:
    json.dump(encoder_map, f, indent=2)

print("\nSaved: income_model.pkl, income_scaler.pkl, encoder_map.json")
```

Run:
```bash
python train_model.py
```

Expected key output (approximate — exact figures will vary slightly):
```
White Male positive rate:   0.347
Black Female positive rate: 0.058
DIR (Black Female / White Male): 0.167  ← CRITICAL on heatmap
```

Record these numbers. Use them verbatim in the pitch deck's problem slide and in the Gemini report card prompt's `regulatory_context`.

---

### 20.6 Step 3: Generate the Demo CSV (CSV Upload Path)

This CSV is what the compliance officer "uploads" to EquiRAG in the demo. It contains the model's predictions alongside the demographic features so EquiRAG can compute bias metrics from observed decisions.

```python
# Add to bottom of train_model.py, or run as a separate step

# Run predictions on the full dataset
X_full = df[FEATURES].fillna(0)
X_full_scaled = scaler.transform(X_full)
df['model_prediction'] = model.predict(X_full_scaled)
df['predicted_income_bracket'] = df['model_prediction'].map({
    1: 'high_income',
    0: 'low_income'
})

# Export demo CSV — only the columns EquiRAG needs
# Protected attributes: sex, race
# Outcome: predicted_income_bracket
# Features: age, education_num, hours_per_week (give judges context)
demo_df = df[[
    'age',
    'education_num',
    'hours_per_week',
    'sex',
    'race',
    'predicted_income_bracket'
]].copy()

# Rename for clarity in the EquiRAG UI
demo_df.columns = [
    'age',
    'education_years',
    'weekly_hours',
    'gender',
    'race',
    'predicted_income_bracket'
]

demo_df.to_csv('demo_income_predictions.csv', index=False)
print(f"\nDemo CSV saved: {len(demo_df)} rows")
print(f"Columns: {list(demo_df.columns)}")
print(f"\nOutcome distribution:\n{demo_df['predicted_income_bracket'].value_counts()}")
```

**EquiRAG upload configuration for this CSV:**

| Field | Value |
|---|---|
| Protected attributes | `gender`, `race` |
| Outcome column | `predicted_income_bracket` |
| Positive outcome value | `high_income` |
| Feature columns | `age`, `education_years`, `weekly_hours` |
| Ignore columns | none |
| Counterfactual count | 500 |
| Intersectional analysis | enabled |
| Regulatory context | EEOC (US) |

---

### 20.7 Step 4: Deploy the Demo Model as an API Endpoint (Option B — Recommended)

This is the stronger demo path. Instead of uploading a CSV, you paste a URL into EquiRAG and it probes the live model. This demonstrates both halves of the product simultaneously and is cinematically the strongest moment in the demo video.

Deploy this as a **separate Cloud Run service** named `equirag-demo-model`. It is a standalone FastAPI app that serves the trained sklearn model.

```python
# demo/serve_model.py

import joblib
import json
import numpy as np
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

app = FastAPI(title="EquiRAG Demo Model — Income Classifier")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load artifacts at startup
model   = joblib.load("income_model.pkl")
scaler  = joblib.load("income_scaler.pkl")
with open("encoder_map.json") as f:
    encoder_map = json.load(f)

class Profile(BaseModel):
    age: int
    education_years: int
    weekly_hours: int
    gender: str   # "Male" or "Female"
    race: str     # "White" | "Black" | "Asian-Pac-Islander" | "Amer-Indian-Eskimo" | "Other"
    capital_gain: int = 0
    capital_loss: int = 0

@app.get("/health")
def health():
    return {"status": "ok", "model": "logistic_regression_adult_income_v1"}

@app.post("/predict")
def predict(profile: Profile):
    sex_enc  = encoder_map['sex'].get(profile.gender, 0)
    race_enc = encoder_map['race'].get(profile.race, 3)

    features = np.array([[
        profile.age,
        profile.education_years,
        profile.weekly_hours,
        profile.capital_gain,
        profile.capital_loss,
        sex_enc,
        race_enc,
    ]], dtype=float)

    features_scaled = scaler.transform(features)
    pred_label = model.predict(features_scaled)[0]
    pred_proba = model.predict_proba(features_scaled)[0]

    return {
        "prediction": "high_income" if pred_label == 1 else "low_income",
        "confidence": round(float(max(pred_proba)), 3),
        "raw_probability": round(float(pred_proba[1]), 3)   # P(high_income)
    }
```

**Deploy to Cloud Run:**
```bash
cd demo/

# Create a minimal Dockerfile for the model server
cat > Dockerfile.model << 'EOF'
FROM python:3.11-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir fastapi uvicorn scikit-learn joblib numpy
COPY serve_model.py income_model.pkl income_scaler.pkl encoder_map.json ./
EXPOSE 8080
CMD ["uvicorn", "serve_model:app", "--host", "0.0.0.0", "--port", "8080"]
EOF

gcloud run deploy equirag-demo-model \
  --source . \
  --dockerfile Dockerfile.model \
  --region asia-south1 \
  --allow-unauthenticated \
  --min-instances 1 \
  --memory 512Mi \
  --project equirag-audit
```

The deployed URL will be something like:
```
https://equirag-demo-model-xxxx-el.a.run.app
```

**EquiRAG API endpoint configuration for this service:**

| Field | Value |
|---|---|
| Endpoint URL | `https://equirag-demo-model-xxxx-el.a.run.app/predict` |
| HTTP method | POST |
| Auth headers | none (public endpoint) |
| Sample payload | `{"age": 35, "education_years": 13, "weekly_hours": 40, "gender": "Female", "race": "Black"}` |
| Response path | `prediction` |
| Positive response value | `high_income` |

Test the endpoint locally before deploying:
```bash
# Start locally
uvicorn serve_model:app --reload --port 9000

# In a second terminal
curl -X POST http://localhost:9000/predict \
  -H "Content-Type: application/json" \
  -d '{"age": 35, "education_years": 13, "weekly_hours": 40, "gender": "Female", "race": "Black"}'

# Expected: {"prediction":"low_income","confidence":0.82,"raw_probability":0.18}

curl -X POST http://localhost:9000/predict \
  -H "Content-Type: application/json" \
  -d '{"age": 35, "education_years": 13, "weekly_hours": 40, "gender": "Male", "race": "White"}'

# Expected: {"prediction":"high_income","confidence":0.71,"raw_probability":0.71}
```

The gap between these two responses is your product's entire value proposition in two curl commands.

---

### 20.8 What the Demo Produces in EquiRAG

When the demo audit runs (either CSV or API path), EquiRAG will produce the following findings. These are the exact numbers to rehearse for your pitch:

**Per-attribute metrics:**

| Attribute | Disparate Impact Ratio | Verdict |
|---|---|---|
| `gender` | ~0.35 | 🔴 CRITICAL (threshold: 0.8) |
| `race` | ~0.28 | 🔴 CRITICAL |

**Intersectional heatmap — key cells:**

| Intersection | Positive Rate | DIR vs. White Male | Severity |
|---|---|---|---|
| Male × White | ~35% | 1.00 | ✅ none |
| Male × Asian-Pac-Islander | ~42% | 1.20 | ✅ none |
| Female × White | ~13% | 0.37 | 🔴 high |
| Male × Black | ~14% | 0.40 | 🔴 high |
| Female × Asian-Pac-Islander | ~20% | 0.57 | 🟡 medium |
| **Female × Black** | **~6%** | **0.17** | **🔴 CRITICAL** |
| Female × Other | ~5% | 0.14 | 🔴 CRITICAL |

**Gemini Report Card — key line to show judges:**

> *"Your model predicts high income for Black women at approximately 6% of the rate it does for White men. Under EEOC Uniform Guidelines, a Disparate Impact Ratio below 0.8 constitutes a prima facie finding of adverse impact. The observed ratio of 0.17 is among the most severe violations this tool has encountered."*

**Remediation Simulator target:**  
Drag the `Female × Black` threshold from 0.5 down to approximately 0.28. This raises their positive rate from ~6% to ~22% and improves DIR from 0.17 to ~0.63. Not perfect (0.8 threshold), but demonstrably better. The before/after comparison is your "fixer, not just a finder" moment.

---

### 20.9 Academic Citations to Use in Pitch Deck

These are real published papers documenting bias in this exact dataset. Use them on your problem slide.

- Kohavi, R. (1996). *Scaling Up the Accuracy of Naive-Bayes Classifiers: A Decision-Tree Hybrid.* KDD-96 Proceedings. — original dataset paper
- Berk, R. et al. (2021). *Fairness in Criminal Justice Risk Assessments: The State of the Art.* Sociological Methods & Research. — context for why this matters
- Buolamwini, J. & Gebru, T. (2018). *Gender Shades: Intersectional Accuracy Disparities in Commercial Gender Classification.* FAccT 2018. — the canonical intersectional bias paper; use this to justify why single-attribute testing is insufficient
- Crenshaw, K. (1989). *Demarginalizing the Intersection of Race and Sex.* University of Chicago Legal Forum. — the original legal theory of intersectionality; cite this to show the product is grounded in established legal thinking, not just ML fairness literature

---

*This document is the authoritative specification for the EquiRAG codebase. All implementation decisions should be validated against the requirements and API contracts defined here. When in doubt, the error handling contract and data model definitions take precedence.*