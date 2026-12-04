# Grace code reference

Use this reference to find the owner of a change, inspect a callable’s contract and follow the request across modules. All source links open the same revision.

**Source baseline.** GitHub `dev` at [caeefc32cbdf](https://github.com/Liyourong/grace/tree/caeefc32cbdf5f6bf50c6ed79df757cb269d2355). The catalog covers all 143 files tracked in this revision. The module names below are navigation labels. Grade corresponds to `backend/src/practice`. The dashboard browser and dashboard server have separate entries.

## Contents

- [Request paths](#request-paths)
- [Reading the contracts](#contracts)
- [File index](#files)
- [Paper](#mod-paper) · Paper format, library, folders and generated questions.
- [Auth](#mod-auth) · Identity, verification and session lifecycle.
- [Grade](#mod-grade) · Practice submissions, answer keys, progress and study time.
- [Orchestrator](#mod-orchestrator) · Application startup, shared request handling, operation tracing and serverless integration.
- [Frontend](#mod-frontend) · Learner React application and operator/viewer browser code.
- [Infra](#mod-infra) · Dashboard service, persistence schema, deployment, release tests, documentation and recorded evidence.

<a id="request-paths"></a>

## Request paths

**Create an account**<br>
[`Auth`](#file-frontend-src-app-tsx-s11) → [`register`](#file-backend-src-auth-mod-rs-s13) → [`start_registration`](#file-backend-src-auth-store-rs-s3) → [`deliver`](#file-backend-src-auth-mod-rs-s15) → [`send_code`](#file-backend-src-auth-email-rs-s4). Registration returns HTTP 202 with the email and resend delay. Verification consumes the pending record, creates the account and its first session in a transaction, and returns HTTP 201 with a cookie. See [`verify`](#file-backend-src-auth-store-rs-s7).

**Upload or generate a paper**<br>
[`GeneratePaper`](#file-frontend-src-app-tsx-s44) → [`generate`](#file-backend-src-papers-generate-rs-s1) → [`call`](#file-backend-src-cloud-rs-s1) → [`main`](#file-functions-packages-grace-explain-answer-index-js-s1) → [`parse`](#file-backend-src-papers-rules-rs-s4) → [`save`](#file-backend-src-papers-mod-rs-s3) → [`insert`](#file-backend-src-papers-store-rs-s1). An upload enters at [`upload`](#file-backend-src-papers-mod-rs-s2). Both paths validate the paper and return the saved paper’s ID. The generation handler also checks the requested count and type coverage.

**Submit an answer and resume later**<br>
[`Practice / submit`](#file-frontend-src-practice-tsx-s13) → [`save_answer`](#file-backend-src-practice-mod-rs-s3) → [`grade`](#file-backend-src-practice-rules-rs-s4) → [`save_position`](#file-backend-src-practice-store-rs-s4) → [`save_answer`](#file-backend-src-practice-store-rs-s3). The client submits an option ID or text plus the expected progress revision. The transaction reserves that revision and returns answer feedback, current stats and a new revision. Reopening calls [`detail`](#file-backend-src-papers-mod-rs-s5), which reads saved answers and position in one repeatable-read transaction.

**Explain an existing answer**<br>
[`explainSaved`](#file-frontend-src-practice-tsx-s17) → [`explain_answer`](#file-backend-src-practice-mod-rs-s4) → [`payload`](#file-backend-src-practice-explain-rs-s2) → [`request`](#file-backend-src-practice-explain-rs-s5) → [`call`](#file-backend-src-cloud-rs-s1) → [`main`](#file-functions-packages-grace-explain-answer-index-js-s1). The backend loads the learner’s saved answer and resolves choice IDs to visible text. The Function returns explanation text. The UI discards an obsolete response after the learner changes questions.

**Trace a learner operation**<br>
[`operationId`](#file-frontend-src-api-ts-s1) → [`api`](#file-frontend-src-api-ts-s4) → [`record`](#file-backend-src-observation-rs-s2) → [`save_log`](#file-backend-src-observation-rs-s5) → [`logs`](#file-backend-src-devops-rs-s10) → [`openTrace`](#file-dashboard-logs-js-s6). The group ID links related requests. Middleware adds operation names and stage timings. The operator view reads persistent records and displays the selected trace.

**Watch a scaling rehearsal**<br>
[`operator_control`](#file-backend-src-bin-dashboard-load-test-rs-s11) → [`lease`](#file-backend-src-bin-dashboard-load-test-rs-s8) → [`run`](#file-backend-src-demo-cpu-rs-s1). Application pods generate CPU pulses while leased. Kubernetes evaluates average CPU utilization against its 70% target (2–5 replicas). [`list_watch`](#file-backend-src-bin-dashboard-cluster-rs-s9) projects HPA and Deployment updates. [`finish`](#file-backend-src-bin-dashboard-load-test-rs-s6) records the first over-target sample, first increase in desired replicas, and time to five available replicas separately. [`drawAppCpu`](#file-dashboard-app-js-s42) combines the current sample with the Prometheus trend.

<a id="contracts"></a>

## Reading the contracts

- **Rust.** Each signature gives the parameter names and types. An async signature lists the value after awaiting. `Result<T>` in the learner API carries `AppError` on failure. `Option<T>` permits an absent value. An empty tuple `()` indicates completion. Axum `State`, `Path`, `Body` and `Json` name extractors or response wrappers. See [`backend/src/common.rs`](#file-backend-src-common-rs).
- **Frontend and Function.** TypeScript entries retain source types or compiler-inferred types. Plain JavaScript uses a runtime shape when identifiable. `dynamic JS value` denotes a value whose static type the source leaves open. React components return renderable elements. Event handlers usually return `void` and change component or DOM state. `WebActionEvent` below denotes the incoming HTTP metadata plus either the saved-answer context or paper generation fields.
- **Shared payloads.** `ApiResult<T>` carries either `{ok, status, data, serverDate}` or `{ok, status, error, uncertain}`. `Paper` includes questions, current_question_id, revision and stats. `Stats` counts total, answered, correct, incorrect and unanswered. `Answer` contains the saved answer, grade, reference answer and feedback. See [`frontend/src/api.ts`](#file-frontend-src-api-ts).
- **Scripts.** Python contracts without annotations describe the runtime values used by their callers. Shell functions accept positional strings. Their signatures distinguish stdout, process status and external effects.
- **Navigation.** Each file lists its symbols in source order. Repeated callbacks have separate line links. Inline Rust iterator predicates and command-language expressions belong to the enclosing operation. Configurations, assets and historical evidence have a file entry describing their role.

<a id="files"></a>

## File index

### Paper files

- [`backend/src/papers/default-paper.json`](#file-backend-src-papers-default-paper-json)
- [`backend/src/papers/folders.rs`](#file-backend-src-papers-folders-rs)
- [`backend/src/papers/generate.rs`](#file-backend-src-papers-generate-rs)
- [`backend/src/papers/mod.rs`](#file-backend-src-papers-mod-rs)
- [`backend/src/papers/rules.rs`](#file-backend-src-papers-rules-rs)
- [`backend/src/papers/starters/basic-sentences.json`](#file-backend-src-papers-starters-basic-sentences-json)
- [`backend/src/papers/starters/complex-sentences.json`](#file-backend-src-papers-starters-complex-sentences-json)
- [`backend/src/papers/starters/questions.json`](#file-backend-src-papers-starters-questions-json)
- [`backend/src/papers/starters/relative-clauses.json`](#file-backend-src-papers-starters-relative-clauses-json)
- [`backend/src/papers/starters/simple-subordinate-clauses.json`](#file-backend-src-papers-starters-simple-subordinate-clauses-json)
- [`backend/src/papers/store.rs`](#file-backend-src-papers-store-rs)
- [`examples/french-basics.json`](#file-examples-french-basics-json)
- [`examples/invalid-paper.json`](#file-examples-invalid-paper-json)

### Auth files

- [`backend/src/auth/credentials.sql`](#file-backend-src-auth-credentials-sql)
- [`backend/src/auth/email.rs`](#file-backend-src-auth-email-rs)
- [`backend/src/auth/mod.rs`](#file-backend-src-auth-mod-rs)
- [`backend/src/auth/rules.rs`](#file-backend-src-auth-rules-rs)
- [`backend/src/auth/seed_test_account.sql`](#file-backend-src-auth-seed-test-account-sql)
- [`backend/src/auth/store.rs`](#file-backend-src-auth-store-rs)

### Grade files

- [`backend/src/practice/explain.rs`](#file-backend-src-practice-explain-rs)
- [`backend/src/practice/mod.rs`](#file-backend-src-practice-mod-rs)
- [`backend/src/practice/rules.rs`](#file-backend-src-practice-rules-rs)
- [`backend/src/practice/store.rs`](#file-backend-src-practice-store-rs)
- [`backend/src/practice/time.rs`](#file-backend-src-practice-time-rs)

### Orchestrator files

- [`backend/src/cloud.rs`](#file-backend-src-cloud-rs)
- [`backend/src/common.rs`](#file-backend-src-common-rs)
- [`backend/src/demo_cpu.rs`](#file-backend-src-demo-cpu-rs)
- [`backend/src/devops.rs`](#file-backend-src-devops-rs)
- [`backend/src/main.rs`](#file-backend-src-main-rs)
- [`backend/src/observation.rs`](#file-backend-src-observation-rs)
- [`backend/src/operations.rs`](#file-backend-src-operations-rs)
- [`functions/packages/grace/explain-answer/index.js`](#file-functions-packages-grace-explain-answer-index-js)
- [`functions/project.yml`](#file-functions-project-yml)

### Frontend files

- [`dashboard/app.js`](#file-dashboard-app-js)
- [`dashboard/index.html`](#file-dashboard-index-html)
- [`dashboard/logs.js`](#file-dashboard-logs-js)
- [`dashboard/style.css`](#file-dashboard-style-css)
- [`frontend/.gitignore`](#file-frontend-gitignore)
- [`frontend/.prettierignore`](#file-frontend-prettierignore)
- [`frontend/.prettierrc`](#file-frontend-prettierrc)
- [`frontend/components.json`](#file-frontend-components-json)
- [`frontend/eslint.config.js`](#file-frontend-eslint-config-js)
- [`frontend/index.html`](#file-frontend-index-html)
- [`frontend/package-lock.json`](#file-frontend-package-lock-json)
- [`frontend/package.json`](#file-frontend-package-json)
- [`frontend/src/App.tsx`](#file-frontend-src-app-tsx)
- [`frontend/src/Overview.tsx`](#file-frontend-src-overview-tsx)
- [`frontend/src/PaperLibrary.tsx`](#file-frontend-src-paperlibrary-tsx)
- [`frontend/src/Practice.tsx`](#file-frontend-src-practice-tsx)
- [`frontend/src/api.ts`](#file-frontend-src-api-ts)
- [`frontend/src/components/notice.tsx`](#file-frontend-src-components-notice-tsx)
- [`frontend/src/components/theme-provider.tsx`](#file-frontend-src-components-theme-provider-tsx)
- [`frontend/src/components/ui/alert.tsx`](#file-frontend-src-components-ui-alert-tsx)
- [`frontend/src/components/ui/badge.tsx`](#file-frontend-src-components-ui-badge-tsx)
- [`frontend/src/components/ui/button.tsx`](#file-frontend-src-components-ui-button-tsx)
- [`frontend/src/components/ui/card.tsx`](#file-frontend-src-components-ui-card-tsx)
- [`frontend/src/components/ui/input.tsx`](#file-frontend-src-components-ui-input-tsx)
- [`frontend/src/components/ui/progress.tsx`](#file-frontend-src-components-ui-progress-tsx)
- [`frontend/src/components/ui/textarea.tsx`](#file-frontend-src-components-ui-textarea-tsx)
- [`frontend/src/index.css`](#file-frontend-src-index-css)
- [`frontend/src/lib/utils.ts`](#file-frontend-src-lib-utils-ts)
- [`frontend/src/main.tsx`](#file-frontend-src-main-tsx)
- [`frontend/src/useStudyTime.ts`](#file-frontend-src-usestudytime-ts)
- [`frontend/tsconfig.app.json`](#file-frontend-tsconfig-app-json)
- [`frontend/tsconfig.json`](#file-frontend-tsconfig-json)
- [`frontend/tsconfig.node.json`](#file-frontend-tsconfig-node-json)
- [`frontend/vite.config.ts`](#file-frontend-vite-config-ts)

### Infra files

- [`.dockerignore`](#file-dockerignore)
- [`.github/workflows/grace.yml`](#file-github-workflows-grace-yml)
- [`.gitignore`](#file-gitignore)
- [`Dockerfile`](#file-dockerfile)
- [`README.md`](#file-readme-md)
- [`assets/gantt-chart.png`](#file-assets-gantt-chart-png)
- [`assets/grace-program-diagram.png`](#file-assets-grace-program-diagram-png)
- [`assets/orchestration-decision-flow.png`](#file-assets-orchestration-decision-flow-png)
- [`backend/Cargo.lock`](#file-backend-cargo-lock)
- [`backend/Cargo.toml`](#file-backend-cargo-toml)
- [`backend/migrations/0001_init.sql`](#file-backend-migrations-0001-init-sql)
- [`backend/migrations/0002_free_usernames.sql`](#file-backend-migrations-0002-free-usernames-sql)
- [`backend/migrations/0003_default_paper.sql`](#file-backend-migrations-0003-default-paper-sql)
- [`backend/migrations/0004_progress_revision.sql`](#file-backend-migrations-0004-progress-revision-sql)
- [`backend/migrations/0005_paper_library.sql`](#file-backend-migrations-0005-paper-library-sql)
- [`backend/migrations/0006_study_time.sql`](#file-backend-migrations-0006-study-time-sql)
- [`backend/migrations/0007_devops.sql`](#file-backend-migrations-0007-devops-sql)
- [`backend/src/bin/dashboard/cluster.rs`](#file-backend-src-bin-dashboard-cluster-rs)
- [`backend/src/bin/dashboard/load_test.rs`](#file-backend-src-bin-dashboard-load-test-rs)
- [`backend/src/bin/dashboard/main.rs`](#file-backend-src-bin-dashboard-main-rs)
- [`backend/src/bin/dashboard/metrics.rs`](#file-backend-src-bin-dashboard-metrics-rs)
- [`compose.yaml`](#file-compose-yaml)
- [`dashboard/README.md`](#file-dashboard-readme-md)
- [`dashboard/evidence/README.md`](#file-dashboard-evidence-readme-md)
- [`dashboard/evidence/burst-in-flight.png`](#file-dashboard-evidence-burst-in-flight-png)
- [`dashboard/evidence/console.png`](#file-dashboard-evidence-console-png)
- [`dashboard/evidence/dashboard.png`](#file-dashboard-evidence-dashboard-png)
- [`dashboard/evidence/failure.json`](#file-dashboard-evidence-failure-json)
- [`dashboard/evidence/hpa-button.json`](#file-dashboard-evidence-hpa-button-json)
- [`dashboard/evidence/hpa-button.png`](#file-dashboard-evidence-hpa-button-png)
- [`dashboard/evidence/hpa.json`](#file-dashboard-evidence-hpa-json)
- [`dashboard/evidence/login.json`](#file-dashboard-evidence-login-json)
- [`dashboard/evidence/login.png`](#file-dashboard-evidence-login-png)
- [`dashboard/evidence/metrics.json`](#file-dashboard-evidence-metrics-json)
- [`dashboard/evidence/pod-flow.jpg`](#file-dashboard-evidence-pod-flow-jpg)
- [`dashboard/evidence/practice-hpa-120.json`](#file-dashboard-evidence-practice-hpa-120-json)
- [`dashboard/evidence/practice-hpa-60.json`](#file-dashboard-evidence-practice-hpa-60-json)
- [`dashboard/evidence/practice-hpa.json`](#file-dashboard-evidence-practice-hpa-json)
- [`dashboard/evidence/practice-hpa.md`](#file-dashboard-evidence-practice-hpa-md)
- [`dashboard/evidence/practice-hpa.png`](#file-dashboard-evidence-practice-hpa-png)
- [`dashboard/evidence/practice-pressure.md`](#file-dashboard-evidence-practice-pressure-md)
- [`dashboard/evidence/practice-pressure.png`](#file-dashboard-evidence-practice-pressure-png)
- [`dashboard/evidence/scaled-login.json`](#file-dashboard-evidence-scaled-login-json)
- [`dashboard/evidence/scaled-login.png`](#file-dashboard-evidence-scaled-login-png)
- [`k8s/base/app.yaml`](#file-k8s-base-app-yaml)
- [`k8s/base/hpa.yaml`](#file-k8s-base-hpa-yaml)
- [`k8s/base/kustomization.yaml`](#file-k8s-base-kustomization-yaml)
- [`k8s/base/namespace.yaml`](#file-k8s-base-namespace-yaml)
- [`k8s/base/postgres.yaml`](#file-k8s-base-postgres-yaml)
- [`k8s/doks/Caddyfile`](#file-k8s-doks-caddyfile)
- [`k8s/doks/README.md`](#file-k8s-doks-readme-md)
- [`k8s/doks/backup.sh`](#file-k8s-doks-backup-sh)
- [`k8s/doks/backup.yaml`](#file-k8s-doks-backup-yaml)
- [`k8s/doks/caddy.yaml`](#file-k8s-doks-caddy-yaml)
- [`k8s/doks/kustomization.yaml`](#file-k8s-doks-kustomization-yaml)
- [`k8s/minikube/kustomization.yaml`](#file-k8s-minikube-kustomization-yaml)
- [`k8s/monitoring/access.yaml`](#file-k8s-monitoring-access-yaml)
- [`k8s/monitoring/dashboard.yaml`](#file-k8s-monitoring-dashboard-yaml)
- [`k8s/monitoring/kustomization.yaml`](#file-k8s-monitoring-kustomization-yaml)
- [`k8s/monitoring/minikube-entry.yaml`](#file-k8s-monitoring-minikube-entry-yaml)
- [`k8s/monitoring/minikube-prometheus-values.yaml`](#file-k8s-monitoring-minikube-prometheus-values-yaml)
- [`k8s/monitoring/prometheus-values.yaml`](#file-k8s-monitoring-prometheus-values-yaml)
- [`proposal.md`](#file-proposal-md)
- [`requirements/proposal requirements.md`](#file-requirements-proposal-requirements-md)
- [`requirements/requirements.md`](#file-requirements-requirements-md)
- [`scripts/compare-practice-hpa.py`](#file-scripts-compare-practice-hpa-py)
- [`scripts/dashboard-demo.py`](#file-scripts-dashboard-demo-py)
- [`scripts/dashboard-deploy.sh`](#file-scripts-dashboard-deploy-sh)
- [`scripts/deploy-dev.sh`](#file-scripts-deploy-dev-sh)
- [`scripts/deploy-doks-monitoring.sh`](#file-scripts-deploy-doks-monitoring-sh)
- [`scripts/release-version.sh`](#file-scripts-release-version-sh)
- [`scripts/render-release.sh`](#file-scripts-render-release-sh)
- [`tests/check_site.py`](#file-tests-check-site-py)
- [`tests/generate-paper.cjs`](#file-tests-generate-paper-cjs)
- [`tests/smoke.py`](#file-tests-smoke-py)
- [`user guide.md`](#file-user-guide-md)

<a id="mod-paper"></a>

## Paper

Paper format, library, folders and generated questions. [File index](#files)

<a id="file-backend-src-papers-default-paper-json"></a>

### `backend/src/papers/default-paper.json`

Bundled paper `French Basics` with 3 ordered questions. The paper parser reads this v1 JSON fixture. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/default-paper.json)

<a id="file-backend-src-papers-folders-rs"></a>

### `backend/src/papers/folders.rs`

Owner-scoped folder creation, renaming, removal and paper organization. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs)

**Local type declarations**

- `struct FolderName { name: String, }` [L15](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L15)
- `struct Destination { folder_id: Value, }` [L112](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L112)

**Symbols**<br>
[`FolderName::checked`](#file-backend-src-papers-folders-rs-s1) · [`folder_error`](#file-backend-src-papers-folders-rs-s2) · [`folder_missing`](#file-backend-src-papers-folders-rs-s3) · [`create`](#file-backend-src-papers-folders-rs-s4) · [`rename`](#file-backend-src-papers-folders-rs-s5) · [`delete`](#file-backend-src-papers-folders-rs-s6) · [`move_paper`](#file-backend-src-papers-folders-rs-s7) · [`delete_paper`](#file-backend-src-papers-folders-rs-s8)

<a id="file-backend-src-papers-folders-rs-s1"></a>

- **`FolderName::checked`** · [L20](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L20)<br>
  `fn checked(&self) -> Result<&str>`<br>
  Validate and trim a folder name before persistence.

<a id="file-backend-src-papers-folders-rs-s2"></a>

- **`folder_error`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L32)<br>
  `fn folder_error(e: tokio_postgres::Error) -> AppError`<br>
  Translate a duplicate folder name into a conflict and convert other SQL failures into AppError.

<a id="file-backend-src-papers-folders-rs-s3"></a>

- **`folder_missing`** · [L42](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L42)<br>
  `fn folder_missing() -> AppError`<br>
  Build the missing-folder error for an owner-scoped lookup.

<a id="file-backend-src-papers-folders-rs-s4"></a>

- **`create`** · [L46](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L46)<br>
  `async fn create(State(s): State<AppState>, user: CurrentUser, Body(input): Body<FolderName>) -> Result<(StatusCode, Json<Value>)>`<br>
  Insert a folder for the authenticated owner and return 201 with its ID and name.

<a id="file-backend-src-papers-folders-rs-s5"></a>

- **`rename`** · [L68](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L68)<br>
  `async fn rename(State(s): State<AppState>, user: CurrentUser, Path(id): Path<String>, Body(input): Body<FolderName>) -> Result<StatusCode>`<br>
  Validate the new name and update the folder matching both ID and owner. Success returns HTTP 204.

<a id="file-backend-src-papers-folders-rs-s6"></a>

- **`delete`** · [L90](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L90)<br>
  `async fn delete(State(s): State<AppState>, user: CurrentUser, Path(id): Path<String>) -> Result<StatusCode>`<br>
  Remove the owner’s folder. The foreign key releases its papers into the unfiled library. Success returns HTTP 204.

<a id="file-backend-src-papers-folders-rs-s7"></a>

- **`move_paper`** · [L116](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L116)<br>
  `async fn move_paper(State(s): State<AppState>, user: CurrentUser, Path(id): Path<String>, Body(dest): Body<Destination>) -> Result<StatusCode>`<br>
  Set or clear a paper’s folder after checking the destination and paper belong to the current user. Success returns HTTP 204.

<a id="file-backend-src-papers-folders-rs-s8"></a>

- **`delete_paper`** · [L154](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/folders.rs#L154)<br>
  `async fn delete_paper(State(s): State<AppState>, user: CurrentUser, Path(id): Path<String>) -> Result<StatusCode>`<br>
  Delete the signed-in user’s paper and its dependent data according to the foreign keys. Success returns HTTP 204.

<a id="file-backend-src-papers-generate-rs"></a>

### `backend/src/papers/generate.rs`

Learner-facing generation request validation, concurrency limit and generated paper persistence. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/generate.rs)

**Local type declarations**

- `struct Request { topic: String, count: u8, question_types: Vec<rules::Kind>, }` [L12](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/generate.rs#L12)

**Symbols**<br>
[`generate`](#file-backend-src-papers-generate-rs-s1) · [`invalid`](#file-backend-src-papers-generate-rs-s2)

<a id="file-backend-src-papers-generate-rs-s1"></a>

- **`generate`** · [L19](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/generate.rs#L19)<br>
  `async fn generate(State(s): State<AppState>, user: CurrentUser, Body(req): Body<Request>) -> Result<(StatusCode, Json<Value>)>`<br>
  Validate topic, count (1–10) and selected types. Reserve one of two local generation slots, call the Function, verify the returned paper and save it through the upload path.

<a id="file-backend-src-papers-generate-rs-s2"></a>

- **`invalid`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/generate.rs#L32)<br>
  `invalid() -> AppError`<br>
  Create the upstream failure for a generated paper that fails validation.

<a id="file-backend-src-papers-mod-rs"></a>

### `backend/src/papers/mod.rs`

HTTP contract for the library, uploads and paper detail. Combines paper rows with current practice state. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs)

**Symbols**<br>
[`router`](#file-backend-src-papers-mod-rs-s1) · [`upload`](#file-backend-src-papers-mod-rs-s2) · [`save`](#file-backend-src-papers-mod-rs-s3) · [`list`](#file-backend-src-papers-mod-rs-s4) · [`build library entry`](#file-backend-src-papers-mod-rs-s6) · [`detail`](#file-backend-src-papers-mod-rs-s5) · [`build practice question`](#file-backend-src-papers-mod-rs-s7) · [`build saved feedback`](#file-backend-src-papers-mod-rs-s8)

<a id="file-backend-src-papers-mod-rs-s1"></a>

- **`router`** · [L31](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L31)<br>
  `fn router() -> Router<AppState>`<br>
  Mount library, upload, generation, paper detail and folder-management endpoints.

<a id="file-backend-src-papers-mod-rs-s2"></a>

- **`upload`** · [L40](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L40)<br>
  `async fn upload(State(s): State<AppState>, user: CurrentUser, Body(file): Body<Value>) -> Result<(StatusCode, Json<Value>)>`<br>
  Parse and validate the submitted paper JSON, then persist it for the signed-in user.

<a id="file-backend-src-papers-mod-rs-s3"></a>

- **`save`** · [L46](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L46)<br>
  `async fn save(s: &AppState, user: CurrentUser, paper: rules::PaperFile) -> Result<(StatusCode, Json<Value>)>`<br>
  Insert a validated paper and return 201 with paper ID, title, description and question count.

<a id="file-backend-src-papers-mod-rs-s4"></a>

- **`list`** · [L60](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L60)<br>
  `async fn list(State(s): State<AppState>, user: CurrentUser) -> Result<Json<Value>>`<br>
  Deliver starter papers, read the owner’s library, join progress, and return papers, folders and study_seconds. Each paper includes its string ID, folder ID or null, current question number, timestamps and current grade counts.

<a id="file-backend-src-papers-mod-rs-s6"></a>

- **`build library entry`** · [L80](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L80)<br>
  `(p: &PaperRow) -> Value`<br>
  Combine paper metadata, folder membership, saved position and current grade counts for the list response.

<a id="file-backend-src-papers-mod-rs-s5"></a>

- **`detail`** · [L100](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L100)<br>
  `async fn detail(State(s): State<AppState>, user: CurrentUser, Path(paper_id): Path<String>) -> Result<Json<Value>>`<br>
  Read an owned paper, its ordered questions, saved answers, position, revision and statistics for the practice view. Returns `{id, title, description, current_question_id, revision, questions, stats}`. Each question has a nullable answer. Reference feedback is included when an answer exists.

<a id="file-backend-src-papers-mod-rs-s7"></a>

- **`build practice question`** · [L118](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L118)<br>
  `(q: &QuestionRow) -> Value`<br>
  Expose the prompt, options and saved feedback for an owned question. Use a nullable answer for unanswered questions.

<a id="file-backend-src-papers-mod-rs-s8"></a>

- **`build saved feedback`** · [L120](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/mod.rs#L120)<br>
  `(a: &Saved) -> Value`<br>
  Attach the stored answer, grade, reference text, explanation and recorded timestamp to a question.

<a id="file-backend-src-papers-rules-rs"></a>

### `backend/src/papers/rules.rs`

Version 1 paper parser, validation diagnostics and embedded starter selection. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs)

**Local type declarations**

- `struct PaperFile { format_version: i32, title: String, description: Option<String>, questions: Vec<Question>, }` [L18](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L18)
- `struct Question { id: String, kind: Kind, prompt: String, options: Vec<Choice>, correct_option_id: Option<String>, accepted_answers: Vec<String>, correct_answer: String, explanation: String, }` [L26](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L26)
- `enum Kind { Choice, Translation, Sentence, }` [L40](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L40)
- `struct Choice { id: String, text: String, }` [L66](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L66)

**Symbols**<br>
[`Kind::as_str`](#file-backend-src-papers-rules-rs-s1) · [`Kind::from_db`](#file-backend-src-papers-rules-rs-s2) · [`valid_id`](#file-backend-src-papers-rules-rs-s3) · [`parse`](#file-backend-src-papers-rules-rs-s4) · [`parse_question`](#file-backend-src-papers-rules-rs-s5) · [`reject_disallowed_field`](#file-backend-src-papers-rules-rs-s6) · [`parse_choice_fields`](#file-backend-src-papers-rules-rs-s7) · [`check reference option`](#file-backend-src-papers-rules-rs-s25) · [`parse_accepted_answers`](#file-backend-src-papers-rules-rs-s8) · [`parse_kind`](#file-backend-src-papers-rules-rs-s9) · [`required_unique_id`](#file-backend-src-papers-rules-rs-s10) · [`starters`](#file-backend-src-papers-rules-rs-s11) · [`initialize starter catalog`](#file-backend-src-papers-rules-rs-s26) · [`parse starter slot`](#file-backend-src-papers-rules-rs-s27) · [`check_string`](#file-backend-src-papers-rules-rs-s12) · [`required_text`](#file-backend-src-papers-rules-rs-s13) · [`check_nonblank_text`](#file-backend-src-papers-rules-rs-s14) · [`optional_text`](#file-backend-src-papers-rules-rs-s15) · [`validates_ids`](#file-backend-src-papers-rules-rs-s16) · [`rejects_invalid_root_and_top_level_fields`](#file-backend-src-papers-rules-rs-s17) · [`grammar_starters_have_ten_four_choice_questions`](#file-backend-src-papers-rules-rs-s18) · [`parses_valid_sample_and_default_paper`](#file-backend-src-papers-rules-rs-s19) · [`validates_text_questions_and_invalid_example_and_boundaries`](#file-backend-src-papers-rules-rs-s20) · [`validates_choice_questions_and_rejects_opposite_fields`](#file-backend-src-papers-rules-rs-s21) · [`rejects_invalid_question_common_fields_and_duplicate_ids`](#file-backend-src-papers-rules-rs-s22) · [`covers_remaining_missing_and_wrong_type_rejections`](#file-backend-src-papers-rules-rs-s23) · [`rejects_accepted_answers_empty_after_normalization`](#file-backend-src-papers-rules-rs-s24)

<a id="file-backend-src-papers-rules-rs-s1"></a>

- **`Kind::as_str`** · [L47](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L47)<br>
  `fn as_str(self) -> &'static str`<br>
  Return the wire or database spelling for a question kind.

<a id="file-backend-src-papers-rules-rs-s2"></a>

- **`Kind::from_db`** · [L56](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L56)<br>
  `fn from_db(s: &str) -> Self`<br>
  Convert a stored question type into the internal Kind.

<a id="file-backend-src-papers-rules-rs-s3"></a>

- **`valid_id`** · [L72](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L72)<br>
  `fn valid_id(id: &str) -> bool`<br>
  Returns true if `id` is 1–64 ASCII letters, digits, `_`, or `-`.

<a id="file-backend-src-papers-rules-rs-s4"></a>

- **`parse`** · [L79](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L79)<br>
  `fn parse(file: &Value) -> Result<PaperFile, Vec<String>>`<br>
  Validates and parses a v1 paper JSON value, collecting all independent errors.

<a id="file-backend-src-papers-rules-rs-s5"></a>

- **`parse_question`** · [L137](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L137)<br>
  `fn parse_question(num: usize, raw: &Value, seen_ids: &mut HashSet<String>, errors: &mut Vec<String>) -> Option<Question>`<br>
  Validate one question’s identifier, type, prompt and type-specific fields. Append diagnostics using the question’s position.

<a id="file-backend-src-papers-rules-rs-s6"></a>

- **`reject_disallowed_field`** · [L179](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L179)<br>
  `fn reject_disallowed_field(obj: &Map<String, Value>, prefix: &str, kind: Kind, field: &str, errors: &mut Vec<String>) -> ()`<br>
  Append a field error when a question contains a field forbidden for its kind.

<a id="file-backend-src-papers-rules-rs-s7"></a>

- **`parse_choice_fields`** · [L186](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L186)<br>
  `fn parse_choice_fields(obj: &Map<String, Value>, prefix: &str, errors: &mut Vec<String>) -> (Vec<Choice>, Option<String>)`<br>
  Validate choice options and their IDs and check the reference answer against the allowed options.

<a id="file-backend-src-papers-rules-rs-s25"></a>

- **`check reference option`** · [L227](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L227)<br>
  `(s: String) -> Option<String>`<br>
  Check the reference ID against parsed options. Append a field diagnostic on mismatch.

<a id="file-backend-src-papers-rules-rs-s8"></a>

- **`parse_accepted_answers`** · [L240](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L240)<br>
  `fn parse_accepted_answers(obj: &Map<String, Value>, prefix: &str, kind: Kind, errors: &mut Vec<String>) -> Vec<String>`<br>
  Validate text-answer alternatives and reject entries that become empty under grading normalization.

<a id="file-backend-src-papers-rules-rs-s9"></a>

- **`parse_kind`** · [L276](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L276)<br>
  `fn parse_kind(obj: &Map<String, Value>, prefix: &str, errors: &mut Vec<String>) -> Option<Kind>`<br>
  Read a recognized question type or append a validation error.

<a id="file-backend-src-papers-rules-rs-s10"></a>

- **`required_unique_id`** · [L298](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L298)<br>
  `fn required_unique_id(obj: &Map<String, Value>, prefix: &str, dup_suffix: &str, seen: &mut HashSet<String>, errors: &mut Vec<String>) -> Option<String>`<br>
  Validate an identifier against syntax and the caller’s set of IDs, recording duplicates.

<a id="file-backend-src-papers-rules-rs-s11"></a>

- **`starters`** · [L326](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L326)<br>
  `fn starters() -> &'static [(i16, PaperFile)]`<br>
  Parse and cache bundled starter papers with their delivery keys.

<a id="file-backend-src-papers-rules-rs-s26"></a>

- **`initialize starter catalog`** · [L328](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L328)<br>
  `() -> Vec<(i16, PaperFile)>`<br>
  Read the embedded files in delivery-slot order and cache the parsed starter catalog.

<a id="file-backend-src-papers-rules-rs-s27"></a>

- **`parse starter slot`** · [L335](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L335)<br>
  `((slot, file): (i16, &str)) -> (i16, PaperFile)`<br>
  Parse and validate one bundled JSON paper while preserving its stable delivery slot.

<a id="file-backend-src-papers-rules-rs-s12"></a>

- **`check_string`** · [L341](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L341)<br>
  `fn check_string<'a>(v: &'a Value, label: &str, max_chars: usize, errors: &mut Vec<String>) -> Option<&'a str>`<br>
  Check JSON string type and character limit, returning a borrow of a valid value.

<a id="file-backend-src-papers-rules-rs-s13"></a>

- **`required_text`** · [L357](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L357)<br>
  `fn required_text(obj: &Map<String, Value>, key: &str, label: &str, max_chars: usize, errors: &mut Vec<String>) -> Option<String>`<br>
  Read and validate a mandatory text field, collecting diagnostics under its field path.

<a id="file-backend-src-papers-rules-rs-s14"></a>

- **`check_nonblank_text`** · [L373](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L373)<br>
  `fn check_nonblank_text(v: &Value, label: &str, max_chars: usize, errors: &mut Vec<String>) -> Option<String>`<br>
  Check a bounded string and reject a value containing only whitespace.

<a id="file-backend-src-papers-rules-rs-s15"></a>

- **`optional_text`** · [L383](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L383)<br>
  `fn optional_text(obj: &Map<String, Value>, key: &str, label: &str, max_chars: usize, errors: &mut Vec<String>) -> Option<String>`<br>
  Validate a text field when present and return the optional result.

<a id="file-backend-src-papers-rules-rs-s16"></a>

- **`validates_ids`** · [L401](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L401)<br>
  `fn validates_ids() -> ()`<br>
  Test validates ids.

<a id="file-backend-src-papers-rules-rs-s17"></a>

- **`rejects_invalid_root_and_top_level_fields`** · [L415](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L415)<br>
  `fn rejects_invalid_root_and_top_level_fields() -> ()`<br>
  Test rejects invalid root and top level fields.

<a id="file-backend-src-papers-rules-rs-s18"></a>

- **`grammar_starters_have_ten_four_choice_questions`** · [L444](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L444)<br>
  `fn grammar_starters_have_ten_four_choice_questions() -> ()`<br>
  Test grammar starters have ten four choice questions.

<a id="file-backend-src-papers-rules-rs-s19"></a>

- **`parses_valid_sample_and_default_paper`** · [L460](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L460)<br>
  `fn parses_valid_sample_and_default_paper() -> ()`<br>
  Test parses valid sample and default paper.

<a id="file-backend-src-papers-rules-rs-s20"></a>

- **`validates_text_questions_and_invalid_example_and_boundaries`** · [L483](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L483)<br>
  `fn validates_text_questions_and_invalid_example_and_boundaries() -> ()`<br>
  Test validates text questions and invalid example and boundaries.

<a id="file-backend-src-papers-rules-rs-s21"></a>

- **`validates_choice_questions_and_rejects_opposite_fields`** · [L615](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L615)<br>
  `fn validates_choice_questions_and_rejects_opposite_fields() -> ()`<br>
  Test validates choice questions and rejects opposite fields.

<a id="file-backend-src-papers-rules-rs-s22"></a>

- **`rejects_invalid_question_common_fields_and_duplicate_ids`** · [L666](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L666)<br>
  `fn rejects_invalid_question_common_fields_and_duplicate_ids() -> ()`<br>
  Test rejects invalid question common fields and duplicate ids.

<a id="file-backend-src-papers-rules-rs-s23"></a>

- **`covers_remaining_missing_and_wrong_type_rejections`** · [L698](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L698)<br>
  `fn covers_remaining_missing_and_wrong_type_rejections() -> ()`<br>
  Test covers remaining missing and wrong type rejections.

<a id="file-backend-src-papers-rules-rs-s24"></a>

- **`rejects_accepted_answers_empty_after_normalization`** · [L791](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/rules.rs#L791)<br>
  `fn rejects_accepted_answers_empty_after_normalization() -> ()`<br>
  Test rejects accepted answers empty after normalization.

<a id="file-backend-src-papers-starters-basic-sentences-json"></a>

### `backend/src/papers/starters/basic-sentences.json`

Bundled paper `Basic Sentences` with 10 ordered questions. The paper parser reads this v1 JSON fixture. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/starters/basic-sentences.json)

<a id="file-backend-src-papers-starters-complex-sentences-json"></a>

### `backend/src/papers/starters/complex-sentences.json`

Bundled paper `Complex Sentences` with 10 ordered questions. The paper parser reads this v1 JSON fixture. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/starters/complex-sentences.json)

<a id="file-backend-src-papers-starters-questions-json"></a>

### `backend/src/papers/starters/questions.json`

Bundled paper `Questions` with 10 ordered questions. The paper parser reads this v1 JSON fixture. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/starters/questions.json)

<a id="file-backend-src-papers-starters-relative-clauses-json"></a>

### `backend/src/papers/starters/relative-clauses.json`

Bundled paper `Relative Clauses` with 10 ordered questions. The paper parser reads this v1 JSON fixture. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/starters/relative-clauses.json)

<a id="file-backend-src-papers-starters-simple-subordinate-clauses-json"></a>

### `backend/src/papers/starters/simple-subordinate-clauses.json`

Bundled paper `Simple Subordinate Clauses` with 10 ordered questions. The paper parser reads this v1 JSON fixture. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/starters/simple-subordinate-clauses.json)

<a id="file-backend-src-papers-store-rs"></a>

### `backend/src/papers/store.rs`

Persist paper metadata, ordered questions and starter deliveries. Read papers by owner. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs)

**Local type declarations**

- `struct PaperRow { id: i64, title: String, description: Option<String>, uploaded_at: String, is_default: bool, folder_id: Option<i64>, question_ids: Vec<i64>, }` [L10](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L10)
- `struct QuestionRow { id: i64, local_id: String, position: i32, kind: Kind, prompt: String, options: Option<Vec<Choice>>, correct_option_id: Option<String>, accepted_answers: Vec<String>, correct_answer: String, explanation: String, }` [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L21)

**Symbols**<br>
[`insert`](#file-backend-src-papers-store-rs-s1) · [`deliver_starters`](#file-backend-src-papers-store-rs-s2) · [`insert_paper`](#file-backend-src-papers-store-rs-s3) · [`list`](#file-backend-src-papers-store-rs-s4) · [`get`](#file-backend-src-papers-store-rs-s5) · [`questions`](#file-backend-src-papers-store-rs-s6) · [`find_question`](#file-backend-src-papers-store-rs-s7) · [`paper_row`](#file-backend-src-papers-store-rs-s8) · [`question_row`](#file-backend-src-papers-store-rs-s9)

<a id="file-backend-src-papers-store-rs-s1"></a>

- **`insert`** · [L43](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L43)<br>
  `async fn insert(db: &mut Object, owner_id: i64, paper: &PaperFile) -> Result<i64>`<br>
  Create a transaction to store a paper and its questions. Return its database ID.

<a id="file-backend-src-papers-store-rs-s2"></a>

- **`deliver_starters`** · [L50](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L50)<br>
  `async fn deliver_starters(db: &mut Object, owner_id: i64) -> Result<()>`<br>
  Deliver each eligible starter to an owner once, using the database delivery records.

<a id="file-backend-src-papers-store-rs-s3"></a>

- **`insert_paper`** · [L74](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L74)<br>
  `async fn insert_paper(tx: &deadpool_postgres::Transaction<'_>, owner_id: i64, paper: &PaperFile, is_default: bool) -> Result<i64>`<br>
  Insert paper metadata and ordered question rows within the caller’s transaction.

<a id="file-backend-src-papers-store-rs-s4"></a>

- **`list`** · [L110](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L110)<br>
  `async fn list(db: &impl GenericClient, owner_id: i64) -> Result<Vec<PaperRow>>`<br>
  The owner's papers, newest first.

<a id="file-backend-src-papers-store-rs-s5"></a>

- **`get`** · [L116](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L116)<br>
  `async fn get(db: &impl GenericClient, paper_id: i64, owner_id: i64) -> Result<Option<PaperRow>>`<br>
  `None` if the paper does not exist or belongs to someone else.

<a id="file-backend-src-papers-store-rs-s6"></a>

- **`questions`** · [L122](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L122)<br>
  `async fn questions(db: &impl GenericClient, paper_id: i64, owner_id: i64) -> Result<Vec<QuestionRow>>`<br>
  All questions of a paper the owner can see, in order.

<a id="file-backend-src-papers-store-rs-s7"></a>

- **`find_question`** · [L128](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L128)<br>
  `async fn find_question(db: &Object, paper_id: i64, owner_id: i64, local_id: &str) -> Result<Option<QuestionRow>>`<br>
  One question by its file id; `None` if it is not in a paper this owner has.

<a id="file-backend-src-papers-store-rs-s8"></a>

- **`paper_row`** · [L133](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L133)<br>
  `fn paper_row(r: &Row) -> PaperRow`<br>
  Convert a PostgreSQL row into the library’s PaperRow representation.

<a id="file-backend-src-papers-store-rs-s9"></a>

- **`question_row`** · [L145](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/papers/store.rs#L145)<br>
  `fn question_row(r: &Row) -> QuestionRow`<br>
  Decode a question row, including its type and grading fields.

<a id="file-examples-french-basics-json"></a>

### `examples/french-basics.json`

Valid practice paper fixture used for upload and parser or smoke-test checks. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/examples/french-basics.json)

<a id="file-examples-invalid-paper-json"></a>

### `examples/invalid-paper.json`

Intentionally invalid input used to demonstrate parser diagnostics. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/examples/invalid-paper.json)

<a id="mod-auth"></a>

## Auth

Identity, verification and session lifecycle. [File index](#files)

<a id="file-backend-src-auth-credentials-sql"></a>

### `backend/src/auth/credentials.sql`

Idempotent authentication schema executed at app startup. Defines credential and verification records. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/credentials.sql)

<a id="file-backend-src-auth-email-rs"></a>

### `backend/src/auth/email.rs`

SendGrid delivery and cached email configuration. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs)

**Local type declarations**

- `struct Settings { api_key: Option<String>, from: Option<String>, demo: Option<(String, String)>, url: String, }` [L15](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs#L15)
- `enum SendError { NotConfigured, Failed, }` [L43](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs#L43)

**Symbols**<br>
[`var`](#file-backend-src-auth-email-rs-s1) · [`settings`](#file-backend-src-auth-email-rs-s2) · [`demo`](#file-backend-src-auth-email-rs-s3) · [`send_code`](#file-backend-src-auth-email-rs-s4)

<a id="file-backend-src-auth-email-rs-s1"></a>

- **`var`** · [L22](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs#L22)<br>
  `fn var(name: &str) -> Option<String>`<br>
  Read an environment variable and discard empty values.

<a id="file-backend-src-auth-email-rs-s2"></a>

- **`settings`** · [L26](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs#L26)<br>
  `fn settings() -> &'static Settings`<br>
  Cache the SendGrid endpoint, sender, credentials and optional demo settings on first use.

<a id="file-backend-src-auth-email-rs-s3"></a>

- **`demo`** · [L38](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs#L38)<br>
  `fn demo() -> Option<(&'static str, &'static str)>`<br>
  The demo (email, code) pair, only when both are configured.

<a id="file-backend-src-auth-email-rs-s4"></a>

- **`send_code`** · [L50](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/email.rs#L50)<br>
  `async fn send_code(to: &str, code: &str) -> Result<(), SendError>`<br>
  POST a verification message to SendGrid. Map missing configuration and transport or delivery errors to SendError.

<a id="file-backend-src-auth-mod-rs"></a>

### `backend/src/auth/mod.rs`

Account HTTP routes, session extraction and registration state transitions. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs)

**Local type declarations**

- `struct CurrentUser { id: i64, username: String, }` [L43](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L43)
- `struct Credentials { username: String, password: String, }` [L63](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L63)
- `struct Registration { credentials: Credentials, email: String, }` [L71](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L71)
- `struct EmailOnly { email: String, }` [L79](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L79)
- `struct Verification { email: String, code: String, }` [L85](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L85)

**Symbols**<br>
[`init`](#file-backend-src-auth-mod-rs-s1) · [`router`](#file-backend-src-auth-mod-rs-s2) · [`CurrentUser as FromRequestParts<AppState>::from_request_parts`](#file-backend-src-auth-mod-rs-s3) · [`invalid_username`](#file-backend-src-auth-mod-rs-s4) · [`invalid_password`](#file-backend-src-auth-mod-rs-s5) · [`username_taken`](#file-backend-src-auth-mod-rs-s6) · [`invalid_credentials`](#file-backend-src-auth-mod-rs-s7) · [`invalid_email`](#file-backend-src-auth-mod-rs-s8) · [`email_taken`](#file-backend-src-auth-mod-rs-s9) · [`too_soon`](#file-backend-src-auth-mod-rs-s10) · [`no_pending`](#file-backend-src-auth-mod-rs-s11) · [`blocking`](#file-backend-src-auth-mod-rs-s12) · [`register`](#file-backend-src-auth-mod-rs-s13) · [`resend`](#file-backend-src-auth-mod-rs-s14) · [`deliver`](#file-backend-src-auth-mod-rs-s15) · [`verify`](#file-backend-src-auth-mod-rs-s16) · [`accept`](#file-backend-src-auth-mod-rs-s17) · [`login`](#file-backend-src-auth-mod-rs-s18) · [`logout`](#file-backend-src-auth-mod-rs-s19) · [`me`](#file-backend-src-auth-mod-rs-s20) · [`verification_json`](#file-backend-src-auth-mod-rs-s21) · [`user_json`](#file-backend-src-auth-mod-rs-s22)

<a id="file-backend-src-auth-mod-rs-s1"></a>

- **`init`** · [L28](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L28)<br>
  `async fn init(pool: &Pool) -> Result<()>`<br>
  Creates this module's own tables. Call once at start-up, after the shared migrations (it references `users`).

<a id="file-backend-src-auth-mod-rs-s2"></a>

- **`router`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L32)<br>
  `fn router() -> Router<AppState>`<br>
  Mount the registration, resend, verification, login, logout and current-user routes.

<a id="file-backend-src-auth-mod-rs-s3"></a>

- **`CurrentUser as FromRequestParts<AppState>::from_request_parts`** · [L51](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L51)<br>
  `async fn from_request_parts(parts: &mut Parts, s: &AppState) -> Result<Self>`<br>
  Extract a session token from the cookie, hash it and find its unexpired user. Reject missing or expired sessions.

<a id="file-backend-src-auth-mod-rs-s4"></a>

- **`invalid_username`** · [L92](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L92)<br>
  `fn invalid_username() -> AppError`<br>
  Build the registration error for a username that violates the account rules.

<a id="file-backend-src-auth-mod-rs-s5"></a>

- **`invalid_password`** · [L96](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L96)<br>
  `fn invalid_password() -> AppError`<br>
  Build the registration error for a password outside the length limits.

<a id="file-backend-src-auth-mod-rs-s6"></a>

- **`username_taken`** · [L100](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L100)<br>
  `fn username_taken() -> AppError`<br>
  Build the conflict response for an existing username.

<a id="file-backend-src-auth-mod-rs-s7"></a>

- **`invalid_credentials`** · [L105](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L105)<br>
  `fn invalid_credentials() -> AppError`<br>
  The one answer for an unknown username and a wrong password, so neither can be told from the other.

<a id="file-backend-src-auth-mod-rs-s8"></a>

- **`invalid_email`** · [L109](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L109)<br>
  `fn invalid_email() -> AppError`<br>
  Build the error for a malformed registration email.

<a id="file-backend-src-auth-mod-rs-s9"></a>

- **`email_taken`** · [L113](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L113)<br>
  `fn email_taken() -> AppError`<br>
  Build the conflict response for an email already in use.

<a id="file-backend-src-auth-mod-rs-s10"></a>

- **`too_soon`** · [L117](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L117)<br>
  `fn too_soon(wait: i64) -> AppError`<br>
  Return the cooldown error with the number of seconds before the next send.

<a id="file-backend-src-auth-mod-rs-s11"></a>

- **`no_pending`** · [L125](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L125)<br>
  `fn no_pending() -> AppError`<br>
  Build the error for a missing or expired pending registration.

<a id="file-backend-src-auth-mod-rs-s12"></a>

- **`blocking`** · [L130](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L130)<br>
  `async fn blocking<T: Send + 'static>(f: impl FnOnce() -> T + Send + 'static) -> Result<T>`<br>
  Hashing and verifying take tens of milliseconds of CPU, so they run off the async workers.

<a id="file-backend-src-auth-mod-rs-s13"></a>

- **`register`** · [L139](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L139)<br>
  `async fn register(State(s): State<AppState>, Body(c): Body<Registration>) -> Result<Response>`<br>
  Step 1 of registration: check the fields, remember the registration and email its code. Creates no account and no session; `/api/auth/verify` does that once the code is right. Success returns HTTP 202 with `{verification: {email, resend_after_seconds}}`.

<a id="file-backend-src-auth-mod-rs-s14"></a>

- **`resend`** · [L164](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L164)<br>
  `async fn resend(State(s): State<AppState>, Body(c): Body<EmailOnly>) -> Result<Response>`<br>
  Emails the same code again. It does not invalidate the earlier emails. Success returns HTTP 202 with `{verification: {email, resend_after_seconds}}`.

<a id="file-backend-src-auth-mod-rs-s15"></a>

- **`deliver`** · [L184](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L184)<br>
  `async fn deliver(pool: &Pool, email: &str, code: &str, sent_at: std::time::SystemTime) -> Result<()>`<br>
  Sends the code, or skips the send for the demo address, whose code is the configured one. If sending fails the cooldown is given back so the user can retry immediately.

<a id="file-backend-src-auth-mod-rs-s16"></a>

- **`verify`** · [L207](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L207)<br>
  `async fn verify(State(s): State<AppState>, Body(c): Body<Verification>) -> Result<Response>`<br>
  Step 2 of registration: a correct code creates the account and its first session. A wrong code never does. Success returns HTTP 201, a session cookie and `{user: {username, devops}}`.

<a id="file-backend-src-auth-mod-rs-s17"></a>

- **`accept`** · [L216](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L216)<br>
  `accept(stored: &str) -> bool`<br>
  Compare the supplied verification code against the selected demo or stored code.

<a id="file-backend-src-auth-mod-rs-s18"></a>

- **`login`** · [L245](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L245)<br>
  `async fn login(State(s): State<AppState>, Body(c): Body<Credentials>) -> Result<Response>`<br>
  Normalize the username, verify the password on a blocking worker, persist a session and set its cookie. Return the user and DevOps access flag. Success returns HTTP 200 with Set-Cookie and `{user: {username, devops}}`. Invalid credentials produce 401.

<a id="file-backend-src-auth-mod-rs-s19"></a>

- **`logout`** · [L270](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L270)<br>
  `async fn logout(State(s): State<AppState>, headers: HeaderMap) -> Result<Response>`<br>
  Remove the session identified by the cookie when present. Expire the client cookie and return 204.

<a id="file-backend-src-auth-mod-rs-s20"></a>

- **`me`** · [L277](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L277)<br>
  `async fn me(State(s): State<AppState>, user: CurrentUser) -> Result<Json<Value>>`<br>
  Return the signed-in username and the operator flag obtained from the database. The response body is `{user: {username, devops}}`.

<a id="file-backend-src-auth-mod-rs-s21"></a>

- **`verification_json`** · [L282](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L282)<br>
  `fn verification_json(email: &str) -> Json<Value>`<br>
  Build the verification object with email and resend_after_seconds.

<a id="file-backend-src-auth-mod-rs-s22"></a>

- **`user_json`** · [L286](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/mod.rs#L286)<br>
  `fn user_json(username: &str, devops: bool) -> Json<Value>`<br>
  Build the user object with username and the devops Boolean.

<a id="file-backend-src-auth-rules-rs"></a>

### `backend/src/auth/rules.rs`

Pure validation, hashing, code generation and cookie formatting. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs)

**Symbols**<br>
[`username`](#file-backend-src-auth-rules-rs-s1) · [`password_ok`](#file-backend-src-auth-rules-rs-s2) · [`email`](#file-backend-src-auth-rules-rs-s3) · [`generate_code`](#file-backend-src-auth-rules-rs-s4) · [`code`](#file-backend-src-auth-rules-rs-s5) · [`codes_match`](#file-backend-src-auth-rules-rs-s6) · [`hash_password`](#file-backend-src-auth-rules-rs-s7) · [`verify_password`](#file-backend-src-auth-rules-rs-s8) · [`dummy_hash`](#file-backend-src-auth-rules-rs-s9) · [`new_token`](#file-backend-src-auth-rules-rs-s10) · [`hash_token`](#file-backend-src-auth-rules-rs-s11) · [`session_token`](#file-backend-src-auth-rules-rs-s12) · [`session_cookie`](#file-backend-src-auth-rules-rs-s13) · [`clear_cookie`](#file-backend-src-auth-rules-rs-s14) · [`cookie`](#file-backend-src-auth-rules-rs-s15) · [`username_is_lowercased`](#file-backend-src-auth-rules-rs-s16) · [`username_length_bounds`](#file-backend-src-auth-rules-rs-s17) · [`username_rejects_everything_but_ascii_word_characters`](#file-backend-src-auth-rules-rs-s18) · [`password_length_counts_characters`](#file-backend-src-auth-rules-rs-s19) · [`hashes_verify_and_use_fresh_salts`](#file-backend-src-auth-rules-rs-s20) · [`password_is_compared_exactly`](#file-backend-src-auth-rules-rs-s21) · [`malformed_stored_hash_never_verifies`](#file-backend-src-auth-rules-rs-s22) · [`dummy_hash_is_valid_but_unguessable`](#file-backend-src-auth-rules-rs-s23) · [`email_is_normalized`](#file-backend-src-auth-rules-rs-s24) · [`email_rejects_malformed_addresses`](#file-backend-src-auth-rules-rs-s25) · [`generated_codes_are_six_digits`](#file-backend-src-auth-rules-rs-s26) · [`typed_code_is_trimmed_and_bounded`](#file-backend-src-auth-rules-rs-s27) · [`codes_match_only_when_equal`](#file-backend-src-auth-rules-rs-s28)

<a id="file-backend-src-auth-rules-rs-s1"></a>

- **`username`** · [L28](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L28)<br>
  `fn username(raw: &str) -> Option<String>`<br>
  The normalized username (ASCII letters lowercased), or `None` unless it is 3-32 characters of `a-z`, `0-9`, `_`. Registration and login both go through this, so `Alice_01` and `alice_01` are the same account.

<a id="file-backend-src-auth-rules-rs-s2"></a>

- **`password_ok`** · [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L35)<br>
  `fn password_ok(password: &str) -> bool`<br>
  Passwords are 8-128 characters (not bytes) and are never trimmed or otherwise altered.

<a id="file-backend-src-auth-rules-rs-s3"></a>

- **`email`** · [L41](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L41)<br>
  `fn email(raw: &str) -> Option<String>`<br>
  The normalized email (trimmed, lowercased), or `None` if it is not a plain ASCII `local@domain.tld` address. Deliberately stricter than RFC 5322: no quoted names, comments or IP-literal domains.

<a id="file-backend-src-auth-rules-rs-s4"></a>

- **`generate_code`** · [L65](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L65)<br>
  `fn generate_code() -> String`<br>
  A random six-digit code, zeros included (`004217`), drawn without modulo bias.

<a id="file-backend-src-auth-rules-rs-s5"></a>

- **`code`** · [L77](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L77)<br>
  `fn code(raw: &str) -> Option<String>`<br>
  The code as typed: surrounding whitespace removed, 1-32 printable characters. This is not the code's format (the demo code may be any string); a wrong code is rejected by comparison.

<a id="file-backend-src-auth-rules-rs-s6"></a>

- **`codes_match`** · [L83](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L83)<br>
  `fn codes_match(a: &str, b: &str) -> bool`<br>
  Equality that takes the same time wherever the strings differ.

<a id="file-backend-src-auth-rules-rs-s7"></a>

- **`hash_password`** · [L89](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L89)<br>
  `fn hash_password(password: &str) -> Result<String, argon2::password_hash::Error>`<br>
  Argon2id hash in PHC string format, with a fresh random salt. Slow on purpose: call from `spawn_blocking`.

<a id="file-backend-src-auth-rules-rs-s8"></a>

- **`verify_password`** · [L95](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L95)<br>
  `fn verify_password(password: &str, stored_hash: &str) -> bool`<br>
  Whether `password` matches a stored PHC hash. A malformed stored hash counts as a mismatch. Slow: use `spawn_blocking`.

<a id="file-backend-src-auth-rules-rs-s9"></a>

- **`dummy_hash`** · [L102](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L102)<br>
  `fn dummy_hash() -> &'static str`<br>
  A valid hash nobody knows the password of. Login verifies against it when the username does not exist, so an unknown username costs the same time as a wrong password.

<a id="file-backend-src-auth-rules-rs-s10"></a>

- **`new_token`** · [L108](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L108)<br>
  `fn new_token() -> (String, String)`<br>
  Returns (token for the cookie, hash for the database). Only the hash is stored.

<a id="file-backend-src-auth-rules-rs-s11"></a>

- **`hash_token`** · [L116](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L116)<br>
  `fn hash_token(token: &str) -> String`<br>
  Digest a session token for lookup or storage.

<a id="file-backend-src-auth-rules-rs-s12"></a>

- **`session_token`** · [L120](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L120)<br>
  `fn session_token(headers: &HeaderMap) -> Option<&str>`<br>
  Read the Grace session token from the request cookies. Return None if absent.

<a id="file-backend-src-auth-rules-rs-s13"></a>

- **`session_cookie`** · [L130](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L130)<br>
  `fn session_cookie(token: &str, secure: bool) -> String`<br>
  Format a new session cookie with the configured Secure policy.

<a id="file-backend-src-auth-rules-rs-s14"></a>

- **`clear_cookie`** · [L134](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L134)<br>
  `fn clear_cookie(secure: bool) -> String`<br>
  Format an expired cookie for the same name and path.

<a id="file-backend-src-auth-rules-rs-s15"></a>

- **`cookie`** · [L138](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L138)<br>
  `fn cookie(value: &str, max_age: i64, secure: bool) -> String`<br>
  Assemble the cookie value, maximum age and browser security attributes for issue or removal.

<a id="file-backend-src-auth-rules-rs-s16"></a>

- **`username_is_lowercased`** · [L148](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L148)<br>
  `fn username_is_lowercased() -> ()`<br>
  Test username is lowercased.

<a id="file-backend-src-auth-rules-rs-s17"></a>

- **`username_length_bounds`** · [L154](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L154)<br>
  `fn username_length_bounds() -> ()`<br>
  Test username length bounds.

<a id="file-backend-src-auth-rules-rs-s18"></a>

- **`username_rejects_everything_but_ascii_word_characters`** · [L163](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L163)<br>
  `fn username_rejects_everything_but_ascii_word_characters() -> ()`<br>
  Test username rejects everything but ascii word characters.

<a id="file-backend-src-auth-rules-rs-s19"></a>

- **`password_length_counts_characters`** · [L172](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L172)<br>
  `fn password_length_counts_characters() -> ()`<br>
  Test password length counts characters.

<a id="file-backend-src-auth-rules-rs-s20"></a>

- **`hashes_verify_and_use_fresh_salts`** · [L183](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L183)<br>
  `fn hashes_verify_and_use_fresh_salts() -> ()`<br>
  Test hashes verify and use fresh salts.

<a id="file-backend-src-auth-rules-rs-s21"></a>

- **`password_is_compared_exactly`** · [L193](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L193)<br>
  `fn password_is_compared_exactly() -> ()`<br>
  Test password is compared exactly.

<a id="file-backend-src-auth-rules-rs-s22"></a>

- **`malformed_stored_hash_never_verifies`** · [L201](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L201)<br>
  `fn malformed_stored_hash_never_verifies() -> ()`<br>
  Test malformed stored hash never verifies.

<a id="file-backend-src-auth-rules-rs-s23"></a>

- **`dummy_hash_is_valid_but_unguessable`** · [L208](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L208)<br>
  `fn dummy_hash_is_valid_but_unguessable() -> ()`<br>
  Test dummy hash is valid but unguessable.

<a id="file-backend-src-auth-rules-rs-s24"></a>

- **`email_is_normalized`** · [L214](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L214)<br>
  `fn email_is_normalized() -> ()`<br>
  Test email is normalized.

<a id="file-backend-src-auth-rules-rs-s25"></a>

- **`email_rejects_malformed_addresses`** · [L219](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L219)<br>
  `fn email_rejects_malformed_addresses() -> ()`<br>
  Test email rejects malformed addresses.

<a id="file-backend-src-auth-rules-rs-s26"></a>

- **`generated_codes_are_six_digits`** · [L235](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L235)<br>
  `fn generated_codes_are_six_digits() -> ()`<br>
  Test generated codes are six digits.

<a id="file-backend-src-auth-rules-rs-s27"></a>

- **`typed_code_is_trimmed_and_bounded`** · [L242](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L242)<br>
  `fn typed_code_is_trimmed_and_bounded() -> ()`<br>
  Test typed code is trimmed and bounded.

<a id="file-backend-src-auth-rules-rs-s28"></a>

- **`codes_match_only_when_equal`** · [L252](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/rules.rs#L252)<br>
  `fn codes_match_only_when_equal() -> ()`<br>
  Test codes match only when equal.

<a id="file-backend-src-auth-seed-test-account-sql"></a>

### `backend/src/auth/seed_test_account.sql`

Create credentials only for a newly inserted test learner. Accepts the parameterized password hash. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/seed_test_account.sql)

<a id="file-backend-src-auth-store-rs"></a>

### `backend/src/auth/store.rs`

PostgreSQL access for pending registrations, password credentials and sessions. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs)

**Local type declarations**

- `enum Start { Sent(SystemTime), UsernameTaken, EmailTaken, TooSoon(i64), }` [L46](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L46)
- `enum Resend { Sent(String, SystemTime), NoPending, TooSoon(i64), LimitReached, }` [L89](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L89)
- `enum Verify { Created(String), NoPending, Locked, WrongCode(i32), UsernameTaken, EmailTaken, }` [L140](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L140)

**Symbols**<br>
[`session_user`](#file-backend-src-auth-store-rs-s1) · [`init`](#file-backend-src-auth-store-rs-s2) · [`start_registration`](#file-backend-src-auth-store-rs-s3) · [`resend`](#file-backend-src-auth-store-rs-s4) · [`unsend`](#file-backend-src-auth-store-rs-s5) · [`wait_seconds`](#file-backend-src-auth-store-rs-s6) · [`verify`](#file-backend-src-auth-store-rs-s7) · [`credentials`](#file-backend-src-auth-store-rs-s8) · [`login_session`](#file-backend-src-auth-store-rs-s9) · [`insert_session`](#file-backend-src-auth-store-rs-s10) · [`delete_session`](#file-backend-src-auth-store-rs-s11)

<a id="file-backend-src-auth-store-rs-s1"></a>

- **`session_user`** · [L12](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L12)<br>
  `async fn session_user(db: &Object, token_hash: &str) -> Result<Option<(i64, String)>>`<br>
  The user behind an unexpired session, as (id, username).

<a id="file-backend-src-auth-store-rs-s2"></a>

- **`init`** · [L24](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L24)<br>
  `async fn init(pool: &Pool) -> Result<()>`<br>
  Creates `auth_credentials` (see `credentials.sql`). Safe to run on every start and from several pods at once. When configured with a valid test password hash, seed the shared account and grant operator access only to a matching credential.

<a id="file-backend-src-auth-store-rs-s3"></a>

- **`start_registration`** · [L57](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L57)<br>
  `async fn start_registration(db: &Object, email: &str, username: &str, password_hash: &str, code: &str) -> Result<Start>`<br>
  Records a registration waiting for its code, replacing any earlier attempt for the same email (the new code replaces the old, and the failed-attempt count starts again). Creates no user and no session.

<a id="file-backend-src-auth-store-rs-s4"></a>

- **`resend`** · [L97](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L97)<br>
  `async fn resend(db: &Object, email: &str) -> Result<Resend>`<br>
  Reserve another send for an existing pending registration. Report the stored code, cooldown or unavailable registration through Resend.

<a id="file-backend-src-auth-store-rs-s5"></a>

- **`unsend`** · [L118](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L118)<br>
  `async fn unsend(pool: &Pool, email: &str, sent_at: SystemTime) -> Result<()>`<br>
  The send did not happen (SendGrid failed), so give the cooldown and the send back.

<a id="file-backend-src-auth-store-rs-s6"></a>

- **`wait_seconds`** · [L129](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L129)<br>
  `async fn wait_seconds(db: &Object, email: &str) -> Result<i64>`<br>
  Read the remaining resend delay in seconds for this email.

<a id="file-backend-src-auth-store-rs-s7"></a>

- **`verify`** · [L154](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L154)<br>
  `async fn verify(db: &mut Object, email: &str, accept: impl FnOnce(&str) -> bool, token_hash: &str) -> Result<Verify>`<br>
  Finishes a registration: if `accept` approves the stored code, consumes the pending row, creates the user, its credentials and its first session in ONE transaction. A wrong code only counts a failed attempt.

<a id="file-backend-src-auth-store-rs-s8"></a>

- **`credentials`** · [L211](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L211)<br>
  `async fn credentials(db: &Object, username: &str) -> Result<Option<(i64, String)>>`<br>
  The user id and password hash for a normalized username.

<a id="file-backend-src-auth-store-rs-s9"></a>

- **`login_session`** · [L219](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L219)<br>
  `async fn login_session(db: &mut Object, user_id: i64, token_hash: &str) -> Result<()>`<br>
  Drops this user's expired sessions, then creates a fresh one.

<a id="file-backend-src-auth-store-rs-s10"></a>

- **`insert_session`** · [L227](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L227)<br>
  `async fn insert_session(db: &impl GenericClient, user_id: i64, token_hash: &str) -> Result<()>`<br>
  Store the user ID, token hash and session expiry through the supplied database client.

<a id="file-backend-src-auth-store-rs-s11"></a>

- **`delete_session`** · [L236](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/auth/store.rs#L236)<br>
  `async fn delete_session(db: &Object, token_hash: &str) -> Result<()>`<br>
  Delete the row matching the token hash. A missing row is harmless.

<a id="mod-grade"></a>

## Grade

Practice submissions, answer keys, progress and study time. [File index](#files)

<a id="file-backend-src-practice-explain-rs"></a>

### `backend/src/practice/explain.rs`

Build safe explanation requests from a saved answer and convert Function responses into learner-facing text. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs)

**Local type declarations**

- `struct Payload { prompt: String, submitted_answer: String, reference_answer: String, is_correct: bool, }` [L13](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L13)
- `struct FunctionResponse { explanation: String, }` [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L21)

**Symbols**<br>
[`field_ok`](#file-backend-src-practice-explain-rs-s1) · [`payload`](#file-backend-src-practice-explain-rs-s2) · [`unavailable`](#file-backend-src-practice-explain-rs-s3) · [`upstream_error`](#file-backend-src-practice-explain-rs-s4) · [`request`](#file-backend-src-practice-explain-rs-s5) · [`rejects_blank_and_overlong_function_fields`](#file-backend-src-practice-explain-rs-s6)

<a id="file-backend-src-practice-explain-rs-s1"></a>

- **`field_ok`** · [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L25)<br>
  `fn field_ok(s: &str) -> bool`<br>
  Check the bounds of a string before including it in an explanation request.

<a id="file-backend-src-practice-explain-rs-s2"></a>

- **`payload`** · [L30](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L30)<br>
  `fn payload(q: &QuestionRow, saved: &str, is_correct: bool) -> Result<Payload>`<br>
  Convert saved option IDs into visible option texts for the Function.

<a id="file-backend-src-practice-explain-rs-s3"></a>

- **`unavailable`** · [L61](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L61)<br>
  `fn unavailable() -> AppError`<br>
  Build the API error for an unavailable explanation service.

<a id="file-backend-src-practice-explain-rs-s4"></a>

- **`upstream_error`** · [L65](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L65)<br>
  `fn upstream_error() -> AppError`<br>
  Build the API error for a failed or invalid explanation response.

<a id="file-backend-src-practice-explain-rs-s5"></a>

- **`request`** · [L70](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L70)<br>
  `async fn request(payload: Payload) -> Result<String>`<br>
  Call the serverless Function with a 12-second client timeout. Require nonblank explanation text of at most 8,000 characters. Return the text, a 503 configuration error or a 502 upstream error.

<a id="file-backend-src-practice-explain-rs-s6"></a>

- **`rejects_blank_and_overlong_function_fields`** · [L86](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/explain.rs#L86)<br>
  `fn rejects_blank_and_overlong_function_fields() -> ()`<br>
  Test rejects blank and overlong function fields.

<a id="file-backend-src-practice-mod-rs"></a>

### `backend/src/practice/mod.rs`

HTTP entry points for graded submissions, progress revisions, explanations and finish statistics. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs)

**Local type declarations**

- `struct Versioned<T> { expected_revision: Option<i64>, data: T, }` [L42](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L42)
- `struct PositionBody { question_id: String, }` [L126](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L126)

**Symbols**<br>
[`router`](#file-backend-src-practice-mod-rs-s1) · [`Versioned<T>::revision`](#file-backend-src-practice-mod-rs-s2) · [`save_answer`](#file-backend-src-practice-mod-rs-s3) · [`explain_answer`](#file-backend-src-practice-mod-rs-s4) · [`save_position`](#file-backend-src-practice-mod-rs-s5) · [`finish`](#file-backend-src-practice-mod-rs-s6) · [`find_question`](#file-backend-src-practice-mod-rs-s7) · [`stats`](#file-backend-src-practice-mod-rs-s8)

<a id="file-backend-src-practice-mod-rs-s1"></a>

- **`router`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L32)<br>
  `fn router() -> Router<AppState>`<br>
  Mount study-time, answer, explanation, position and finish routes.

<a id="file-backend-src-practice-mod-rs-s2"></a>

- **`Versioned<T>::revision`** · [L49](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L49)<br>
  `fn revision(&self) -> Result<i64>`<br>
  Require a nonnegative expected_revision before accepting a progress write.

<a id="file-backend-src-practice-mod-rs-s3"></a>

- **`save_answer`** · [L56](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L56)<br>
  `async fn save_answer(State(s): State<AppState>, user: CurrentUser, Path((paper_id, question_id)): Path<(String, String)>, Body(body): Body<Versioned<rules::Submission>>) -> Result<Json<Value>>`<br>
  Find the owned question and grade its submitted answer. Reserve the expected revision, save the answer and compute current statistics within one transaction. Success returns `{answer: {saved_answer, is_correct, correct_answer, explanation, updated_at}, stats, revision}`. A missing revision yields 428. A stale revision yields 409 and the transaction cannot commit the grade.

<a id="file-backend-src-practice-mod-rs-s4"></a>

- **`explain_answer`** · [L106](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L106)<br>
  `async fn explain_answer(State(s): State<AppState>, user: CurrentUser, Path((paper_id, question_id)): Path<(String, String)>) -> Result<Json<Value>>`<br>
  Explain the signed-in user's last saved answer. Never changes grades or progress. Returns `{explanation: string}` for the learner’s stored answer.

<a id="file-backend-src-practice-mod-rs-s5"></a>

- **`save_position`** · [L130](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L130)<br>
  `async fn save_position(State(s): State<AppState>, user: CurrentUser, Path(paper_id): Path<String>, Body(body): Body<Versioned<PositionBody>>) -> Result<Json<Value>>`<br>
  Verify the requested question belongs to the owner’s paper, update the revision-checked position and return the new revision. Accepts `{question_id, expected_revision}` and returns `{revision}`.

<a id="file-backend-src-practice-mod-rs-s6"></a>

- **`finish`** · [L144](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L144)<br>
  `async fn finish(State(s): State<AppState>, user: CurrentUser, Path(paper_id): Path<String>) -> Result<Json<Value>>`<br>
  Finishing does not lock the paper or start a new round; it only reports the latest results. Updates the last activity time if progress exists. Returns `{stats}`.

<a id="file-backend-src-practice-mod-rs-s7"></a>

- **`find_question`** · [L153](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L153)<br>
  `async fn find_question(db: &Object, paper_id: i64, user_id: i64, question_id: &str) -> Result<QuestionRow>`<br>
  The question, if it is in a paper this user owns; otherwise 404.

<a id="file-backend-src-practice-mod-rs-s8"></a>

- **`stats`** · [L161](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/mod.rs#L161)<br>
  `async fn stats(db: &impl GenericClient, paper_id: i64, user_id: i64) -> Result<Stats>`<br>
  Results so far on a paper this user owns; 404 otherwise.

<a id="file-backend-src-practice-rules-rs"></a>

### `backend/src/practice/rules.rs`

Pure choice and written-answer grading, normalization and current-result counts. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs)

**Local type declarations**

- `struct Submission { option_id: Option<String>, text: Option<String>, }` [L29](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L29)
- `struct Stats { total: i64, answered: i64, correct: i64, incorrect: i64, unanswered: i64, }` [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L35)
- `enum GradingKey<'a> { Choice { option_ids: Vec<&'a str>, correct_option_id: Option<&'a str>, }, Text { accepted_answers: &'a [String], }, }` [L57](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L57)

**Symbols**<br>
[`normalize`](#file-backend-src-practice-rules-rs-s1) · [`Stats::of`](#file-backend-src-practice-rules-rs-s2) · [`invalid`](#file-backend-src-practice-rules-rs-s3) · [`grade`](#file-backend-src-practice-rules-rs-s4) · [`normalization_contract`](#file-backend-src-practice-rules-rs-s5) · [`whitespace_is_collapsed_without_inserting_spaces_for_punctuation`](#file-backend-src-practice-rules-rs-s6) · [`choice`](#file-backend-src-practice-rules-rs-s7) · [`text`](#file-backend-src-practice-rules-rs-s8) · [`choice_key`](#file-backend-src-practice-rules-rs-s9) · [`text_key`](#file-backend-src-practice-rules-rs-s10) · [`grades_choice_by_known_option_ids`](#file-backend-src-practice-rules-rs-s11) · [`grades_text_using_all_accepted_answers_and_preserves_original`](#file-backend-src-practice-rules-rs-s12) · [`rejects_missing_empty_oversized_or_nul_text`](#file-backend-src-practice-rules-rs-s13) · [`stats_count_current_answers_not_submission_history`](#file-backend-src-practice-rules-rs-s14)

<a id="file-backend-src-practice-rules-rs-s1"></a>

- **`normalize`** · [L9](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L9)<br>
  `fn normalize(input: &str) -> String`<br>
  Compare written answers without accents, punctuation, case, or extra whitespace. NFD (not NFKD) preserves compatibility distinctions such as ligatures.

<a id="file-backend-src-practice-rules-rs-s2"></a>

- **`Stats::of`** · [L45](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L45)<br>
  `fn of(total: usize, results: impl IntoIterator<Item = bool>) -> Self`<br>
  Count answered, correct, incorrect and unanswered questions from the total and the current Boolean results.

<a id="file-backend-src-practice-rules-rs-s3"></a>

- **`invalid`** · [L67](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L67)<br>
  `fn invalid(message: &'static str) -> AppError`<br>
  Create a bad-request error for an invalid answer payload.

<a id="file-backend-src-practice-rules-rs-s4"></a>

- **`grade`** · [L72](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L72)<br>
  `fn grade(submission: Submission, key: GradingKey<'_>) -> Result<(String, bool)>`<br>
  Grade before persisting. Returns the ORIGINAL answer and its grade, or a 400 error.

<a id="file-backend-src-practice-rules-rs-s5"></a>

- **`normalization_contract`** · [L104](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L104)<br>
  `fn normalization_contract() -> ()`<br>
  Test normalization contract.

<a id="file-backend-src-practice-rules-rs-s6"></a>

- **`whitespace_is_collapsed_without_inserting_spaces_for_punctuation`** · [L118](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L118)<br>
  `fn whitespace_is_collapsed_without_inserting_spaces_for_punctuation() -> ()`<br>
  Test whitespace is collapsed without inserting spaces for punctuation.

<a id="file-backend-src-practice-rules-rs-s7"></a>

- **`choice`** · [L125](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L125)<br>
  `fn choice(id: Option<&str>) -> Submission`<br>
  Build a choice submission for a grading test.

<a id="file-backend-src-practice-rules-rs-s8"></a>

- **`text`** · [L129](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L129)<br>
  `fn text(input: Option<&str>) -> Submission`<br>
  Build a free-text submission for a grading test.

<a id="file-backend-src-practice-rules-rs-s9"></a>

- **`choice_key`** · [L133](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L133)<br>
  `fn choice_key<'a>() -> GradingKey<'a>`<br>
  Build a choice answer key for the fixture.

<a id="file-backend-src-practice-rules-rs-s10"></a>

- **`text_key`** · [L137](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L137)<br>
  `fn text_key<'a>(answers: &'a [String]) -> GradingKey<'a>`<br>
  Wrap the fixture’s list of accepted strings as a grading key.

<a id="file-backend-src-practice-rules-rs-s11"></a>

- **`grades_choice_by_known_option_ids`** · [L142](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L142)<br>
  `fn grades_choice_by_known_option_ids() -> ()`<br>
  Test grades choice by known option ids.

<a id="file-backend-src-practice-rules-rs-s12"></a>

- **`grades_text_using_all_accepted_answers_and_preserves_original`** · [L152](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L152)<br>
  `fn grades_text_using_all_accepted_answers_and_preserves_original() -> ()`<br>
  Test grades text using all accepted answers and preserves original.

<a id="file-backend-src-practice-rules-rs-s13"></a>

- **`rejects_missing_empty_oversized_or_nul_text`** · [L165](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L165)<br>
  `fn rejects_missing_empty_oversized_or_nul_text() -> ()`<br>
  Test rejects missing empty oversized or nul text.

<a id="file-backend-src-practice-rules-rs-s14"></a>

- **`stats_count_current_answers_not_submission_history`** · [L180](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/rules.rs#L180)<br>
  `fn stats_count_current_answers_not_submission_history() -> ()`<br>
  Test stats count current answers not submission history.

<a id="file-backend-src-practice-store-rs"></a>

### `backend/src/practice/store.rs`

Read and write latest answers and revision-checked positions in PostgreSQL. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs)

**Local type declarations**

- `struct Saved { answer: String, is_correct: bool, updated_at: String, }` [L11](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L11)
- `struct Progress { question_id: i64, last_activity_at: String, revision: i64, }` [L17](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L17)

**Symbols**<br>
[`answers`](#file-backend-src-practice-store-rs-s1) · [`decode saved answer`](#file-backend-src-practice-store-rs-s6) · [`progress`](#file-backend-src-practice-store-rs-s2) · [`decode progress row`](#file-backend-src-practice-store-rs-s7) · [`save_answer`](#file-backend-src-practice-store-rs-s3) · [`save_position`](#file-backend-src-practice-store-rs-s4) · [`touch`](#file-backend-src-practice-store-rs-s5)

<a id="file-backend-src-practice-store-rs-s1"></a>

- **`answers`** · [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L25)<br>
  `async fn answers(db: &impl GenericClient, user_id: i64, question_ids: &[i64]) -> Result<HashMap<i64, Saved>>`<br>
  The user's latest answer for each of these questions that has one, keyed by question id.

<a id="file-backend-src-practice-store-rs-s6"></a>

- **`decode saved answer`** · [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L35)<br>
  `(row: &Row) -> (i64, Saved)`<br>
  Decode the database question ID and stored answer for lookup in the caller’s map.

<a id="file-backend-src-practice-store-rs-s2"></a>

- **`progress`** · [L40](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L40)<br>
  `async fn progress(db: &impl GenericClient, user_id: i64, paper_ids: &[i64]) -> Result<HashMap<i64, Progress>>`<br>
  Where the user is on each of these papers that they have started, keyed by paper id.

<a id="file-backend-src-practice-store-rs-s7"></a>

- **`decode progress row`** · [L48](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L48)<br>
  `(row: &Row) -> (i64, Progress)`<br>
  Decode the paper ID, current question, last activity timestamp and revision.

<a id="file-backend-src-practice-store-rs-s3"></a>

- **`save_answer`** · [L52](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L52)<br>
  `async fn save_answer(db: &deadpool_postgres::Transaction<'_>, user_id: i64, question_id: i64, answer: &str, is_correct: bool) -> Result<String>`<br>
  Called inside the transaction that has reserved the next progress revision.

<a id="file-backend-src-practice-store-rs-s4"></a>

- **`save_position`** · [L72](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L72)<br>
  `async fn save_position(db: &impl GenericClient, user_id: i64, paper_id: i64, question_id: i64, expected: i64) -> Result<i64>`<br>
  Conditionally advance the paper progress revision and set the question. Return the new revision or a conflict for a stale writer.

<a id="file-backend-src-practice-store-rs-s5"></a>

- **`touch`** · [L96](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/store.rs#L96)<br>
  `async fn touch(db: &Object, user_id: i64, paper_id: i64) -> Result<()>`<br>
  Bumps `last_activity_at` if the user has started the paper.

<a id="file-backend-src-practice-time-rs"></a>

### `backend/src/practice/time.rs`

Validate and merge reported study intervals in PostgreSQL. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/time.rs)

**Local type declarations**

- `struct Interval { start_ms: i64, end_ms: i64, }` [L5](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/time.rs#L5)

**Symbols**<br>
[`record`](#file-backend-src-practice-time-rs-s1)

<a id="file-backend-src-practice-time-rs-s1"></a>

- **`record`** · [L10](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/practice/time.rs#L10)<br>
  `async fn record(State(s): State<AppState>, user: CurrentUser, Body(span): Body<Interval>) -> Result<StatusCode>`<br>
  Validate recent epoch-millisecond study intervals of up to 30 seconds. Split at UTC midnight and union overlaps per user and day. Return 204.

<a id="mod-orchestrator"></a>

## Orchestrator

Application startup, shared request handling, operation tracing and serverless integration. [File index](#files)

<a id="file-backend-src-cloud-rs"></a>

### `backend/src/cloud.rs`

Typed HTTPS client for the private serverless Function. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/cloud.rs)

**Local type declarations**

- `enum FunctionError { Unavailable, Upstream }` [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/cloud.rs#L4)

**Symbols**<br>
[`call`](#file-backend-src-cloud-rs-s1)

<a id="file-backend-src-cloud-rs-s1"></a>

- **`call`** · [L6](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/cloud.rs#L6)<br>
  `async fn call<T: DeserializeOwned>(payload: &impl Serialize, timeout_secs: u64) -> Result<T, FunctionError>`<br>
  Serialize the request, invoke the configured serverless endpoint with its credentials and timeout, then decode the response as T. Return FunctionError for configuration, transport or response failures.

<a id="file-backend-src-common-rs"></a>

### `backend/src/common.rs`

Shared application state, database error conversion and JSON extraction. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs)

**Local type declarations**

- `struct AppState { pool: Pool, cookie_secure: bool, origins: Arc<Vec<String>>, }` [L16](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L16)
- `struct AppError { status: StatusCode, code: &'static str, message: String, details: Vec<String>, }` [L24](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L24)
- `struct RejectionStage(&'static str);` [L60](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L60)
- `type Result<T> = std::result::Result<T, AppError>;` [L98](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L98)
- `struct Body<T>(T);` [L106](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L106)

**Symbols**<br>
[`AppError::new`](#file-backend-src-common-rs-s1) · [`AppError::bad_request`](#file-backend-src-common-rs-s2) · [`AppError::unauthorized`](#file-backend-src-common-rs-s3) · [`AppError::not_found`](#file-backend-src-common-rs-s4) · [`AppError::internal`](#file-backend-src-common-rs-s5) · [`AppError::with_details`](#file-backend-src-common-rs-s6) · [`AppError as IntoResponse::into_response`](#file-backend-src-common-rs-s7) · [`AppError as From<deadpool_postgres :: PoolError>::from`](#file-backend-src-common-rs-s8) · [`AppError as From<tokio_postgres :: Error>::from`](#file-backend-src-common-rs-s9) · [`parse_id`](#file-backend-src-common-rs-s10) · [`Body<T>as FromRequest<S>::from_request`](#file-backend-src-common-rs-s11)

<a id="file-backend-src-common-rs-s1"></a>

- **`AppError::new`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L32)<br>
  `fn new(status: StatusCode, code: &'static str, message: impl Into<String>) -> Self`<br>
  Construct an API error from an HTTP status, stable code and display message.

<a id="file-backend-src-common-rs-s2"></a>

- **`AppError::bad_request`** · [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L35)<br>
  `fn bad_request(code: &'static str, message: impl Into<String>) -> Self`<br>
  Construct an HTTP 400 error with the supplied code and message.

<a id="file-backend-src-common-rs-s3"></a>

- **`AppError::unauthorized`** · [L38](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L38)<br>
  `fn unauthorized() -> Self`<br>
  Construct the standard error for a missing or invalid user session.

<a id="file-backend-src-common-rs-s4"></a>

- **`AppError::not_found`** · [L41](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L41)<br>
  `fn not_found() -> Self`<br>
  Construct the standard error for an unavailable resource.

<a id="file-backend-src-common-rs-s5"></a>

- **`AppError::internal`** · [L44](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L44)<br>
  `fn internal() -> Self`<br>
  Construct the generic server error returned to clients.

<a id="file-backend-src-common-rs-s6"></a>

- **`AppError::with_details`** · [L48](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L48)<br>
  `fn with_details(mut self, mut details: Vec<String>) -> Self`<br>
  Attach validation messages. Keep the first 20 and summarize any remaining errors.

<a id="file-backend-src-common-rs-s7"></a>

- **`AppError as IntoResponse::into_response`** · [L63](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L63)<br>
  `fn into_response(self) -> Response`<br>
  Emit the common JSON error envelope, set its HTTP status and attach a tracing stage for recognized rejections.

<a id="file-backend-src-common-rs-s8"></a>

- **`AppError as From<deadpool_postgres :: PoolError>::from`** · [L81](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L81)<br>
  `fn from(e: deadpool_postgres::PoolError) -> Self`<br>
  Convert the indicated database error into the public AppError. Pool and closed-connection failures map to service unavailable.

<a id="file-backend-src-common-rs-s9"></a>

- **`AppError as From<tokio_postgres :: Error>::from`** · [L88](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L88)<br>
  `fn from(e: tokio_postgres::Error) -> Self`<br>
  Convert the indicated database error into the public AppError. Pool and closed-connection failures map to service unavailable.

<a id="file-backend-src-common-rs-s10"></a>

- **`parse_id`** · [L101](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L101)<br>
  `fn parse_id(raw: &str) -> Result<i64>`<br>
  Paper ids are opaque strings to clients; anything unparsable simply does not exist.

<a id="file-backend-src-common-rs-s11"></a>

- **`Body<T>as FromRequest<S>::from_request`** · [L111](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/common.rs#L111)<br>
  `async fn from_request(req: Request, state: &S) -> Result<Self>`<br>
  Decode a JSON request body and convert extraction failures into the shared error shape. Distinguish body size, media type and malformed JSON.

<a id="file-backend-src-demo-cpu-rs"></a>

### `backend/src/demo_cpu.rs`

Application-pod worker for an operator-controlled HPA rehearsal. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/demo_cpu.rs)

**Symbols**<br>
[`run`](#file-backend-src-demo-cpu-rs-s1) · [`run CPU pulse`](#file-backend-src-demo-cpu-rs-s2)

<a id="file-backend-src-demo-cpu-rs-s1"></a>

- **`run`** · [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/demo_cpu.rs#L4)<br>
  `async fn run() -> ()`<br>
  Poll the dashboard lease. Run a bounded CPU pulse on a blocking worker for each 204. GRACE_HPA_FAST selects pulse and pause durations.

<a id="file-backend-src-demo-cpu-rs-s2"></a>

- **`run CPU pulse`** · [L19](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/demo_cpu.rs#L19)<br>
  `() -> ()`<br>
  Spin on a blocking worker for the bounded duration selected by the fast rehearsal setting.

<a id="file-backend-src-devops-rs"></a>

### `backend/src/devops.rs`

Authenticated DevOps pages, operation logs and private dashboard proxy. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs)

**Local type declarations**

- `struct Cursor { before: Option<i64>, pod: String, status: String, trace: String, }` [L107](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L107)
- `enum Action { OpenOverview, OpenLibrary, OpenPaper, OpenUpload, OpenGenerator, OpenDevops, CopyCompose, CopyMinikube, CopyDoks, ViewLogs, ViewTopology, ViewMetrics, ViewReadiness, FilterWorker, ViewTrace, SelectEnvironment, ToggleFolder, ReviewAnswers, ChangeTheme, SelectQuestionTypes, SelectUploadFile, OpenLibraryDialog, CloseLibraryDialog, }` [L143](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L143)
- `struct Activity { action: Action, }` [L169](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L169)
- `struct ActionName(&'static str);` [L173](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L173)

**Symbols**<br>
[`environment`](#file-backend-src-devops-rs-s1) · [`allowed`](#file-backend-src-devops-rs-s2) · [`authorize`](#file-backend-src-devops-rs-s3) · [`prune`](#file-backend-src-devops-rs-s4) · [`pages`](#file-backend-src-devops-rs-s5) · [`set private cache policy`](#file-backend-src-devops-rs-s16) · [`page`](#file-backend-src-devops-rs-s6) · [`asset`](#file-backend-src-devops-rs-s7) · [`router`](#file-backend-src-devops-rs-s8) · [`access`](#file-backend-src-devops-rs-s9) · [`logs`](#file-backend-src-devops-rs-s10) · [`activity`](#file-backend-src-devops-rs-s11) · [`unavailable`](#file-backend-src-devops-rs-s12) · [`client`](#file-backend-src-devops-rs-s13) · [`cluster`](#file-backend-src-devops-rs-s14) · [`stream next dashboard chunk`](#file-backend-src-devops-rs-s17) · [`control`](#file-backend-src-devops-rs-s15)

<a id="file-backend-src-devops-rs-s1"></a>

- **`environment`** · [L17](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L17)<br>
  `fn environment() -> String`<br>
  Read the deployment label from GRACE_ENVIRONMENT with Compose as the default.

<a id="file-backend-src-devops-rs-s2"></a>

- **`allowed`** · [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L21)<br>
  `async fn allowed(db: &Object, id: i64) -> Result<bool>`<br>
  Test whether the user ID has a row in devops_operator.

<a id="file-backend-src-devops-rs-s3"></a>

- **`authorize`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L27)<br>
  `async fn authorize(state: &AppState, user: &CurrentUser) -> Result<Object>`<br>
  Acquire a database connection, check operator membership and return 403 if access is denied.

<a id="file-backend-src-devops-rs-s4"></a>

- **`prune`** · [L39](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L39)<br>
  `async fn prune(pool: Pool) -> ()`<br>
  Remove expired operation log rows periodically.

<a id="file-backend-src-devops-rs-s5"></a>

- **`pages`** · [L56](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L56)<br>
  `fn pages() -> Router<AppState>`<br>
  Mount the protected dashboard HTML and asset routes.

<a id="file-backend-src-devops-rs-s16"></a>

- **`set private cache policy`** · [L60](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L60)<br>
  `(response: Response) -> Future<Output = Response>`<br>
  Attach private, no-store to protected dashboard pages and assets.

<a id="file-backend-src-devops-rs-s6"></a>

- **`page`** · [L65](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L65)<br>
  `async fn page(State(s): State<AppState>, user: Result<CurrentUser>) -> Result<Response>`<br>
  Resolve the user session, check operator access and serve the environment-specific dashboard page or login redirect.

<a id="file-backend-src-devops-rs-s7"></a>

- **`asset`** · [L82](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L82)<br>
  `async fn asset(State(s): State<AppState>, user: CurrentUser, axum::extract::Path(file): axum::extract::Path<String>) -> Result<Response>`<br>
  Serve an allow-listed embedded dashboard asset after the operator check.

<a id="file-backend-src-devops-rs-s8"></a>

- **`router`** · [L93](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L93)<br>
  `fn router() -> Router<AppState>`<br>
  Mount operator access, log queries, cluster proxy, load controls and learner activity routes.

<a id="file-backend-src-devops-rs-s9"></a>

- **`access`** · [L101](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L101)<br>
  `async fn access(State(s): State<AppState>, u: CurrentUser) -> Result<StatusCode>`<br>
  Return 204 when the current account passes the operator check.

<a id="file-backend-src-devops-rs-s10"></a>

- **`logs`** · [L113](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L113)<br>
  `async fn logs(State(s): State<AppState>, u: CurrentUser, Query(cursor): Query<Cursor>) -> Result<Json<Value>>`<br>
  Read filtered operation records and available pod names. Return a cursor for older records. Returns `{items, pods, before, environment}`. A page contains at most 50 events from the past seven days, with filters for pod, status prefix and request ID prefix.

<a id="file-backend-src-devops-rs-s11"></a>

- **`activity`** · [L174](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L174)<br>
  `async fn activity(_: CurrentUser, Body(input): Body<Activity>) -> Response`<br>
  Validate a browser activity name and attach the action to the response for request tracing.

<a id="file-backend-src-devops-rs-s12"></a>

- **`unavailable`** · [L205](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L205)<br>
  `fn unavailable() -> AppError`<br>
  Build the service-unavailable response used when the cluster dashboard cannot be reached.

<a id="file-backend-src-devops-rs-s13"></a>

- **`client`** · [L212](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L212)<br>
  `fn client() -> reqwest::Client`<br>
  Construct the HTTP client used for internal dashboard requests.

<a id="file-backend-src-devops-rs-s14"></a>

- **`cluster`** · [L225](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L225)<br>
  `async fn cluster(State(s): State<AppState>, u: CurrentUser, headers: HeaderMap, axum::extract::Path(resource): axum::extract::Path<String>) -> Result<Response>`<br>
  Authorize the request, select an allowed dashboard resource, then proxy its response, including an SSE body when requested.

<a id="file-backend-src-devops-rs-s17"></a>

- **`stream next dashboard chunk`** · [L237](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L237)<br>
  `(response: reqwest::Response) -> Future<Output = Result<Option<(Bytes, reqwest::Response)>, reqwest::Error>>`<br>
  Read the proxy response incrementally so an SSE connection can deliver updates as they arrive.

<a id="file-backend-src-devops-rs-s15"></a>

- **`control`** · [L242](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/devops.rs#L242)<br>
  `async fn control(State(s): State<AppState>, u: CurrentUser, axum::extract::Path(cmd): axum::extract::Path<String>, headers: HeaderMap) -> Result<Response>`<br>
  Authorize a load command and forward it with session credentials to the private dashboard endpoint.

<a id="file-backend-src-main-rs"></a>

### `backend/src/main.rs`

Grace application binary. Starts the HTTP app, migrations, guards and background services. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs)

**Symbols**<br>
[`main`](#file-backend-src-main-rs-s1) · [`env`](#file-backend-src-main-rs-s2) · [`GET /health/live`](#file-backend-src-main-rs-s3) · [`make_pool`](#file-backend-src-main-rs-s4) · [`migrate`](#file-backend-src-main-rs-s5) · [`try_migrate`](#file-backend-src-main-rs-s6) · [`require_origin`](#file-backend-src-main-rs-s7) · [`ready`](#file-backend-src-main-rs-s8) · [`shutdown`](#file-backend-src-main-rs-s9)

<a id="file-backend-src-main-rs-s1"></a>

- **`main`** · [L48](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L48)<br>
  `async fn main() -> ()`<br>
  Load configuration, create the pool, migrate PostgreSQL and initialize authentication. Attach middleware, API modules, assets, background tasks and shutdown handling.

<a id="file-backend-src-main-rs-s2"></a>

- **`env`** · [L49](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L49)<br>
  `env(k: &str, d: &str) -> String`<br>
  Read a configuration value with a fallback.

<a id="file-backend-src-main-rs-s3"></a>

- **`GET /health/live`** · [L81](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L81)<br>
  `GET /health/live() -> Future<Output = StatusCode>`<br>
  Return HTTP 200 when the app can serve requests.

<a id="file-backend-src-main-rs-s4"></a>

- **`make_pool`** · [L92](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L92)<br>
  `fn make_pool(url: &str) -> Pool`<br>
  Build the PostgreSQL connection pool from the database URL.

<a id="file-backend-src-main-rs-s5"></a>

- **`migrate`** · [L102](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L102)<br>
  `async fn migrate(pool: &Pool) -> ()`<br>
  Waits up to 30 s for the database, then applies each migration once.

<a id="file-backend-src-main-rs-s6"></a>

- **`try_migrate`** · [L116](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L116)<br>
  `async fn try_migrate(pool: &Pool) -> Result<(), Box<dyn std::error::Error>>`<br>
  An advisory lock keeps several pods starting together from migrating twice.

<a id="file-backend-src-main-rs-s7"></a>

- **`require_origin`** · [L137](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L137)<br>
  `async fn require_origin(State(s): State<AppState>, req: Request, next: Next) -> Response`<br>
  Cookie sessions need a same-origin check on every state-changing request (CSRF).

<a id="file-backend-src-main-rs-s8"></a>

- **`ready`** · [L147](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L147)<br>
  `async fn ready(State(s): State<AppState>) -> StatusCode`<br>
  Acquire a pool connection and probe the database to determine HTTP readiness.

<a id="file-backend-src-main-rs-s9"></a>

- **`shutdown`** · [L155](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/main.rs#L155)<br>
  `async fn shutdown() -> ()`<br>
  Wait for a process termination signal so the HTTP server can stop gracefully.

<a id="file-backend-src-observation-rs"></a>

### `backend/src/observation.rs`

Request tracing, durable operation events, bounded retries and Prometheus counters. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs)

**Local type declarations**

- `struct Answers { total: u64, failed: u64, seconds: f64, }` [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L35)

**Symbols**<br>
[`step`](#file-backend-src-observation-rs-s1) · [`append measured stage`](#file-backend-src-observation-rs-s7) · [`record`](#file-backend-src-observation-rs-s2) · [`start_metrics`](#file-backend-src-observation-rs-s3) · [`GET /metrics`](#file-backend-src-observation-rs-s4) · [`save_log`](#file-backend-src-observation-rs-s5) · [`queue_retry`](#file-backend-src-observation-rs-s6) · [`start log retry worker`](#file-backend-src-observation-rs-s8)

<a id="file-backend-src-observation-rs-s1"></a>

- **`step`** · [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L21)<br>
  `async fn step<T>(name: &'static str, work: impl Future<Output = crate::common::Result<T>>) -> crate::common::Result<T>`<br>
  Measure a supplied future and append its named duration to the active request trace. Return the future’s result.

<a id="file-backend-src-observation-rs-s7"></a>

- **`append measured stage`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L27)<br>
  `(steps: &RefCell<Vec<Value>>) -> ()`<br>
  Append the stage name, duration in microseconds and success flag to the active request trace.

<a id="file-backend-src-observation-rs-s2"></a>

- **`record`** · [L46](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L46)<br>
  `async fn record(axum::extract::State(state): axum::extract::State<crate::common::AppState>, req: Request, next: Next) -> Response`<br>
  Wrap an HTTP request, correlate its operation and timings, emit structured logs and update applicable answer metrics.

<a id="file-backend-src-observation-rs-s3"></a>

- **`start_metrics`** · [L145](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L145)<br>
  `async fn start_metrics() -> ()`<br>
  Start the dedicated metrics listener and expose application counters in Prometheus text format.

<a id="file-backend-src-observation-rs-s4"></a>

- **`GET /metrics`** · [L152](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L152)<br>
  `GET /metrics() -> Future<Output = String>`<br>
  Render the current answer counters and cumulative seconds in Prometheus text format.

<a id="file-backend-src-observation-rs-s5"></a>

- **`save_log`** · [L161](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L161)<br>
  `async fn save_log(pool: &deadpool_postgres::Pool, event: &serde_json::Value) -> crate::common::Result<()>`<br>
  Insert the structured request event into the persistent operation log.

<a id="file-backend-src-observation-rs-s6"></a>

- **`queue_retry`** · [L171](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L171)<br>
  `fn queue_retry(pool: deadpool_postgres::Pool, event: serde_json::Value) -> ()`<br>
  Schedule bounded retries for an event that could not be persisted. Report overflow to process logs.

<a id="file-backend-src-observation-rs-s8"></a>

- **`start log retry worker`** · [L174](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/observation.rs#L174)<br>
  `() -> mpsc::Sender<Value>`<br>
  Create the shared queue and start a worker that retries the current log row after database failures.

<a id="file-backend-src-operations-rs"></a>

### `backend/src/operations.rs`

Map route/method pairs to operation names. Includes a route coverage test. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/operations.rs)

**Symbols**<br>
[`name`](#file-backend-src-operations-rs-s1) · [`router_methods_have_display_names`](#file-backend-src-operations-rs-s2)

<a id="file-backend-src-operations-rs-s1"></a>

- **`name`** · [L2](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/operations.rs#L2)<br>
  `fn name(method: &str, route: &str) -> Option<&'static str>`<br>
  Map a method and matched route pattern to the human-readable operation label used in traces.

<a id="file-backend-src-operations-rs-s2"></a>

- **`router_methods_have_display_names`** · [L37](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/operations.rs#L37)<br>
  `fn router_methods_have_display_names() -> ()`<br>
  Test router methods have display names.

<a id="file-functions-packages-grace-explain-answer-index-js"></a>

### `functions/packages/grace/explain-answer/index.js`

Serverless HTTP action. Dispatch model-assisted explanations and practice-paper generation. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js)

**Entry contract.** Generation uses action=generate_paper, topic, count and optional question_types. Explanation uses prompt, submitted_answer, reference_answer and is_correct. The web action returns statusCode, optional headers and a body.

**Symbols**<br>
[`main`](#file-functions-packages-grace-explain-answer-index-js-s1) · [`main / every`](#file-functions-packages-grace-explain-answer-index-js-s2) · [`main / every`](#file-functions-packages-grace-explain-answer-index-js-s3) · [`main / every`](#file-functions-packages-grace-explain-answer-index-js-s4) · [`main / every`](#file-functions-packages-grace-explain-answer-index-js-s5) · [`every / some`](#file-functions-packages-grace-explain-answer-index-js-s6)

<a id="file-functions-packages-grace-explain-answer-index-js-s1"></a>

- **`main`** · [L23](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js#L23)<br>
  `main(event: WebActionEvent) → Promise<{statusCode: number, headers?: Record<string,string>, body: {explanation: string} | PaperFile | {error: string}}>`<br>
  Handle a POST web-action event. Check explanation or generation inputs, call the model and validate the result. Return an explanation object or paper JSON. Return a structured HTTP error on validation, configuration, timeout or upstream failure.

<a id="file-functions-packages-grace-explain-answer-index-js-s2"></a>

- **`main / every`** · [L34](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js#L34)<br>
  `every(t: unknown) → boolean`<br>
  Check whether every item matches with `questionTypes.includes(t)`.

<a id="file-functions-packages-grace-explain-answer-index-js-s3"></a>

- **`main / every`** · [L41](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js#L41)<br>
  `every(s: unknown) → boolean | ""`<br>
  Check whether every item matches with `typeof s === 'string' && s.trim() && [...s].length <= 2000`.

<a id="file-functions-packages-grace-explain-answer-index-js-s4"></a>

- **`main / every`** · [L73](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js#L73)<br>
  `every(q: GeneratedQuestion) → boolean`<br>
  Check whether every item matches with `allowed.includes(q?.type)`.

<a id="file-functions-packages-grace-explain-answer-index-js-s5"></a>

- **`main / every`** · [L74](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js#L74)<br>
  `every(t: string) → boolean`<br>
  Check whether every item matches with `body.questions.some(q => q.type === t)`.

<a id="file-functions-packages-grace-explain-answer-index-js-s6"></a>

- **`every / some`** · [L74](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/packages/grace/explain-answer/index.js#L74)<br>
  `some(q: GeneratedQuestion) → boolean`<br>
  Check whether any item matches with `q.type === t`.

<a id="file-functions-project-yml"></a>

### `functions/project.yml`

Declare the deployable Functions package/action, runtime and environment mapping. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/functions/project.yml)

<a id="mod-frontend"></a>

## Frontend

Learner React application and operator/viewer browser code. [File index](#files)

<a id="file-dashboard-app-js"></a>

### `dashboard/app.js`

Render live topology, worker selection, metrics, load-test phases and pod activity in the browser. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js)

**Runtime data shapes.** `PlotPoint = [epochSeconds: number, value: number]`. `RangeSample = [number, string | number]`. A PlotLine has a name and points. A PrometheusSeries has metric labels and values. The snapshot’s RunRow has id, client, pod and server_status. Completion has id, start, end, status and timeout. PodEvent has id, action, pod and time. See the Rust dashboard snapshot and Kubernetes projections for their producers.

**Symbols**<br>
[`activity`](#file-dashboard-app-js-s1) · [`activity / catch`](#file-dashboard-app-js-s2) · [`operatorFetch`](#file-dashboard-app-js-s3) · [`$`](#file-dashboard-app-js-s4) · [`time`](#file-dashboard-app-js-s5) · [`svg`](#file-dashboard-app-js-s6) · [`label`](#file-dashboard-app-js-s7) · [`box`](#file-dashboard-app-js-s8) · [`choose`](#file-dashboard-app-js-s9) · [`drawExplorer`](#file-dashboard-app-js-s10) · [`drawExplorer / button.onclick`](#file-dashboard-app-js-s11) · [`drawExplorer / filter`](#file-dashboard-app-js-s12) · [`drawMap`](#file-dashboard-app-js-s13) · [`drawMap / sort`](#file-dashboard-app-js-s14) · [`drawMap / map`](#file-dashboard-app-js-s15) · [`drawMap / some`](#file-dashboard-app-js-s16) · [`drawMap / filter`](#file-dashboard-app-js-s17) · [`drawMap / group.onclick`](#file-dashboard-app-js-s18) · [`drawMap / group.onkeydown`](#file-dashboard-app-js-s19) · [`drawMap / forEach`](#file-dashboard-app-js-s20) · [`forEach / filter`](#file-dashboard-app-js-s21) · [`drawMap / forEach`](#file-dashboard-app-js-s22) · [`drawMap / flatMap`](#file-dashboard-app-js-s23) · [`drawMap / forEach`](#file-dashboard-app-js-s24) · [`drawMap / curve`](#file-dashboard-app-js-s25) · [`drawMap / addEventListener`](#file-dashboard-app-js-s26) · [`drawMap / addEventListener`](#file-dashboard-app-js-s27) · [`drawRun`](#file-dashboard-app-js-s28) · [`drawRun / map`](#file-dashboard-app-js-s29) · [`drawRun / filter`](#file-dashboard-app-js-s30) · [`drawRun / filter`](#file-dashboard-app-js-s31) · [`drawRun / map`](#file-dashboard-app-js-s32) · [`drawRun / map`](#file-dashboard-app-js-s33) · [`drawRun / forEach`](#file-dashboard-app-js-s34) · [`drawRun / filter`](#file-dashboard-app-js-s35) · [`plot`](#file-dashboard-app-js-s36) · [`plot / flatMap`](#file-dashboard-app-js-s37) · [`flatMap / map`](#file-dashboard-app-js-s38) · [`plot / x`](#file-dashboard-app-js-s39) · [`plot / y`](#file-dashboard-app-js-s40) · [`plot / forEach`](#file-dashboard-app-js-s41) · [`drawAppCpu`](#file-dashboard-app-js-s42) · [`drawAppCpu / map`](#file-dashboard-app-js-s43) · [`drawAppCpu / filter`](#file-dashboard-app-js-s44) · [`drawAppCpu / sort`](#file-dashboard-app-js-s45) · [`drawFlow`](#file-dashboard-app-js-s46) · [`drawFlow / map`](#file-dashboard-app-js-s47) · [`map / map`](#file-dashboard-app-js-s48) · [`map / filter`](#file-dashboard-app-js-s49) · [`drawFlow / every`](#file-dashboard-app-js-s50) · [`filter`](#file-dashboard-app-js-s51) · [`drawPodEvents`](#file-dashboard-app-js-s52) · [`drawPodEvents / map`](#file-dashboard-app-js-s53) · [`drawPodEvents / filter`](#file-dashboard-app-js-s54) · [`drawPodEvents / sort`](#file-dashboard-app-js-s55) · [`drawResourceStrip`](#file-dashboard-app-js-s56) · [`drawResourceStrip / filter`](#file-dashboard-app-js-s57) · [`drawResourceStrip / sort`](#file-dashboard-app-js-s58) · [`drawCharts`](#file-dashboard-app-js-s59) · [`drawCharts / flatMap`](#file-dashboard-app-js-s60) · [`flatMap / filter`](#file-dashboard-app-js-s61) · [`flatMap / map`](#file-dashboard-app-js-s62) · [`map / map`](#file-dashboard-app-js-s63) · [`drawCharts / map`](#file-dashboard-app-js-s64) · [`drawCharts / some`](#file-dashboard-app-js-s65) · [`drawCharts / forEach`](#file-dashboard-app-js-s66) · [`drawHealth`](#file-dashboard-app-js-s67) · [`drawHealth / map`](#file-dashboard-app-js-s68) · [`drawHealth / filter`](#file-dashboard-app-js-s69) · [`staleProbe`](#file-dashboard-app-js-s70) · [`drawLoadTest`](#file-dashboard-app-js-s71) · [`drawLoadTest / seconds`](#file-dashboard-app-js-s72) · [`$("loadButton").onclick`](#file-dashboard-app-js-s73) · [`showSync`](#file-dashboard-app-js-s74) · [`selectView`](#file-dashboard-app-js-s75) · [`selectView / find`](#file-dashboard-app-js-s76) · [`addEventListener`](#file-dashboard-app-js-s77) · [`$("overview").onclick`](#file-dashboard-app-js-s78) · [`recordContact`](#file-dashboard-app-js-s79) · [`contactLost`](#file-dashboard-app-js-s80) · [`feed.onmessage`](#file-dashboard-app-js-s81) · [`$("worker").onchange`](#file-dashboard-app-js-s82) · [`fetchMetrics`](#file-dashboard-app-js-s83)

<a id="file-dashboard-app-js-s1"></a>

- **`activity`** · [L5](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L5)<br>
  `activity(action: string) → void`<br>
  Record an operator interaction via POST /api/activity outside public viewer mode.

<a id="file-dashboard-app-js-s2"></a>

- **`activity / catch`** · [L6](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L6)<br>
  `catch() → void`<br>
  Discard this completion and return without a value.

<a id="file-dashboard-app-js-s3"></a>

- **`operatorFetch`** · [L8](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L8)<br>
  `operatorFetch(path: string, options: RequestInit | undefined) → Promise<Response>`<br>
  Fetch a protected dashboard resource and handle lost operator access before returning the HTTP response.

<a id="file-dashboard-app-js-s4"></a>

- **`$`** · [L13](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L13)<br>
  `$(id: string) → HTMLElement | null`<br>
  Find a dashboard element by its HTML ID.

<a id="file-dashboard-app-js-s5"></a>

- **`time`** · [L15](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L15)<br>
  `time(ms: number) → string`<br>
  Format an epoch-millisecond timestamp for the browser’s locale.

<a id="file-dashboard-app-js-s6"></a>

- **`svg`** · [L24](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L24)<br>
  `svg(tag: string, attributes: Record<string,string | number>, parent: SVGElement, label: string | undefined) → SVGElement`<br>
  Create an SVG element, apply attributes, optionally set text, append it and return the new element.

<a id="file-dashboard-app-js-s7"></a>

- **`label`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L32)<br>
  `label(parent: SVGElement, x: number, y: number, text: string, color: string = "#dde0e7", size: number = 12) → SVGTextElement`<br>
  Append an SVG text label at the given coordinates.

<a id="file-dashboard-app-js-s8"></a>

- **`box`** · [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L35)<br>
  `box(parent: SVGElement, x: number, y: number, width: number, height: number, fill: string, stroke: string) → SVGRectElement`<br>
  Append a rounded rectangle with the requested bounds and colors.

<a id="file-dashboard-app-js-s9"></a>

- **`choose`** · [L38](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L38)<br>
  `choose(node: string) → void`<br>
  Set the active worker filter, log the interaction and redraw the dependent views.

<a id="file-dashboard-app-js-s10"></a>

- **`drawExplorer`** · [L45](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L45)<br>
  `drawExplorer(names: string[], nodes: Record<string,NodeSnapshot>, pods: Record<string,PodSnapshot>) → void`<br>
  Render worker buttons, pod counts and selection state from resource snapshots.

<a id="file-dashboard-app-js-s11"></a>

- **`drawExplorer / button.onclick`** · [L62](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L62)<br>
  `button.onclick() → void`<br>
  Handle the interface event with `choose(name === selection ? "" : name)`.

<a id="file-dashboard-app-js-s12"></a>

- **`drawExplorer / filter`** · [L66](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L66)<br>
  `filter([, p]: [string, any]) → boolean`<br>
  Keep items satisfying the predicate with `p.node === name`.

<a id="file-dashboard-app-js-s13"></a>

- **`drawMap`** · [L90](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L90)<br>
  `drawMap(animate: boolean | undefined) → void`<br>
  Build the SVG topology from nodes, services, pods and endpoints. Optionally animate request paths.

<a id="file-dashboard-app-js-s14"></a>

- **`drawMap / sort`** · [L119](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L119)<br>
  `sort(a: string, b: string) → number`<br>
  Compare items for the display order with `slots.get(a) - slots.get(b)`.

<a id="file-dashboard-app-js-s15"></a>

- **`drawMap / map`** · [L124](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L124)<br>
  `map(n: string) → HTMLOptionElement`<br>
  Map each input item to its display or data representation with `new Option(n, n)`.

<a id="file-dashboard-app-js-s16"></a>

- **`drawMap / some`** · [L128](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L128)<br>
  `some(p: PodSnapshot) → boolean`<br>
  Check whether any item matches with `!p.node || !nodes[p.node]`.

<a id="file-dashboard-app-js-s17"></a>

- **`drawMap / filter`** · [L140](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L140)<br>
  `filter([, p]: [string, any]) → boolean`<br>
  Keep items satisfying the predicate with `node === "Awaiting placement" ? !p.node || !nodes[p.node] : p.node === node`.

<a id="file-dashboard-app-js-s18"></a>

- **`drawMap / group.onclick`** · [L162](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L162)<br>
  `group.onclick() → void`<br>
  Handle the interface event with `choose(selection === node ? "" : node)`.

<a id="file-dashboard-app-js-s19"></a>

- **`drawMap / group.onkeydown`** · [L163](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L163)<br>
  `group.onkeydown(e: KeyboardEvent) → void`<br>
  Handle the interface event with `{ if (e.key === "Enter" || e.key === " ") { e.preventDefault(); group.onclick(); } }`.

<a id="file-dashboard-app-js-s20"></a>

- **`drawMap / forEach`** · [L182](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L182)<br>
  `forEach([name, p]: [string, any], i: number) → void`<br>
  Draw each pod in its node group, including readiness and the number of attributed requests.

<a id="file-dashboard-app-js-s21"></a>

- **`forEach / filter`** · [L186](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L186)<br>
  `filter(row: RunRow) → boolean`<br>
  Keep items satisfying the predicate with `row.pod === name`.

<a id="file-dashboard-app-js-s22"></a>

- **`drawMap / forEach`** · [L204](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L204)<br>
  `forEach(svc: string, i: number) → void`<br>
  Apply the operation to each entry with `{ const y = 37 + i * 70; services[svc] = [129, y + 19]; box(cards, 10, y, 119, 39, "#252b35", "#536a88"); label(cards, 20, y + 24, svc + " service", "#cbdefa", 12); }`.

<a id="file-dashboard-app-js-s23"></a>

- **`drawMap / flatMap`** · [L211](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L211)<br>
  `flatMap(p: PodSnapshot) → string[]`<br>
  Flatten the mapped entries with `p.claims || []`.

<a id="file-dashboard-app-js-s24"></a>

- **`drawMap / forEach`** · [L213](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L213)<br>
  `forEach(claim: string, i: number) → void`<br>
  Draw the persistent claim card and record its graph coordinates for links.

<a id="file-dashboard-app-js-s25"></a>

- **`drawMap / curve`** · [L227](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L227)<br>
  `curve(a: [number,number], b: [number,number]) → string`<br>
  Build the SVG cubic path string between two coordinate pairs.

<a id="file-dashboard-app-js-s26"></a>

- **`drawMap / addEventListener`** · [L321](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L321)<br>
  `addEventListener() → void`<br>
  Compute the value or action for `addEventListener` with `dot.setAttribute("visibility", "visible")`.

<a id="file-dashboard-app-js-s27"></a>

- **`drawMap / addEventListener`** · [L325](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L325)<br>
  `addEventListener() → void`<br>
  Compute the value or action for `addEventListener` with `dot.remove()`.

<a id="file-dashboard-app-js-s28"></a>

- **`drawRun`** · [L341](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L341)<br>
  `drawRun() → void`<br>
  Render the current login burst, request timeline and distribution across pods.

<a id="file-dashboard-app-js-s29"></a>

- **`drawRun / map`** · [L352](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L352)<br>
  `map(r: RunRow) → Completion | null`<br>
  Map each input item to its display or data representation with `r.client`.

<a id="file-dashboard-app-js-s30"></a>

- **`drawRun / filter`** · [L353](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L353)<br>
  `filter(c: Completion) → boolean`<br>
  Keep items satisfying the predicate with `c.status >= 200 && c.status < 300`.

<a id="file-dashboard-app-js-s31"></a>

- **`drawRun / filter`** · [L354](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L354)<br>
  `filter(c: Completion) → boolean`<br>
  Keep items satisfying the predicate with `c.timeout`.

<a id="file-dashboard-app-js-s32"></a>

- **`drawRun / map`** · [L377](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L377)<br>
  `map(x: Completion) → number`<br>
  Map each input item to its display or data representation with `x.start`.

<a id="file-dashboard-app-js-s33"></a>

- **`drawRun / map`** · [L378](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L378)<br>
  `map(x: Completion) → number`<br>
  Map each input item to its display or data representation with `x.end - t0`.

<a id="file-dashboard-app-js-s34"></a>

- **`drawRun / forEach`** · [L379](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L379)<br>
  `forEach(row: RunRow, i: number) → void`<br>
  Draw a timeline lane for the request with client duration, result and pod attribution.

<a id="file-dashboard-app-js-s35"></a>

- **`drawRun / filter`** · [L423](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L423)<br>
  `filter(r: RunRow) → string | null`<br>
  Keep items satisfying the predicate with `r.pod`.

<a id="file-dashboard-app-js-s36"></a>

- **`plot`** · [L438](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L438)<br>
  `plot(el: SVGSVGElement, lines: Array<{points: [number,number][], name: string}>, start: number, end: number, unit: string, step: number = 15, target: number | null = null) → boolean`<br>
  Draw one or more timestamp/value series, gaps and optional target into the supplied SVG. Report whether any series has points.

<a id="file-dashboard-app-js-s37"></a>

- **`plot / flatMap`** · [L443](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L443)<br>
  `flatMap(line: PlotLine) → number[]`<br>
  Flatten the mapped entries with `line.points.map((p) => p[1])`.

<a id="file-dashboard-app-js-s38"></a>

- **`flatMap / map`** · [L443](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L443)<br>
  `map(p: PlotPoint) → number`<br>
  Map each input item to its display or data representation with `p[1]`.

<a id="file-dashboard-app-js-s39"></a>

- **`plot / x`** · [L446](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L446)<br>
  `x(t: number) → number`<br>
  Project a sample timestamp to its horizontal chart position.

<a id="file-dashboard-app-js-s40"></a>

- **`plot / y`** · [L447](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L447)<br>
  `y(v: number) → number`<br>
  Scale a numeric sample to its vertical chart position.

<a id="file-dashboard-app-js-s41"></a>

- **`plot / forEach`** · [L469](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L469)<br>
  `forEach(l: PlotLine, i: number) → void`<br>
  Convert successive valid samples into an SVG path and split the path across missing samples.

<a id="file-dashboard-app-js-s42"></a>

- **`drawAppCpu`** · [L495](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L495)<br>
  `drawAppCpu() → void`<br>
  Draw recent application CPU utilization and the HPA target with the current HPA reading and threshold warning.

<a id="file-dashboard-app-js-s43"></a>

- **`drawAppCpu / map`** · [L505](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L505)<br>
  `map([t, v]: RangeSample) → PlotPoint`<br>
  Map each input item to its display or data representation with `[t, Number(v)]`.

<a id="file-dashboard-app-js-s44"></a>

- **`drawAppCpu / filter`** · [L506](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L506)<br>
  `filter([t, v]: PlotPoint) → boolean`<br>
  Keep items satisfying the predicate with `t >= end - 300 && t < end && Number.isFinite(v)`.

<a id="file-dashboard-app-js-s45"></a>

- **`drawAppCpu / sort`** · [L512](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L512)<br>
  `sort(a: PlotPoint, b: PlotPoint) → number`<br>
  Compare items for the display order with `a[0] - b[0]`.

<a id="file-dashboard-app-js-s46"></a>

- **`drawFlow`** · [L530](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L530)<br>
  `drawFlow() → void`<br>
  Render inbound and outbound application-pod traffic and the recent trend.

<a id="file-dashboard-app-js-s47"></a>

- **`drawFlow / map`** · [L533](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L533)<br>
  `map([key, name, id]: string[]) → { name: string; points: any; current: any; }`<br>
  Convert pod network rates to KiB/s, reject stale samples and update the adjacent numeric label.

<a id="file-dashboard-app-js-s48"></a>

- **`map / map`** · [L535](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L535)<br>
  `map([t, v]: RangeSample) → PlotPoint`<br>
  Map each input item to its display or data representation with `[t, Number(v) / 1024]`.

<a id="file-dashboard-app-js-s49"></a>

- **`map / filter`** · [L536](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L536)<br>
  `filter([t]: [any]) → boolean`<br>
  Keep items satisfying the predicate with `t >= end - 300`.

<a id="file-dashboard-app-js-s50"></a>

- **`drawFlow / every`** · [L543](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L543)<br>
  `every(l: TrafficLine) → boolean | undefined`<br>
  Check whether every item matches with `l.current`.

<a id="file-dashboard-app-js-s51"></a>

- **`filter`** · [L553](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L553)<br>
  `filter(e: unknown JSON entry) → boolean or falsy input`<br>
  Keep items satisfying the predicate with `e && typeof e.id === "string" && typeof e.pod === "string" && ["Created", "Deleted"].includes(e.action) && Number.isFinite(e.time)`.

<a id="file-dashboard-app-js-s52"></a>

- **`drawPodEvents`** · [L557](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L557)<br>
  `drawPodEvents(incoming: PodEvent[]) → void`<br>
  Merge new pod transitions with cached history, deduplicate them and update the activity list.

<a id="file-dashboard-app-js-s53"></a>

- **`drawPodEvents / map`** · [L558](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L558)<br>
  `map(e: PodEvent) → string`<br>
  Map each input item to its display or data representation with `e.id`.

<a id="file-dashboard-app-js-s54"></a>

- **`drawPodEvents / filter`** · [L559](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L559)<br>
  `filter(e: PodEvent) → boolean`<br>
  Keep items satisfying the predicate with `!known.has(e.id)`.

<a id="file-dashboard-app-js-s55"></a>

- **`drawPodEvents / sort`** · [L561](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L561)<br>
  `sort(a: PodEvent, b: PodEvent) → number`<br>
  Compare items for the display order with `a.time - b.time`.

<a id="file-dashboard-app-js-s56"></a>

- **`drawResourceStrip`** · [L583](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L583)<br>
  `drawResourceStrip() → void`<br>
  Refresh the compact resource indicators using the latest measurements and worker selection.

<a id="file-dashboard-app-js-s57"></a>

- **`drawResourceStrip / filter`** · [L593](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L593)<br>
  `filter(s: PrometheusSeries) → boolean`<br>
  Keep items satisfying the predicate with `!selection || s.metric.node === selection`.

<a id="file-dashboard-app-js-s58"></a>

- **`drawResourceStrip / sort`** · [L601](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L601)<br>
  `sort(a: [any, any], b: [any, any]) → number`<br>
  Compare items for the display order with `a[0] - b[0]`.

<a id="file-dashboard-app-js-s59"></a>

- **`drawCharts`** · [L620](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L620)<br>
  `drawCharts() → void`<br>
  Select the relevant metric series and redraw dashboard plots for the active audience and worker.

<a id="file-dashboard-app-js-s60"></a>

- **`drawCharts / flatMap`** · [L637](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L637)<br>
  `flatMap(key: string) → PlotLine[]`<br>
  Collect chart lines for each metric key and apply the worker filter.

<a id="file-dashboard-app-js-s61"></a>

- **`flatMap / filter`** · [L640](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L640)<br>
  `filter(l: PrometheusSeries) → boolean`<br>
  Keep items satisfying the predicate with `!selection || !l.metric.node || l.metric.node === selection`.

<a id="file-dashboard-app-js-s62"></a>

- **`flatMap / map`** · [L642](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L642)<br>
  `map(l: PrometheusSeries) → PlotLine`<br>
  Map each input item to its display or data representation with `({ name: [key, l.metric.node].filter(Boolean).join(" "), points: l.values.map(([t, v]) => [t, Number(v) / div]), })`.

<a id="file-dashboard-app-js-s63"></a>

- **`map / map`** · [L644](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L644)<br>
  `map([t, v]: RangeSample) → PlotPoint`<br>
  Map each input item to its display or data representation with `[t, Number(v) / div]`.

<a id="file-dashboard-app-js-s64"></a>

- **`drawCharts / map`** · [L649](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L649)<br>
  `map(l: PlotLine) → string`<br>
  Map each input item to its display or data representation with `{ const p = l.points.at(-1); return p && p[0] >= end - 30 && Number.isFinite(p[1]) ? p[1].toFixed(1) : "—"; }`.

<a id="file-dashboard-app-js-s65"></a>

- **`drawCharts / some`** · [L657](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L657)<br>
  `some(k: string) → boolean`<br>
  Check whether any item matches with `metrics.series[k] === null`.

<a id="file-dashboard-app-js-s66"></a>

- **`drawCharts / forEach`** · [L666](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L666)<br>
  `forEach(l: PlotLine, i: number) → void`<br>
  Apply the operation to each entry with `{ const item = document.createElement("span"); item.style.setProperty("--series", colors[i % colors.length]); item.textContent = l.name; legend.append(item); }`.

<a id="file-dashboard-app-js-s67"></a>

- **`drawHealth`** · [L677](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L677)<br>
  `drawHealth() → void`<br>
  Show recent health probes, timing and failures.

<a id="file-dashboard-app-js-s68"></a>

- **`drawHealth / map`** · [L693](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L693)<br>
  `map(p: Probe) → PlotPoint`<br>
  Map each input item to its display or data representation with `[p.time / 1000, p.ms]`.

<a id="file-dashboard-app-js-s69"></a>

- **`drawHealth / filter`** · [L699](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L699)<br>
  `filter(p: Probe) → boolean`<br>
  Keep items satisfying the predicate with `p.time / 1000 >= end - 900`.

<a id="file-dashboard-app-js-s70"></a>

- **`staleProbe`** · [L712](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L712)<br>
  `staleProbe() → void`<br>
  Refresh health display so a previously recent probe can age out.

<a id="file-dashboard-app-js-s71"></a>

- **`drawLoadTest`** · [L718](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L718)<br>
  `drawLoadTest() → void`<br>
  Display the test phase, elapsed scaling times and available controls.

<a id="file-dashboard-app-js-s72"></a>

- **`drawLoadTest / seconds`** · [L734](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L734)<br>
  `seconds(ms: number | null) → string`<br>
  Format milliseconds as seconds with one decimal place, or a dash when no observation exists.

<a id="file-dashboard-app-js-s73"></a>

- **`$("loadButton").onclick`** · [L747](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L747)<br>
  `$("loadButton").onclick() → Promise<void>`<br>
  Send the selected load-test command once per pending request. Display the returned error or updated test state.

<a id="file-dashboard-app-js-s74"></a>

- **`showSync`** · [L767](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L767)<br>
  `showSync() → void`<br>
  Refresh stream synchronization indicators, CPU information and load controls.

<a id="file-dashboard-app-js-s75"></a>

- **`selectView`** · [L783](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L783)<br>
  `selectView() → void`<br>
  Apply the current URL hash to the operator’s navigation tabs and visible panels.

<a id="file-dashboard-app-js-s76"></a>

- **`selectView / find`** · [L786](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L786)<br>
  `find(a: Element) → boolean`<br>
  Select the first matching item with `a.hash === location.hash`.

<a id="file-dashboard-app-js-s77"></a>

- **`addEventListener`** · [L793](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L793)<br>
  `addEventListener() → void`<br>
  Switch the visible view on hashchange and record the selected operator tab.

<a id="file-dashboard-app-js-s78"></a>

- **`$("overview").onclick`** · [L799](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L799)<br>
  `$("overview").onclick() → void`<br>
  Handle the interface event with `{ if (view) choose(""); }`.

<a id="file-dashboard-app-js-s79"></a>

- **`recordContact`** · [L803](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L803)<br>
  `recordContact() → void`<br>
  Mark the SSE feed live and reset its contact timeout.

<a id="file-dashboard-app-js-s80"></a>

- **`contactLost`** · [L810](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L810)<br>
  `contactLost() → void`<br>
  Mark the feed disconnected and update the synchronization display.

<a id="file-dashboard-app-js-s81"></a>

- **`feed.onmessage`** · [L816](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L816)<br>
  `feed.onmessage(e: MessageEvent<any>) → void`<br>
  Decode the SSE snapshot, update run and cluster state, and redraw views affected by the event.

<a id="file-dashboard-app-js-s82"></a>

- **`$("worker").onchange`** · [L837](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L837)<br>
  `$("worker").onchange(e: Event) → void`<br>
  Handle the interface event with `choose(e.target.value)`.

<a id="file-dashboard-app-js-s83"></a>

- **`fetchMetrics`** · [L838](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/app.js#L838)<br>
  `fetchMetrics() → Promise<void>`<br>
  Read the public or protected metrics endpoint and refresh the displayed range data.

<a id="file-dashboard-index-html"></a>

### `dashboard/index.html`

Dashboard DOM and panel IDs consumed by the dashboard browser scripts. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/index.html)

<a id="file-dashboard-logs-js"></a>

### `dashboard/logs.js`

Render persistent operation traces, filter and page through logs, and copy environment-specific demo commands. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js)

**Runtime data shapes.** An OperationLogRow holds a structured request event. Its steps contain stage names and durations. The query response supplies items, pod names, environment and a cursor for the next page.

**Symbols**<br>
[`el`](#file-dashboard-logs-js-s1) · [`duration`](#file-dashboard-logs-js-s2) · [`active`](#file-dashboard-logs-js-s3) · [`drawRows`](#file-dashboard-logs-js-s4) · [`drawRows / button.onclick`](#file-dashboard-logs-js-s5) · [`openTrace`](#file-dashboard-logs-js-s6) · [`openTrace / some`](#file-dashboard-logs-js-s7) · [`refresh`](#file-dashboard-logs-js-s8) · [`refresh / map`](#file-dashboard-logs-js-s9) · [`refresh / setTimeout`](#file-dashboard-logs-js-s10) · [`toggle`](#file-dashboard-logs-js-s11) · [`resetPage`](#file-dashboard-logs-js-s12) · [`el(id).oninput`](#file-dashboard-logs-js-s13) · [`el("newer").onclick`](#file-dashboard-logs-js-s14) · [`el("older").onclick`](#file-dashboard-logs-js-s15) · [`showPersistenceSteps`](#file-dashboard-logs-js-s16) · [`showPersistenceSteps / button.onclick`](#file-dashboard-logs-js-s17) · [`env.onchange`](#file-dashboard-logs-js-s18)

<a id="file-dashboard-logs-js-s1"></a>

- **`el`** · [L1](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L1)<br>
  `el(id: string) → HTMLElement | null`<br>
  Look up the log panel element by ID.

<a id="file-dashboard-logs-js-s2"></a>

- **`duration`** · [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L25)<br>
  `duration(us: number) → string`<br>
  Format a microsecond duration in milliseconds.

<a id="file-dashboard-logs-js-s3"></a>

- **`active`** · [L26](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L26)<br>
  `active() → boolean`<br>
  Test whether the logs tab is selected and its document is visible.

<a id="file-dashboard-logs-js-s4"></a>

- **`drawRows`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L27)<br>
  `drawRows() → void`<br>
  Build a selectable row for each operation on the current page.

<a id="file-dashboard-logs-js-s5"></a>

- **`drawRows / button.onclick`** · [L36](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L36)<br>
  `button.onclick() → void`<br>
  Handle the interface event with `{ activity("view_trace"); openTrace(r); }`.

<a id="file-dashboard-logs-js-s6"></a>

- **`openTrace`** · [L46](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L46)<br>
  `openTrace(t: OperationLogRow) → void`<br>
  Select one request and display its stages, metadata and timing.

<a id="file-dashboard-logs-js-s7"></a>

- **`openTrace / some`** · [L59](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L59)<br>
  `some(q: GeneratedQuestion) → boolean`<br>
  Check whether any item matches with `!s.ok`.

<a id="file-dashboard-logs-js-s8"></a>

- **`refresh`** · [L67](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L67)<br>
  `refresh(signal: AbortSignal) → Promise<void>`<br>
  Fetch one filtered page, update the cursor and pod list, and schedule the next refresh while active.

<a id="file-dashboard-logs-js-s9"></a>

- **`refresh / map`** · [L80](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L80)<br>
  `map(n: string) → HTMLOptionElement`<br>
  Map each input item to its display or data representation with `new Option(n,n)`.

<a id="file-dashboard-logs-js-s10"></a>

- **`refresh / setTimeout`** · [L91](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L91)<br>
  `setTimeout() → Promise<void>`<br>
  Run the scheduled update with `refresh(signal)`.

<a id="file-dashboard-logs-js-s11"></a>

- **`toggle`** · [L93](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L93)<br>
  `toggle() → void`<br>
  Start or cancel log polling when navigation or document visibility changes.

<a id="file-dashboard-logs-js-s12"></a>

- **`resetPage`** · [L103](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L103)<br>
  `resetPage() → void`<br>
  Clear the selected trace and refresh using the current cursor and filters.

<a id="file-dashboard-logs-js-s13"></a>

- **`el(id).oninput`** · [L108](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L108)<br>
  `el(id).oninput() → void`<br>
  Handle the interface event with `{ pages.length = 0; resetPage(); }`.

<a id="file-dashboard-logs-js-s14"></a>

- **`el("newer").onclick`** · [L112](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L112)<br>
  `el("newer").onclick() → void`<br>
  Handle the interface event with `{ pages.pop(); activity("view_logs"); resetPage(); }`.

<a id="file-dashboard-logs-js-s15"></a>

- **`el("older").onclick`** · [L113](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L113)<br>
  `el("older").onclick() → void`<br>
  Handle the interface event with `{ if (nextCursor) pages.push(nextCursor); activity("view_logs"); resetPage(); }`.

<a id="file-dashboard-logs-js-s16"></a>

- **`showPersistenceSteps`** · [L122](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L122)<br>
  `showPersistenceSteps() → void`<br>
  Build separate copy buttons for querying the saved answer and restarting PostgreSQL. Select Compose commands or an explicit Minikube/DOKS context.

<a id="file-dashboard-logs-js-s17"></a>

- **`showPersistenceSteps / button.onclick`** · [L156](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L156)<br>
  `button.onclick() → Promise<void>`<br>
  Copy this step’s command to the clipboard. Show copy status or select the text for manual copying.

<a id="file-dashboard-logs-js-s18"></a>

- **`env.onchange`** · [L175](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/logs.js#L175)<br>
  `env.onchange() → void`<br>
  Handle the interface event with `{ showPersistenceSteps(); activity("select_environment"); }`.

<a id="file-dashboard-style-css"></a>

### `dashboard/style.css`

Operator and viewer layout, chart styling, status colors and responsive rules. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/style.css)

<a id="file-frontend-gitignore"></a>

### `frontend/.gitignore`

Exclude local build products and development artifacts from frontend source control. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/.gitignore)

<a id="file-frontend-prettierignore"></a>

### `frontend/.prettierignore`

Select frontend files omitted from formatting. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/.prettierignore)

<a id="file-frontend-prettierrc"></a>

### `frontend/.prettierrc`

Set formatting options used on the learner frontend. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/.prettierrc)

<a id="file-frontend-components-json"></a>

### `frontend/components.json`

Configure the UI component generator, design system paths and aliases. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/components.json)

<a id="file-frontend-eslint-config-js"></a>

### `frontend/eslint.config.js`

Define frontend lint rules and file patterns. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/eslint.config.js)

<a id="file-frontend-index-html"></a>

### `frontend/index.html`

Browser document and Vite entry for the React learner application. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/index.html)

<a id="file-frontend-package-lock-json"></a>

### `frontend/package-lock.json`

Pin the resolved frontend dependency tree for repeatable installs. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/package-lock.json)

<a id="file-frontend-package-json"></a>

### `frontend/package.json`

Declare learner build, lint and development commands and their JavaScript dependencies. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/package.json)

<a id="file-frontend-src-app-tsx"></a>

### `frontend/src/App.tsx`

Session bootstrap, authentication, learner navigation, upload and generation screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx)

**Local type declarations**

- `type View = { name: "loading"; } | { name: "error"; error: ApiError; } | { name: "auth"; message?: string; } | { name: "app"; user: User; };` [L38](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L38)
- `type Verification = { verification: { email: string; resend_after_seconds: number; }; };` [L96](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L96)
- `type PaperActions = { onExpired: (what: string) => void; onChanged: (group?: string) => void; onOpen: (id: string) => void; };` [L427](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L427)
- `type UploadStatus = { kind: "saving"; } | { kind: "saved"; id: string; title: string; count: number; } | { kind: "uncertain"; } | { kind: "error"; error: ApiError; };` [L510](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L510)

**Symbols**<br>
[`ThemeButton`](#file-frontend-src-app-tsx-s1) · [`ThemeButton / onClick`](#file-frontend-src-app-tsx-s2) · [`App`](#file-frontend-src-app-tsx-s3) · [`App / boot`](#file-frontend-src-app-tsx-s4) · [`boot / then`](#file-frontend-src-app-tsx-s5) · [`App / useEffect`](#file-frontend-src-app-tsx-s6) · [`App / expired`](#file-frontend-src-app-tsx-s7) · [`App / logout`](#file-frontend-src-app-tsx-s8) · [`App / onClick`](#file-frontend-src-app-tsx-s9) · [`App / onDone`](#file-frontend-src-app-tsx-s10) · [`Auth`](#file-frontend-src-app-tsx-s11) · [`Auth / useEffect`](#file-frontend-src-app-tsx-s12) · [`useEffect / setTimeout`](#file-frontend-src-app-tsx-s13) · [`setTimeout / setCooldown`](#file-frontend-src-app-tsx-s14) · [`useEffect / cleanup`](#file-frontend-src-app-tsx-s15) · [`Auth / codeRequested`](#file-frontend-src-app-tsx-s16) · [`Auth / submit`](#file-frontend-src-app-tsx-s17) · [`Auth / resend`](#file-frontend-src-app-tsx-s18) · [`Auth / backToForm`](#file-frontend-src-app-tsx-s19) · [`Auth / onChange`](#file-frontend-src-app-tsx-s20) · [`Auth / onChange`](#file-frontend-src-app-tsx-s21) · [`Auth / onChange`](#file-frontend-src-app-tsx-s22) · [`Auth / onChange`](#file-frontend-src-app-tsx-s23) · [`Auth / onClick`](#file-frontend-src-app-tsx-s24) · [`Shell`](#file-frontend-src-app-tsx-s25) · [`Shell / useEffect`](#file-frontend-src-app-tsx-s26) · [`useEffect / enter`](#file-frontend-src-app-tsx-s27) · [`useEffect / cleanup`](#file-frontend-src-app-tsx-s28) · [`Shell / select`](#file-frontend-src-app-tsx-s29) · [`Shell / useEffect`](#file-frontend-src-app-tsx-s30) · [`useEffect / cleanup`](#file-frontend-src-app-tsx-s31) · [`Shell / loadList`](#file-frontend-src-app-tsx-s32) · [`loadList / then`](#file-frontend-src-app-tsx-s33) · [`Shell / useEffect`](#file-frontend-src-app-tsx-s34) · [`Shell / goHome`](#file-frontend-src-app-tsx-s35) · [`Shell / openUpload`](#file-frontend-src-app-tsx-s36) · [`Shell / useEffect`](#file-frontend-src-app-tsx-s37) · [`useEffect / refresh`](#file-frontend-src-app-tsx-s38) · [`useEffect / cleanup`](#file-frontend-src-app-tsx-s39) · [`Shell / onClick`](#file-frontend-src-app-tsx-s40) · [`Shell / onClick`](#file-frontend-src-app-tsx-s41) · [`Shell / expired`](#file-frontend-src-app-tsx-s42) · [`Shell / onClick`](#file-frontend-src-app-tsx-s43) · [`GeneratePaper`](#file-frontend-src-app-tsx-s44) · [`GeneratePaper / generate`](#file-frontend-src-app-tsx-s45) · [`GeneratePaper / onChange`](#file-frontend-src-app-tsx-s46) · [`GeneratePaper / onChange`](#file-frontend-src-app-tsx-s47) · [`GeneratePaper / map`](#file-frontend-src-app-tsx-s48) · [`map / onChange`](#file-frontend-src-app-tsx-s49) · [`onChange / filter`](#file-frontend-src-app-tsx-s50) · [`GeneratePaper / onClick`](#file-frontend-src-app-tsx-s51) · [`UploadPaper`](#file-frontend-src-app-tsx-s52) · [`UploadPaper / choose`](#file-frontend-src-app-tsx-s53) · [`UploadPaper / upload`](#file-frontend-src-app-tsx-s54) · [`UploadPaper / onDragOver`](#file-frontend-src-app-tsx-s55) · [`UploadPaper / onDragLeave`](#file-frontend-src-app-tsx-s56) · [`UploadPaper / onDrop`](#file-frontend-src-app-tsx-s57) · [`UploadPaper / onChange`](#file-frontend-src-app-tsx-s58) · [`UploadPaper / onClick`](#file-frontend-src-app-tsx-s59) · [`UploadPaper / onClick`](#file-frontend-src-app-tsx-s60)

<a id="file-frontend-src-app-tsx-s1"></a>

- **`ThemeButton`** · [L24](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L24)<br>
  `ThemeButton({ className, signedIn }: { className?: string; signedIn?: boolean; }) → React.JSX.Element`<br>
  Render the theme control and record the change for signed-in users.

<a id="file-frontend-src-app-tsx-s2"></a>

- **`ThemeButton / onClick`** · [L29](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L29)<br>
  `onClick() → void`<br>
  Handle the interface event with `{ setTheme(next) if (signedIn) void activity("change_theme") }`.

<a id="file-frontend-src-app-tsx-s3"></a>

- **`App`** · [L44](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L44)<br>
  `App() → React.JSX.Element`<br>
  Resolve the session at startup and switch between loading, authentication and the learner shell.

<a id="file-frontend-src-app-tsx-s4"></a>

- **`App / boot`** · [L47](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L47)<br>
  `boot() → Promise<void>`<br>
  Read /api/auth/me and select the authenticated shell, login form or connection error view.

<a id="file-frontend-src-app-tsx-s5"></a>

- **`boot / then`** · [L48](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L48)<br>
  `then(r: ApiResult<{ user: User; }>) → void`<br>
  Process the settled request result with `{ if (r.ok) setView({ name: "app", user: r.data.user }) else if (r.status === 401) setView({ name: "auth" }) else setView({ name: "error", error: r.error }) }`.

<a id="file-frontend-src-app-tsx-s6"></a>

- **`App / useEffect`** · [L54](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L54)<br>
  `useEffect() → void`<br>
  Run the initial session lookup when the component mounts.

<a id="file-frontend-src-app-tsx-s7"></a>

- **`App / expired`** · [L59](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L59)<br>
  `expired(what: string) → void`<br>
  Return the learner to authentication with an explanation of the interrupted operation.

<a id="file-frontend-src-app-tsx-s8"></a>

- **`App / logout`** · [L62](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L62)<br>
  `logout() → Promise<void>`<br>
  Flush outstanding study time, revoke the current session and update the active view.

<a id="file-frontend-src-app-tsx-s9"></a>

- **`App / onClick`** · [L80](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L80)<br>
  `onClick() → void`<br>
  Handle the interface event with `{ setView({ name: "loading" }) void boot() }`.

<a id="file-frontend-src-app-tsx-s10"></a>

- **`App / onDone`** · [L90](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L90)<br>
  `onDone(user: User) → void`<br>
  Handle the interface event with `setView({ name: "app", user })`.

<a id="file-frontend-src-app-tsx-s11"></a>

- **`Auth`** · [L98](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L98)<br>
  `Auth({ message, onDone }: { message?: string; onDone: (user: User) => void; }) → React.JSX.Element`<br>
  Render the login, registration and verification forms, including resend cooldown and errors.

<a id="file-frontend-src-app-tsx-s12"></a>

- **`Auth / useEffect`** · [L111](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L111)<br>
  `useEffect() → (() => void) | undefined`<br>
  Schedule the next countdown tick while the resend cooldown is positive.

<a id="file-frontend-src-app-tsx-s13"></a>

- **`useEffect / setTimeout`** · [L113](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L113)<br>
  `setTimeout() → void`<br>
  Run the scheduled update with `setCooldown((c) => c - 1)`.

<a id="file-frontend-src-app-tsx-s14"></a>

- **`setTimeout / setCooldown`** · [L113](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L113)<br>
  `setCooldown(c: number) → number`<br>
  Compute the value or action for `setCooldown` with `c - 1`.

<a id="file-frontend-src-app-tsx-s15"></a>

- **`useEffect / cleanup`** · [L114](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L114)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `clearTimeout(timer)`.

<a id="file-frontend-src-app-tsx-s16"></a>

- **`Auth / codeRequested`** · [L117](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L117)<br>
  `codeRequested(r: { data: Verification; }, resent: boolean) → void`<br>
  Switch to code entry, retain the destination email and initialize the server-provided cooldown.

<a id="file-frontend-src-app-tsx-s17"></a>

- **`Auth / submit`** · [L123](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L123)<br>
  `submit(e: React.FormEvent) → Promise<void>`<br>
  Dispatch the active login, registration or verification form. Present errors or pass the authenticated user to onDone.

<a id="file-frontend-src-app-tsx-s18"></a>

- **`Auth / resend`** · [L150](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L150)<br>
  `resend() → Promise<void>`<br>
  Request another verification email for the pending address and update the cooldown.

<a id="file-frontend-src-app-tsx-s19"></a>

- **`Auth / backToForm`** · [L161](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L161)<br>
  `backToForm() → void`<br>
  Clear pending verification state and return to editing the registration.

<a id="file-frontend-src-app-tsx-s20"></a>

- **`Auth / onChange`** · [L203](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L203)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setCode(e.target.value)`.

<a id="file-frontend-src-app-tsx-s21"></a>

- **`Auth / onChange`** · [L225](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L225)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setUsername(e.target.value)`.

<a id="file-frontend-src-app-tsx-s22"></a>

- **`Auth / onChange`** · [L245](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L245)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setEmail(e.target.value)`.

<a id="file-frontend-src-app-tsx-s23"></a>

- **`Auth / onChange`** · [L263](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L263)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setPassword(e.target.value)`.

<a id="file-frontend-src-app-tsx-s24"></a>

- **`Auth / onClick`** · [L298](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L298)<br>
  `onClick() → void`<br>
  Handle the interface event with `{ setIsLogin(!isLogin) setError(null) }`.

<a id="file-frontend-src-app-tsx-s25"></a>

- **`Shell`** · [L313](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L313)<br>
  `Shell(props: { user: User; onLogout: () => void; onExpired: (what: string) => void; }) → React.JSX.Element`<br>
  Manage dashboard navigation, library state, current paper and the operator entry for authorized users.

<a id="file-frontend-src-app-tsx-s26"></a>

- **`Shell / useEffect`** · [L320](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L320)<br>
  `useEffect() → () => void`<br>
  Check the DevOps entry URL and subscribe to later hash navigation.

<a id="file-frontend-src-app-tsx-s27"></a>

- **`useEffect / enter`** · [L321](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L321)<br>
  `enter() → void`<br>
  Resolve a pending DevOps navigation for the authenticated shell.

<a id="file-frontend-src-app-tsx-s28"></a>

- **`useEffect / cleanup`** · [L329](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L329)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `window.removeEventListener("hashchange", enter)`.

<a id="file-frontend-src-app-tsx-s29"></a>

- **`Shell / select`** · [L333](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L333)<br>
  `select(id: string | null) → void`<br>
  Choose the overview, library, upload, generator or a paper and create a group ID for its operation log.

<a id="file-frontend-src-app-tsx-s30"></a>

- **`Shell / useEffect`** · [L344](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L344)<br>
  `useEffect() → () => void`<br>
  Track whether the shell is mounted before applying asynchronous updates.

<a id="file-frontend-src-app-tsx-s31"></a>

- **`useEffect / cleanup`** · [L346](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L346)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `{ alive.current = false }`.

<a id="file-frontend-src-app-tsx-s32"></a>

- **`Shell / loadList`** · [L351](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L351)<br>
  `loadList(group?: string) → Promise<void>`<br>
  Fetch the owner’s library and apply the latest successful response. Handle expiry and stale requests.

<a id="file-frontend-src-app-tsx-s33"></a>

- **`loadList / then`** · [L353](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L353)<br>
  `then(r: ApiResult<Library>) → void`<br>
  Apply the newest library request, handle 401 or display a load failure. Ignore stale and unmounted responses.

<a id="file-frontend-src-app-tsx-s34"></a>

- **`Shell / useEffect`** · [L360](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L360)<br>
  `useEffect() → void`<br>
  Load the library when its loader changes.

<a id="file-frontend-src-app-tsx-s35"></a>

- **`Shell / goHome`** · [L363](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L363)<br>
  `goHome() → void`<br>
  Select the overview.

<a id="file-frontend-src-app-tsx-s36"></a>

- **`Shell / openUpload`** · [L364](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L364)<br>
  `openUpload() → void`<br>
  Select the upload form.

<a id="file-frontend-src-app-tsx-s37"></a>

- **`Shell / useEffect`** · [L365](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L365)<br>
  `useEffect() → (() => void) | undefined`<br>
  Refresh library data when the overview regains window focus.

<a id="file-frontend-src-app-tsx-s38"></a>

- **`useEffect / refresh`** · [L367](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L367)<br>
  `refresh() → undefined`<br>
  Request fresh library data for the overview.

<a id="file-frontend-src-app-tsx-s39"></a>

- **`useEffect / cleanup`** · [L369](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L369)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `window.removeEventListener("focus", refresh)`.

<a id="file-frontend-src-app-tsx-s40"></a>

- **`Shell / onClick`** · [L386](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L386)<br>
  `onClick() → void`<br>
  Handle the interface event with `select("generate")`.

<a id="file-frontend-src-app-tsx-s41"></a>

- **`Shell / onClick`** · [L389](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L389)<br>
  `onClick() → void`<br>
  Handle the interface event with `{setMobileLibrary(!mobileLibrary);void activity("open_library")}`.

<a id="file-frontend-src-app-tsx-s42"></a>

- **`Shell / expired`** · [L395](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L395)<br>
  `expired() → void`<br>
  Compute the value or action for `expired` with `onExpired("the library could not be updated")`.

<a id="file-frontend-src-app-tsx-s43"></a>

- **`Shell / onClick`** · [L419](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L419)<br>
  `onClick() → undefined`<br>
  Handle the interface event with `void loadList()`.

<a id="file-frontend-src-app-tsx-s44"></a>

- **`GeneratePaper`** · [L429](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L429)<br>
  `GeneratePaper({ onExpired, onChanged, onOpen }: PaperActions) → React.JSX.Element`<br>
  Render the AI generation form for topic, count and question types.

<a id="file-frontend-src-app-tsx-s45"></a>

- **`GeneratePaper / generate`** · [L438](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L438)<br>
  `generate(e: React.FormEvent) → Promise<void>`<br>
  Submit the requested generation parameters, handle validation or session errors, then refresh and open the new paper.

<a id="file-frontend-src-app-tsx-s46"></a>

- **`GeneratePaper / onChange`** · [L464](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L464)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setTopic(e.target.value)`.

<a id="file-frontend-src-app-tsx-s47"></a>

- **`GeneratePaper / onChange`** · [L469](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L469)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setCount(e.target.value)`.

<a id="file-frontend-src-app-tsx-s48"></a>

- **`GeneratePaper / map`** · [L473](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L473)<br>
  `map([type, label]: [string, string]) → React.JSX.Element`<br>
  Render one question-type selector and reflect whether its type is included in the generation request.

<a id="file-frontend-src-app-tsx-s49"></a>

- **`map / onChange`** · [L475](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L475)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `{ void activity("select_question_types") setTypes(e.target.checked ? [...types, type] : types.filter(t => t !== type)) }`.

<a id="file-frontend-src-app-tsx-s50"></a>

- **`onChange / filter`** · [L477](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L477)<br>
  `filter(t: string) → boolean`<br>
  Keep items satisfying the predicate with `t !== type`.

<a id="file-frontend-src-app-tsx-s51"></a>

- **`GeneratePaper / onClick`** · [L492](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L492)<br>
  `onClick() → void`<br>
  Handle the interface event with `onOpen(saved.id)`.

<a id="file-frontend-src-app-tsx-s52"></a>

- **`UploadPaper`** · [L516](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L516)<br>
  `UploadPaper(props: PaperActions) → React.JSX.Element`<br>
  Render file selection, drag-and-drop, upload feedback and paper navigation.

<a id="file-frontend-src-app-tsx-s53"></a>

- **`UploadPaper / choose`** · [L523](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L523)<br>
  `choose(f: File | undefined) → void`<br>
  Store the selected JSON file and reset upload feedback.

<a id="file-frontend-src-app-tsx-s54"></a>

- **`UploadPaper / upload`** · [L529](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L529)<br>
  `upload() → Promise<void>`<br>
  Read the selected file, post its JSON and pass the saved paper ID to the caller.

<a id="file-frontend-src-app-tsx-s55"></a>

- **`UploadPaper / onDragOver`** · [L566](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L566)<br>
  `onDragOver(e: React.DragEvent<HTMLLabelElement>) → void`<br>
  Handle the interface event with `{ e.preventDefault() setOver(true) }`.

<a id="file-frontend-src-app-tsx-s56"></a>

- **`UploadPaper / onDragLeave`** · [L570](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L570)<br>
  `onDragLeave() → void`<br>
  Handle the interface event with `setOver(false)`.

<a id="file-frontend-src-app-tsx-s57"></a>

- **`UploadPaper / onDrop`** · [L571](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L571)<br>
  `onDrop(e: React.DragEvent<HTMLLabelElement>) → void`<br>
  Handle the interface event with `{ e.preventDefault() setOver(false) choose(e.dataTransfer.files[0]) }`.

<a id="file-frontend-src-app-tsx-s58"></a>

- **`UploadPaper / onChange`** · [L582](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L582)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `choose(e.target.files?.[0])`.

<a id="file-frontend-src-app-tsx-s59"></a>

- **`UploadPaper / onClick`** · [L607](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L607)<br>
  `onClick() → void`<br>
  Handle the interface event with `onOpen(status.id)`.

<a id="file-frontend-src-app-tsx-s60"></a>

- **`UploadPaper / onClick`** · [L617](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/App.tsx#L617)<br>
  `onClick() → void`<br>
  Handle the interface event with `onChanged()`.

<a id="file-frontend-src-overview-tsx"></a>

### `frontend/src/Overview.tsx`

Learner home screen, recent practice and study-time summary. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Overview.tsx)

**Symbols**<br>
[`duration`](#file-frontend-src-overview-tsx-s1) · [`Overview`](#file-frontend-src-overview-tsx-s2) · [`Overview / find`](#file-frontend-src-overview-tsx-s3) · [`Overview / onClick`](#file-frontend-src-overview-tsx-s4) · [`Overview / map`](#file-frontend-src-overview-tsx-s5)

<a id="file-frontend-src-overview-tsx-s1"></a>

- **`duration`** · [L5](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Overview.tsx#L5)<br>
  `duration(seconds: number) → string`<br>
  Format recorded study seconds as a compact learner-facing duration.

<a id="file-frontend-src-overview-tsx-s2"></a>

- **`Overview`** · [L11](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Overview.tsx#L11)<br>
  `Overview({ library, open, upload }: { library: Library; open: (id: string) => void; upload: () => void; }) → React.JSX.Element`<br>
  Present study totals and the most recent paper with actions to resume practice or upload.

<a id="file-frontend-src-overview-tsx-s3"></a>

- **`Overview / find`** · [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Overview.tsx#L21)<br>
  `find(p: PaperSummary) → boolean`<br>
  Select the first matching item with `p.is_default`.

<a id="file-frontend-src-overview-tsx-s4"></a>

- **`Overview / onClick`** · [L37](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Overview.tsx#L37)<br>
  `onClick() → void`<br>
  Handle the interface event with `paper ? open(paper.id) : upload()`.

<a id="file-frontend-src-overview-tsx-s5"></a>

- **`Overview / map`** · [L42](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Overview.tsx#L42)<br>
  `map({ label, value, detail, Icon }: { label: string; value: string; detail: string; Icon: import("lucide-react").LucideIcon; } | { label: string; value: number; detail: string; Icon: import("lucide-react").LucideIcon; }) → React.JSX.Element`<br>
  Map each input item to its display or data representation for `Overview`.

<a id="file-frontend-src-paperlibrary-tsx"></a>

### `frontend/src/PaperLibrary.tsx`

Folder and paper browser, action menus and library mutation dialogs. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx)

**Local type declarations**

- `type Action = { kind: "create"; } | { kind: "rename" | "deleteFolder"; folder: FolderSummary; } | { kind: "move" | "deletePaper"; paper: PaperSummary; };` [L16](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L16)

**Symbols**<br>
[`Actions`](#file-frontend-src-paperlibrary-tsx-s1) · [`LibraryDialog`](#file-frontend-src-paperlibrary-tsx-s2) · [`LibraryDialog / useEffect`](#file-frontend-src-paperlibrary-tsx-s3) · [`useEffect / cleanup`](#file-frontend-src-paperlibrary-tsx-s4) · [`LibraryDialog / submit`](#file-frontend-src-paperlibrary-tsx-s5) · [`LibraryDialog / onCancel`](#file-frontend-src-paperlibrary-tsx-s6) · [`LibraryDialog / onSubmit`](#file-frontend-src-paperlibrary-tsx-s7) · [`LibraryDialog / onChange`](#file-frontend-src-paperlibrary-tsx-s8) · [`LibraryDialog / onChange`](#file-frontend-src-paperlibrary-tsx-s9) · [`LibraryDialog / map`](#file-frontend-src-paperlibrary-tsx-s10) · [`PaperLibrary`](#file-frontend-src-paperlibrary-tsx-s11) · [`PaperLibrary / edit`](#file-frontend-src-paperlibrary-tsx-s12) · [`PaperLibrary / paperRow`](#file-frontend-src-paperlibrary-tsx-s13) · [`paperRow / onClick`](#file-frontend-src-paperlibrary-tsx-s14) · [`paperRow / onSelect`](#file-frontend-src-paperlibrary-tsx-s15) · [`paperRow / onSelect`](#file-frontend-src-paperlibrary-tsx-s16) · [`PaperLibrary / onClick`](#file-frontend-src-paperlibrary-tsx-s17) · [`PaperLibrary / onClick`](#file-frontend-src-paperlibrary-tsx-s18) · [`PaperLibrary / map`](#file-frontend-src-paperlibrary-tsx-s19) · [`map / filter`](#file-frontend-src-paperlibrary-tsx-s20) · [`map / onClick`](#file-frontend-src-paperlibrary-tsx-s21) · [`onClick / filter`](#file-frontend-src-paperlibrary-tsx-s22) · [`map / onSelect`](#file-frontend-src-paperlibrary-tsx-s23) · [`map / onSelect`](#file-frontend-src-paperlibrary-tsx-s24) · [`PaperLibrary / filter`](#file-frontend-src-paperlibrary-tsx-s25) · [`PaperLibrary / close`](#file-frontend-src-paperlibrary-tsx-s26) · [`PaperLibrary / saved`](#file-frontend-src-paperlibrary-tsx-s27)

<a id="file-frontend-src-paperlibrary-tsx-s1"></a>

- **`Actions`** · [L31](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L31)<br>
  `Actions({ name, children }: { name: string; children: ReactNode; }) → React.JSX.Element`<br>
  Render a named dropdown menu for a paper or folder.

<a id="file-frontend-src-paperlibrary-tsx-s2"></a>

- **`LibraryDialog`** · [L56](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L56)<br>
  `LibraryDialog({ action, folders, close, saved, expired, reload, }: { action: Action; folders: FolderSummary[]; close: () => void; saved: (group: string) => void; expired: () => void; reload: (group?: string) => void; }) → React.JSX.Element`<br>
  Render the form or confirmation dialog for the selected library operation.

<a id="file-frontend-src-paperlibrary-tsx-s3"></a>

- **`LibraryDialog / useEffect`** · [L80](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L80)<br>
  `useEffect() → () => void`<br>
  Open the native modal and close it when the effect ends.

<a id="file-frontend-src-paperlibrary-tsx-s4"></a>

- **`useEffect / cleanup`** · [L83](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L83)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `element.close()`.

<a id="file-frontend-src-paperlibrary-tsx-s5"></a>

- **`LibraryDialog / submit`** · [L88](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L88)<br>
  `submit() → Promise<void>`<br>
  Translate the selected action into an authenticated folder or paper API request. Report errors or call saved.

<a id="file-frontend-src-paperlibrary-tsx-s6"></a>

- **`LibraryDialog / onCancel`** · [L128](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L128)<br>
  `onCancel(e: React.SyntheticEvent<HTMLDialogElement, Event>) → void`<br>
  Handle the interface event with `{ e.preventDefault() if (!pending) close() }`.

<a id="file-frontend-src-paperlibrary-tsx-s7"></a>

- **`LibraryDialog / onSubmit`** · [L135](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L135)<br>
  `onSubmit(e: React.SubmitEvent<HTMLFormElement>) → void`<br>
  Handle the interface event with `{ e.preventDefault() void submit() }`.

<a id="file-frontend-src-paperlibrary-tsx-s8"></a>

- **`LibraryDialog / onChange`** · [L152](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L152)<br>
  `onChange(e: React.ChangeEvent<HTMLInputElement, HTMLInputElement>) → void`<br>
  Handle the interface event with `setName(e.target.value)`.

<a id="file-frontend-src-paperlibrary-tsx-s9"></a>

- **`LibraryDialog / onChange`** · [L161](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L161)<br>
  `onChange(e: React.ChangeEvent<HTMLSelectElement, HTMLSelectElement>) → void`<br>
  Handle the interface event with `setDestination(e.target.value)`.

<a id="file-frontend-src-paperlibrary-tsx-s10"></a>

- **`LibraryDialog / map`** · [L165](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L165)<br>
  `map(f: FolderSummary) → React.JSX.Element`<br>
  Map each input item to its display or data representation with `( <option key={f.id} value={f.id}> {f.name} </option> )`.

<a id="file-frontend-src-paperlibrary-tsx-s11"></a>

- **`PaperLibrary`** · [L217](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L217)<br>
  `PaperLibrary({ library, failed, activeId, select, reload, expired, }: { library: Library | null; failed: boolean; activeId: string | null; select: (id: string | null) => void; reload: (group?: string) => void; expired: () => void; }) → React.JSX.Element`<br>
  Group papers by folder, render unfiled papers and route edits through the library dialog.

<a id="file-frontend-src-paperlibrary-tsx-s12"></a>

- **`PaperLibrary / edit`** · [L234](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L234)<br>
  `edit(next: Action | null) → void`<br>
  Record dialog open or close and update the active library action.

<a id="file-frontend-src-paperlibrary-tsx-s13"></a>

- **`PaperLibrary / paperRow`** · [L238](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L238)<br>
  `paperRow(p: PaperSummary) → React.JSX.Element`<br>
  Render one selectable paper and its move/delete actions.

<a id="file-frontend-src-paperlibrary-tsx-s14"></a>

- **`paperRow / onClick`** · [L246](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L246)<br>
  `onClick() → void`<br>
  Handle the interface event with `select(p.id)`.

<a id="file-frontend-src-paperlibrary-tsx-s15"></a>

- **`paperRow / onSelect`** · [L253](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L253)<br>
  `onSelect() → void`<br>
  Handle the interface event with `edit({ kind: "move", paper: p })`.

<a id="file-frontend-src-paperlibrary-tsx-s16"></a>

- **`paperRow / onSelect`** · [L259](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L259)<br>
  `onSelect() → void`<br>
  Handle the interface event with `edit({ kind: "deletePaper", paper: p })`.

<a id="file-frontend-src-paperlibrary-tsx-s17"></a>

- **`PaperLibrary / onClick`** · [L275](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L275)<br>
  `onClick() → void`<br>
  Handle the interface event with `edit({ kind: "create" })`.

<a id="file-frontend-src-paperlibrary-tsx-s18"></a>

- **`PaperLibrary / onClick`** · [L288](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L288)<br>
  `onClick() → void`<br>
  Handle the interface event with `reload()`.

<a id="file-frontend-src-paperlibrary-tsx-s19"></a>

- **`PaperLibrary / map`** · [L294](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L294)<br>
  `map(f: FolderSummary) → React.JSX.Element`<br>
  Render a folder header, actions and the paper rows for an expanded folder.

<a id="file-frontend-src-paperlibrary-tsx-s20"></a>

- **`map / filter`** · [L296](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L296)<br>
  `filter(p: PaperSummary) → boolean`<br>
  Keep items satisfying the predicate with `p.folder_id === f.id`.

<a id="file-frontend-src-paperlibrary-tsx-s21"></a>

- **`map / onClick`** · [L304](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L304)<br>
  `onClick() → void`<br>
  Handle the interface event with `{ void activity("toggle_folder") setClosed( expanded ? [...closed, f.id] : closed.filter((id) => id !== f.id) ) }`.

<a id="file-frontend-src-paperlibrary-tsx-s22"></a>

- **`onClick / filter`** · [L309](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L309)<br>
  `filter(id: string) → boolean`<br>
  Keep items satisfying the predicate with `id !== f.id`.

<a id="file-frontend-src-paperlibrary-tsx-s23"></a>

- **`map / onSelect`** · [L320](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L320)<br>
  `onSelect() → void`<br>
  Handle the interface event with `edit({ kind: "rename", folder: f })`.

<a id="file-frontend-src-paperlibrary-tsx-s24"></a>

- **`map / onSelect`** · [L326](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L326)<br>
  `onSelect() → void`<br>
  Handle the interface event with `edit({ kind: "deleteFolder", folder: f })`.

<a id="file-frontend-src-paperlibrary-tsx-s25"></a>

- **`PaperLibrary / filter`** · [L348](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L348)<br>
  `filter(p: PaperSummary) → boolean`<br>
  Keep items satisfying the predicate with `p.folder_id === null`.

<a id="file-frontend-src-paperlibrary-tsx-s26"></a>

- **`PaperLibrary / close`** · [L359](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L359)<br>
  `close() → void`<br>
  Compute the value or action for `close` with `edit(null)`.

<a id="file-frontend-src-paperlibrary-tsx-s27"></a>

- **`PaperLibrary / saved`** · [L360](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/PaperLibrary.tsx#L360)<br>
  `saved(group: string) → void`<br>
  Compute the value or action for `saved` with `{ if (action.kind === "deletePaper" && activeId === action.paper.id) select(null) setAction(null) reload(group) }`.

<a id="file-frontend-src-practice-tsx"></a>

### `frontend/src/Practice.tsx`

Question view, revision-aware write queue, current grade and explanation feedback. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx)

**Local type declarations**

- `type Warn = { kind: "error" | "warn"; message: string; };` [L18](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L18)
- `type ExplainState = { paperId: string; questionId: string; status: "loading" | "success" | "error"; message?: string; };` [L19](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L19)

**Symbols**<br>
[`Practice`](#file-frontend-src-practice-tsx-s1) · [`Practice / clearExplain`](#file-frontend-src-practice-tsx-s2) · [`Practice / useState`](#file-frontend-src-practice-tsx-s3) · [`Practice / send`](#file-frontend-src-practice-tsx-s4) · [`send / then`](#file-frontend-src-practice-tsx-s5) · [`then / setAttempt`](#file-frontend-src-practice-tsx-s6) · [`Practice / useEffect`](#file-frontend-src-practice-tsx-s7) · [`useEffect / then`](#file-frontend-src-practice-tsx-s8) · [`then / findIndex`](#file-frontend-src-practice-tsx-s9) · [`useEffect / cleanup`](#file-frontend-src-practice-tsx-s10) · [`Practice / onClick`](#file-frontend-src-practice-tsx-s11) · [`Practice / go`](#file-frontend-src-practice-tsx-s12) · [`Practice / submit`](#file-frontend-src-practice-tsx-s13) · [`submit / setDrafts`](#file-frontend-src-practice-tsx-s14) · [`submit / setPaper`](#file-frontend-src-practice-tsx-s15) · [`setPaper / map`](#file-frontend-src-practice-tsx-s16) · [`Practice / explainSaved`](#file-frontend-src-practice-tsx-s17) · [`Practice / finish`](#file-frontend-src-practice-tsx-s18) · [`finish / setPaper`](#file-frontend-src-practice-tsx-s19) · [`Practice / map`](#file-frontend-src-practice-tsx-s20) · [`map / onClick`](#file-frontend-src-practice-tsx-s21) · [`Practice / onClick`](#file-frontend-src-practice-tsx-s22) · [`Practice / map`](#file-frontend-src-practice-tsx-s23) · [`map / onClick`](#file-frontend-src-practice-tsx-s24) · [`Practice / onDraft`](#file-frontend-src-practice-tsx-s25) · [`onDraft / setDrafts`](#file-frontend-src-practice-tsx-s26) · [`Practice / onEmpty`](#file-frontend-src-practice-tsx-s27) · [`Practice / onSubmit`](#file-frontend-src-practice-tsx-s28) · [`Practice / onExplain`](#file-frontend-src-practice-tsx-s29) · [`Practice / onClick`](#file-frontend-src-practice-tsx-s30) · [`Practice / onClick`](#file-frontend-src-practice-tsx-s31) · [`TextAnswer`](#file-frontend-src-practice-tsx-s32) · [`TextAnswer / submit`](#file-frontend-src-practice-tsx-s33) · [`TextAnswer / onChange`](#file-frontend-src-practice-tsx-s34) · [`TextAnswer / onKeyDown`](#file-frontend-src-practice-tsx-s35) · [`Feedback`](#file-frontend-src-practice-tsx-s36) · [`Feedback / map`](#file-frontend-src-practice-tsx-s37)

<a id="file-frontend-src-practice-tsx-s1"></a>

- **`Practice`** · [L26](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L26)<br>
  `Practice(props: { paperId: string; group: React.RefObject<string | undefined>; onExpired: (what: string) => void; onChanged: (group?: string) => void; onHome: () => void; }) → React.JSX.Element`<br>
  Load the owned paper, restore progress and connect grading, navigation, study time and explanations.

<a id="file-frontend-src-practice-tsx-s2"></a>

- **`Practice / clearExplain`** · [L46](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L46)<br>
  `clearExplain() → void`<br>
  Invalidate pending explanation responses and remove the displayed result.

<a id="file-frontend-src-practice-tsx-s3"></a>

- **`Practice / useState`** · [L51](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L51)<br>
  `useState() → Map<string, string>`<br>
  Compute the value or action for `useState` with `new Map<string, string>()`.

<a id="file-frontend-src-practice-tsx-s4"></a>

- **`Practice / send`** · [L58](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L58)<br>
  `send<T>(method: "PUT" | "POST", path: string, body?: object, action?: string) → Promise<ApiResult<T & { revision?: number; }> | undefined>`<br>
  Queue a progress request against the current revision. Refresh on a stale or uncertain result and reject superseded views.

<a id="file-frontend-src-practice-tsx-s5"></a>

- **`send / then`** · [L60](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L60)<br>
  `then() → Promise<ApiResult<T & { revision?: number; }> | undefined>`<br>
  Serialize the next write with the captured revision. Advance it on success and reload the paper after a conflict or uncertain write.

<a id="file-frontend-src-practice-tsx-s6"></a>

- **`then / setAttempt`** · [L77](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L77)<br>
  `setAttempt(n: number) → number`<br>
  Compute the value or action for `setAttempt` with `n + 1`.

<a id="file-frontend-src-practice-tsx-s7"></a>

- **`Practice / useEffect`** · [L87](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L87)<br>
  `useEffect() → () => void`<br>
  Load the selected paper, restore its saved position and derive the server clock offset for study time.

<a id="file-frontend-src-practice-tsx-s8"></a>

- **`useEffect / then`** · [L89](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L89)<br>
  `then(r: ApiResult<Paper>) → void`<br>
  Restore the server-selected question, initialize revision tracking and compute the clock offset from the HTTP Date header.

<a id="file-frontend-src-practice-tsx-s9"></a>

- **`then / findIndex`** · [L97](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L97)<br>
  `findIndex(q: Question) → boolean`<br>
  Find the matching item’s position with `q.id === r.data.current_question_id`.

<a id="file-frontend-src-practice-tsx-s10"></a>

- **`useEffect / cleanup`** · [L108](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L108)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `{ cancelled = true progress.current = null // Also discard a pending explanation when switching papers/unmounting. explainRequestId.current += 1 }`.

<a id="file-frontend-src-practice-tsx-s11"></a>

- **`Practice / onClick`** · [L124](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L124)<br>
  `onClick() → void`<br>
  Handle the interface event with `{ setLoadError(null) setAttempt(attempt + 1) }`.

<a id="file-frontend-src-practice-tsx-s12"></a>

- **`Practice / go`** · [L144](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L144)<br>
  `go(i: number) → Promise<void>`<br>
  Navigate to a valid question and persist its position using the revision-aware write queue. Discard responses that belong to an older navigation target.

<a id="file-frontend-src-practice-tsx-s13"></a>

- **`Practice / submit`** · [L164](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L164)<br>
  `submit(q: Question, payload: { option_id: string; } | { text: string; }) → Promise<void>`<br>
  Send a choice or text answer, then update feedback, statistics and drafts from the server result.

<a id="file-frontend-src-practice-tsx-s14"></a>

- **`submit / setDrafts`** · [L174](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L174)<br>
  `setDrafts(previous: Map<string, string>) → Map<string, string>`<br>
  Compute the value or action for `setDrafts` with `{ if (!previous.has(q.id)) return previous const next = new Map(previous) next.delete(q.id) return next }`.

<a id="file-frontend-src-practice-tsx-s15"></a>

- **`submit / setPaper`** · [L180](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L180)<br>
  `setPaper(p: Paper | null) → { stats: Stats; questions: Question[]; title: string; description: string | null; revision: number; current_question_id: string | null; } | null`<br>
  Compute the value or action for `setPaper` with `p && { ...p, stats, questions: p.questions.map((x) => (x.id === q.id ? { ...x, answer } : x)) }`.

<a id="file-frontend-src-practice-tsx-s16"></a>

- **`setPaper / map`** · [L180](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L180)<br>
  `map(x: Question) → Question`<br>
  Map each input item to its display or data representation with `(x.id === q.id ? { ...x, answer } : x)`.

<a id="file-frontend-src-practice-tsx-s17"></a>

- **`Practice / explainSaved`** · [L190](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L190)<br>
  `explainSaved(q: Question) → Promise<void>`<br>
  Request an explanation for the stored answer and display it only if that request is still current.

<a id="file-frontend-src-practice-tsx-s18"></a>

- **`Practice / finish`** · [L206](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L206)<br>
  `finish() → Promise<void>`<br>
  Request current end-of-paper statistics and switch to the result view after success.

<a id="file-frontend-src-practice-tsx-s19"></a>

- **`finish / setPaper`** · [L213](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L213)<br>
  `setPaper(p: Paper | null) → { stats: Stats; title: string; description: string | null; revision: number; current_question_id: string | null; questions: Question[]; } | null`<br>
  Compute the value or action for `setPaper` with `p && { ...p, stats }`.

<a id="file-frontend-src-practice-tsx-s20"></a>

- **`Practice / map`** · [L228](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L228)<br>
  `map(x: Question, i: number) → React.JSX.Element`<br>
  Render a navigation button showing the saved grade and current-question selection.

<a id="file-frontend-src-practice-tsx-s21"></a>

- **`map / onClick`** · [L236](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L236)<br>
  `onClick() → Promise<void>`<br>
  Handle the interface event with `go(i)`.

<a id="file-frontend-src-practice-tsx-s22"></a>

- **`Practice / onClick`** · [L260](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L260)<br>
  `onClick() → void`<br>
  Handle the interface event with `{setFinished(false);void activity("review_answers")}`.

<a id="file-frontend-src-practice-tsx-s23"></a>

- **`Practice / map`** · [L277](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L277)<br>
  `map(o: { id: string; text: string; }, i: number) → React.JSX.Element`<br>
  Render a choice button with its letter, option text and saved grade styling.

<a id="file-frontend-src-practice-tsx-s24"></a>

- **`map / onClick`** · [L289](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L289)<br>
  `onClick() → Promise<void>`<br>
  Handle the interface event with `submit(q, { option_id: o.id })`.

<a id="file-frontend-src-practice-tsx-s25"></a>

- **`Practice / onDraft`** · [L305](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L305)<br>
  `onDraft(text: string) → void`<br>
  Handle the interface event with `{ clearExplain() setDrafts((previous) => new Map(previous).set(q.id, text)) }`.

<a id="file-frontend-src-practice-tsx-s26"></a>

- **`onDraft / setDrafts`** · [L307](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L307)<br>
  `setDrafts(previous: Map<string, string>) → Map<string, string>`<br>
  Compute the value or action for `setDrafts` with `new Map(previous).set(q.id, text)`.

<a id="file-frontend-src-practice-tsx-s27"></a>

- **`Practice / onEmpty`** · [L309](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L309)<br>
  `onEmpty() → void`<br>
  Handle the interface event with `setWarn({ kind: "warn", message: "Please enter an answer first." })`.

<a id="file-frontend-src-practice-tsx-s28"></a>

- **`Practice / onSubmit`** · [L310](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L310)<br>
  `onSubmit(text: string) → Promise<void>`<br>
  Handle the interface event with `submit(q, { text })`.

<a id="file-frontend-src-practice-tsx-s29"></a>

- **`Practice / onExplain`** · [L319](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L319)<br>
  `onExplain() → Promise<void>`<br>
  Handle the interface event with `explainSaved(q)`.

<a id="file-frontend-src-practice-tsx-s30"></a>

- **`Practice / onClick`** · [L324](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L324)<br>
  `onClick() → Promise<void>`<br>
  Handle the interface event with `go(targetIndex.current - 1)`.

<a id="file-frontend-src-practice-tsx-s31"></a>

- **`Practice / onClick`** · [L330](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L330)<br>
  `onClick() → Promise<void>`<br>
  Handle the interface event with `go(targetIndex.current + 1)`.

<a id="file-frontend-src-practice-tsx-s32"></a>

- **`TextAnswer`** · [L342](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L342)<br>
  `TextAnswer(props: { saved?: string; value: string; busy: boolean; onDraft: (text: string) => void; onEmpty: () => void; onSubmit: (text: string) => void; }) → React.JSX.Element`<br>
  Render the controlled free-text input and submit or report an empty draft.

<a id="file-frontend-src-practice-tsx-s33"></a>

- **`TextAnswer / submit`** · [L351](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L351)<br>
  `submit() → void`<br>
  Submit the original draft if its trimmed value contains text. Otherwise invoke the empty-answer callback.

<a id="file-frontend-src-practice-tsx-s34"></a>

- **`TextAnswer / onChange`** · [L362](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L362)<br>
  `onChange(e: React.ChangeEvent<HTMLTextAreaElement, HTMLTextAreaElement>) → void`<br>
  Handle the interface event with `onDraft(e.target.value)`.

<a id="file-frontend-src-practice-tsx-s35"></a>

- **`TextAnswer / onKeyDown`** · [L363](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L363)<br>
  `onKeyDown(e: React.KeyboardEvent<HTMLTextAreaElement>) → void`<br>
  Handle the interface event with `{ // isComposing: Enter that confirms an IME candidate (e.g. pinyin) must not submit. if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing) { e.preventDefault() submit() } }`.

<a id="file-frontend-src-practice-tsx-s36"></a>

- **`Feedback`** · [L382](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L382)<br>
  `Feedback({ q, a, busy, explain, onExplain, hasUnsavedChanges, }: { q: Question; a: Answer; busy: boolean; explain: ExplainState | null; onExplain: () => void; hasUnsavedChanges: boolean; }) → React.JSX.Element`<br>
  Render the stored grade, reference answer and explanation controls for the current question.

<a id="file-frontend-src-practice-tsx-s37"></a>

- **`Feedback / map`** · [L409](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/Practice.tsx#L409)<br>
  `map([label, text]: string[]) → React.JSX.Element`<br>
  Map each input item to its display or data representation for `Feedback`.

<a id="file-frontend-src-api-ts"></a>

### `frontend/src/api.ts`

Shared frontend API types, credentialed requests and activity correlation. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts)

**Local type declarations**

- `export type ApiError = { code: string; message: string; details?: string[]; };` [L1](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L1)
- `export type ApiResult<T> = { ok: true; status: number; data: T; serverDate: string | null; } | { ok: false; status: number; error: ApiError; uncertain: boolean; };` [L2](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L2)
- `export type User = { username: string; devops: boolean; };` [L6](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L6)
- `export type Stats = { total: number; answered: number; correct: number; incorrect: number; unanswered: number; };` [L7](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L7)
- `export type FolderSummary = { id: string; name: string; };` [L8](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L8)
- `export type Library = { folders: FolderSummary[]; papers: PaperSummary[]; study_seconds: number; };` [L9](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L9)
- `export type PaperSummary = { current_question_number: number; is_default: boolean; folder_id: string | null; id: string; title: string; uploaded_at: string; last_activity_at: string | null; stats: Stats; };` [L10](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L10)
- `export type Answer = { saved_answer: string; is_correct: boolean; correct_answer: string; explanation: string; };` [L20](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L20)
- `export type ExplainResponse = { explanation: string; };` [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L21)
- `export type Question = { id: string; kind: keyof typeof KIND_LABEL; prompt: string; options: { id: string; text: string; }[] | null; answer: Answer | null; };` [L23](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L23)
- `export type Paper = { title: string; description: string | null; revision: number; current_question_id: string | null; questions: Question[]; stats: Stats; };` [L30](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L30)
- `type PageAction = "open_overview" | "open_library" | "open_upload" | "open_generator" | "open_paper" | "open_devops" | "copy_compose" | "copy_minikube" | "copy_doks" | "select_environment" | "view_trace" | "view_logs" | "toggle_folder" | "review_answers" | "change_theme" | "select_question_types" | "select_upload_file" | "open_library_dialog" | "close_library_dialog";` [L43](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L43)

**Symbols**<br>
[`operationId`](#file-frontend-src-api-ts-s1) · [`operationId / from`](#file-frontend-src-api-ts-s2) · [`activity`](#file-frontend-src-api-ts-s3) · [`api`](#file-frontend-src-api-ts-s4)

<a id="file-frontend-src-api-ts-s1"></a>

- **`operationId`** · [L40](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L40)<br>
  `operationId() → string`<br>
  Return 16 cryptographically random bytes encoded as 32 hexadecimal characters for operation correlation.

<a id="file-frontend-src-api-ts-s2"></a>

- **`operationId / from`** · [L41](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L41)<br>
  `from(b: number) → string`<br>
  Compute the value or action for `from` with `b.toString(16).padStart(2,"0")`.

<a id="file-frontend-src-api-ts-s3"></a>

- **`activity`** · [L44](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L44)<br>
  `activity(action: PageAction, group?: string) → Promise<ApiResult<unknown>>`<br>
  POST the named interface action and optional group ID to the activity endpoint.

<a id="file-frontend-src-api-ts-s4"></a>

- **`api`** · [L47](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/api.ts#L47)<br>
  `api<T>(method: string, path: string, body?: unknown, group?: string) → Promise<ApiResult<T>>`<br>
  Send one same-origin request. Return a typed success or structured failure, including uncertainty for network and server failures.

<a id="file-frontend-src-components-notice-tsx"></a>

### `frontend/src/components/notice.tsx`

Reusable status and error notification with optional field-level details. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/notice.tsx)

**Symbols**<br>
[`Notice`](#file-frontend-src-components-notice-tsx-s1) · [`Notice / map`](#file-frontend-src-components-notice-tsx-s2)

<a id="file-frontend-src-components-notice-tsx-s1"></a>

- **`Notice`** · [L8](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/notice.tsx#L8)<br>
  `Notice(props: { kind: keyof typeof ICONS; message: string; details?: string[]; children?: ReactNode; }) → React.JSX.Element`<br>
  Render an accessible status or error notice, optional detail list and child controls.

<a id="file-frontend-src-components-notice-tsx-s2"></a>

- **`Notice / map`** · [L24](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/notice.tsx#L24)<br>
  `map(d: string, i: number) → React.JSX.Element`<br>
  Map each input item to its display or data representation with `( <li key={i}>{d}</li> )`.

<a id="file-frontend-src-components-theme-provider-tsx"></a>

### `frontend/src/components/theme-provider.tsx`

React context for system, light and dark themes. Synchronizes document, storage and shortcuts. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx)

**Local type declarations**

- `type Theme = "dark" | "light" | "system";` [L3](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L3)
- `type ResolvedTheme = "dark" | "light";` [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L4)
- `type ThemeProviderProps = { children: React.ReactNode; defaultTheme?: Theme; storageKey?: string; disableTransitionOnChange?: boolean; };` [L6](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L6)
- `type ThemeProviderState = { theme: Theme; setTheme: (theme: Theme) => void; };` [L13](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L13)

**Symbols**<br>
[`isTheme`](#file-frontend-src-components-theme-provider-tsx-s1) · [`getSystemTheme`](#file-frontend-src-components-theme-provider-tsx-s2) · [`disableTransitionsTemporarily`](#file-frontend-src-components-theme-provider-tsx-s3) · [`disableTransitionsTemporarily / cleanup`](#file-frontend-src-components-theme-provider-tsx-s4) · [`cleanup / requestAnimationFrame`](#file-frontend-src-components-theme-provider-tsx-s5) · [`requestAnimationFrame / requestAnimationFrame`](#file-frontend-src-components-theme-provider-tsx-s6) · [`isEditableTarget`](#file-frontend-src-components-theme-provider-tsx-s7) · [`ThemeProvider`](#file-frontend-src-components-theme-provider-tsx-s8) · [`ThemeProvider / useState`](#file-frontend-src-components-theme-provider-tsx-s9) · [`ThemeProvider / setTheme`](#file-frontend-src-components-theme-provider-tsx-s10) · [`ThemeProvider / applyTheme`](#file-frontend-src-components-theme-provider-tsx-s11) · [`ThemeProvider / useEffect`](#file-frontend-src-components-theme-provider-tsx-s12) · [`useEffect / handleChange`](#file-frontend-src-components-theme-provider-tsx-s13) · [`useEffect / cleanup`](#file-frontend-src-components-theme-provider-tsx-s14) · [`ThemeProvider / useEffect`](#file-frontend-src-components-theme-provider-tsx-s15) · [`useEffect / handleKeyDown`](#file-frontend-src-components-theme-provider-tsx-s16) · [`handleKeyDown / setThemeState`](#file-frontend-src-components-theme-provider-tsx-s17) · [`useEffect / cleanup`](#file-frontend-src-components-theme-provider-tsx-s18) · [`ThemeProvider / useEffect`](#file-frontend-src-components-theme-provider-tsx-s19) · [`useEffect / handleStorageChange`](#file-frontend-src-components-theme-provider-tsx-s20) · [`useEffect / cleanup`](#file-frontend-src-components-theme-provider-tsx-s21) · [`ThemeProvider / value`](#file-frontend-src-components-theme-provider-tsx-s22) · [`useTheme`](#file-frontend-src-components-theme-provider-tsx-s23)

<a id="file-frontend-src-components-theme-provider-tsx-s1"></a>

- **`isTheme`** · [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L25)<br>
  `isTheme(value: string | null) → value is Theme`<br>
  Narrow a stored value to a supported theme choice.

<a id="file-frontend-src-components-theme-provider-tsx-s2"></a>

- **`getSystemTheme`** · [L33](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L33)<br>
  `getSystemTheme() → ResolvedTheme`<br>
  Resolve the operating system’s current light/dark preference.

<a id="file-frontend-src-components-theme-provider-tsx-s3"></a>

- **`disableTransitionsTemporarily`** · [L41](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L41)<br>
  `disableTransitionsTemporarily() → () => void`<br>
  Suppress CSS transitions while applying the theme. Return the function that removes the temporary override.

<a id="file-frontend-src-components-theme-provider-tsx-s4"></a>

- **`disableTransitionsTemporarily / cleanup`** · [L50](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L50)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `{ window.getComputedStyle(document.body) requestAnimationFrame(() => { requestAnimationFrame(() => { style.remove() }) }) }`.

<a id="file-frontend-src-components-theme-provider-tsx-s5"></a>

- **`cleanup / requestAnimationFrame`** · [L52](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L52)<br>
  `requestAnimationFrame() → void`<br>
  Compute the value or action for `requestAnimationFrame` with `{ requestAnimationFrame(() => { style.remove() }) }`.

<a id="file-frontend-src-components-theme-provider-tsx-s6"></a>

- **`requestAnimationFrame / requestAnimationFrame`** · [L53](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L53)<br>
  `requestAnimationFrame() → void`<br>
  Compute the value or action for `requestAnimationFrame` with `{ style.remove() }`.

<a id="file-frontend-src-components-theme-provider-tsx-s7"></a>

- **`isEditableTarget`** · [L60](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L60)<br>
  `isEditableTarget(target: EventTarget | null) → boolean`<br>
  Identify input or editable elements where the keyboard shortcut should be ignored.

<a id="file-frontend-src-components-theme-provider-tsx-s8"></a>

- **`ThemeProvider`** · [L79](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L79)<br>
  `ThemeProvider({ children, defaultTheme = "system", storageKey = "theme", disableTransitionOnChange = true, ...props }: ThemeProviderProps) → React.JSX.Element`<br>
  Resolve and persist the selected theme, update the root element and provide theme state through React context.

<a id="file-frontend-src-components-theme-provider-tsx-s9"></a>

- **`ThemeProvider / useState`** · [L86](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L86)<br>
  `useState() → Theme`<br>
  Compute the value or action for `useState` with `{ const storedTheme = localStorage.getItem(storageKey) if (isTheme(storedTheme)) { return storedTheme } return defaultTheme }`.

<a id="file-frontend-src-components-theme-provider-tsx-s10"></a>

- **`ThemeProvider / setTheme`** · [L96](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L96)<br>
  `setTheme(nextTheme: Theme) → void`<br>
  Save the chosen theme to local storage and update the provider state.

<a id="file-frontend-src-components-theme-provider-tsx-s11"></a>

- **`ThemeProvider / applyTheme`** · [L104](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L104)<br>
  `applyTheme(nextTheme: Theme) → void`<br>
  Resolve the selected theme, apply its document class and color scheme, and restore transitions.

<a id="file-frontend-src-components-theme-provider-tsx-s12"></a>

- **`ThemeProvider / useEffect`** · [L122](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L122)<br>
  `useEffect() → (() => void) | undefined`<br>
  Apply the theme and monitor operating-system changes while system mode is active.

<a id="file-frontend-src-components-theme-provider-tsx-s13"></a>

- **`useEffect / handleChange`** · [L130](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L130)<br>
  `handleChange() → void`<br>
  Recompute the system-derived theme after a media query change.

<a id="file-frontend-src-components-theme-provider-tsx-s14"></a>

- **`useEffect / cleanup`** · [L136](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L136)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `{ mediaQuery.removeEventListener("change", handleChange) }`.

<a id="file-frontend-src-components-theme-provider-tsx-s15"></a>

- **`ThemeProvider / useEffect`** · [L141](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L141)<br>
  `useEffect() → () => void`<br>
  Install the keyboard shortcut and remove it at cleanup.

<a id="file-frontend-src-components-theme-provider-tsx-s16"></a>

- **`useEffect / handleKeyDown`** · [L142](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L142)<br>
  `handleKeyDown(event: KeyboardEvent) → void`<br>
  Handle the allowed theme shortcut outside editable fields and ignore repeat or modified events as configured.

<a id="file-frontend-src-components-theme-provider-tsx-s17"></a>

- **`handleKeyDown / setThemeState`** · [L159](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L159)<br>
  `setThemeState(currentTheme: Theme) → "light" | "dark"`<br>
  Resolve the current light/dark mode, select the opposite mode and persist the new preference.

<a id="file-frontend-src-components-theme-provider-tsx-s18"></a>

- **`useEffect / cleanup`** · [L176](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L176)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `{ window.removeEventListener("keydown", handleKeyDown) }`.

<a id="file-frontend-src-components-theme-provider-tsx-s19"></a>

- **`ThemeProvider / useEffect`** · [L181](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L181)<br>
  `useEffect() → () => void`<br>
  Listen for theme changes made by another tab.

<a id="file-frontend-src-components-theme-provider-tsx-s20"></a>

- **`useEffect / handleStorageChange`** · [L182](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L182)<br>
  `handleStorageChange(event: StorageEvent) → void`<br>
  Validate the changed storage key and value and update this tab’s theme.

<a id="file-frontend-src-components-theme-provider-tsx-s21"></a>

- **`useEffect / cleanup`** · [L201](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L201)<br>
  `cleanup() → void`<br>
  Release the resources installed by the enclosing effect with `{ window.removeEventListener("storage", handleStorageChange) }`.

<a id="file-frontend-src-components-theme-provider-tsx-s22"></a>

- **`ThemeProvider / value`** · [L207](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L207)<br>
  `value() → { theme: Theme; setTheme: (nextTheme: Theme) => void; }`<br>
  Compute the value or action for `value` with `({ theme, setTheme, })`.

<a id="file-frontend-src-components-theme-provider-tsx-s23"></a>

- **`useTheme`** · [L221](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/theme-provider.tsx#L221)<br>
  `useTheme() → ThemeProviderState`<br>
  Read the theme context and return the active theme and setter.

<a id="file-frontend-src-components-ui-alert-tsx"></a>

### `frontend/src/components/ui/alert.tsx`

Reusable React alert primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/alert.tsx)

**Symbols**<br>
[`Alert`](#file-frontend-src-components-ui-alert-tsx-s1) · [`AlertTitle`](#file-frontend-src-components-ui-alert-tsx-s2) · [`AlertDescription`](#file-frontend-src-components-ui-alert-tsx-s3)

<a id="file-frontend-src-components-ui-alert-tsx-s1"></a>

- **`Alert`** · [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/alert.tsx#L21)<br>
  `Alert({ className, variant, ...props }: React.ComponentProps<"div"> & VariantProps<typeof alertVariants>) → React.JSX.Element`<br>
  Render the alert element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-alert-tsx-s2"></a>

- **`AlertTitle`** · [L36](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/alert.tsx#L36)<br>
  `AlertTitle({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the alert title element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-alert-tsx-s3"></a>

- **`AlertDescription`** · [L49](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/alert.tsx#L49)<br>
  `AlertDescription({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the alert description element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-badge-tsx"></a>

### `frontend/src/components/ui/badge.tsx`

Reusable React badge primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/badge.tsx)

**Symbols**<br>
[`Badge`](#file-frontend-src-components-ui-badge-tsx-s1)

<a id="file-frontend-src-components-ui-badge-tsx-s1"></a>

- **`Badge`** · [L28](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/badge.tsx#L28)<br>
  `Badge({ className, variant = "default", asChild = false, ...props }: React.ComponentProps<"span"> & VariantProps<typeof badgeVariants> & { asChild?: boolean; }) → React.JSX.Element`<br>
  Render an inline badge or child slot with the supplied visual variant.

<a id="file-frontend-src-components-ui-button-tsx"></a>

### `frontend/src/components/ui/button.tsx`

Reusable React button primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/button.tsx)

**Symbols**<br>
[`Button`](#file-frontend-src-components-ui-button-tsx-s1)

<a id="file-frontend-src-components-ui-button-tsx-s1"></a>

- **`Button`** · [L40](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/button.tsx#L40)<br>
  `Button({ className, variant = "default", size = "default", asChild = false, ...props }: React.ComponentProps<"button"> & VariantProps<typeof buttonVariants> & { asChild?: boolean; }) → React.JSX.Element`<br>
  Render a native button or child slot with the selected variant, size and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx"></a>

### `frontend/src/components/ui/card.tsx`

Reusable React card primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx)

**Symbols**<br>
[`Card`](#file-frontend-src-components-ui-card-tsx-s1) · [`CardHeader`](#file-frontend-src-components-ui-card-tsx-s2) · [`CardTitle`](#file-frontend-src-components-ui-card-tsx-s3) · [`CardDescription`](#file-frontend-src-components-ui-card-tsx-s4) · [`CardAction`](#file-frontend-src-components-ui-card-tsx-s5) · [`CardContent`](#file-frontend-src-components-ui-card-tsx-s6) · [`CardFooter`](#file-frontend-src-components-ui-card-tsx-s7)

<a id="file-frontend-src-components-ui-card-tsx-s1"></a>

- **`Card`** · [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L4)<br>
  `Card({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx-s2"></a>

- **`CardHeader`** · [L17](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L17)<br>
  `CardHeader({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card header element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx-s3"></a>

- **`CardTitle`** · [L30](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L30)<br>
  `CardTitle({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card title element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx-s4"></a>

- **`CardDescription`** · [L40](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L40)<br>
  `CardDescription({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card description element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx-s5"></a>

- **`CardAction`** · [L50](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L50)<br>
  `CardAction({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card action element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx-s6"></a>

- **`CardContent`** · [L63](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L63)<br>
  `CardContent({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card content element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-card-tsx-s7"></a>

- **`CardFooter`** · [L73](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/card.tsx#L73)<br>
  `CardFooter({ className, ...props }: React.ComponentProps<"div">) → React.JSX.Element`<br>
  Render the card footer element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-input-tsx"></a>

### `frontend/src/components/ui/input.tsx`

Reusable React input primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/input.tsx)

**Symbols**<br>
[`Input`](#file-frontend-src-components-ui-input-tsx-s1)

<a id="file-frontend-src-components-ui-input-tsx-s1"></a>

- **`Input`** · [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/input.tsx#L4)<br>
  `Input({ className, type, ...props }: React.ComponentProps<"input">) → React.JSX.Element`<br>
  Render the input element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-components-ui-progress-tsx"></a>

### `frontend/src/components/ui/progress.tsx`

Reusable React progress primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/progress.tsx)

**Symbols**<br>
[`Progress`](#file-frontend-src-components-ui-progress-tsx-s1)

<a id="file-frontend-src-components-ui-progress-tsx-s1"></a>

- **`Progress`** · [L5](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/progress.tsx#L5)<br>
  `Progress({ className, value, ...props }: React.ComponentProps<typeof ProgressPrimitive.Root>) → React.JSX.Element`<br>
  Render the Radix progress track and translate its indicator according to the percentage value.

<a id="file-frontend-src-components-ui-textarea-tsx"></a>

### `frontend/src/components/ui/textarea.tsx`

Reusable React textarea primitives and their styling for learner screens. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/textarea.tsx)

**Symbols**<br>
[`Textarea`](#file-frontend-src-components-ui-textarea-tsx-s1)

<a id="file-frontend-src-components-ui-textarea-tsx-s1"></a>

- **`Textarea`** · [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/components/ui/textarea.tsx#L4)<br>
  `Textarea({ className, ...props }: React.ComponentProps<"textarea">) → React.JSX.Element`<br>
  Render the textarea element with its slot attributes, merged classes and forwarded props.

<a id="file-frontend-src-index-css"></a>

### `frontend/src/index.css`

Global design tokens, typography, theme values and base styles. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/index.css)

<a id="file-frontend-src-lib-utils-ts"></a>

### `frontend/src/lib/utils.ts`

Re-export the cn class-name utility from the cn dependency. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/lib/utils.ts)

<a id="file-frontend-src-main-tsx"></a>

### `frontend/src/main.tsx`

Mount the React application and theme provider into the HTML root. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/main.tsx)

<a id="file-frontend-src-usestudytime-ts"></a>

### `frontend/src/useStudyTime.ts`

Record visible, focused practice time and flush pending intervals on exit. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts)

**Symbols**<br>
[`flushStudyTime`](#file-frontend-src-usestudytime-ts-s1) · [`useStudyTime`](#file-frontend-src-usestudytime-ts-s2) · [`useStudyTime / useEffect`](#file-frontend-src-usestudytime-ts-s3) · [`useEffect / now`](#file-frontend-src-usestudytime-ts-s4) · [`useEffect / foreground`](#file-frontend-src-usestudytime-ts-s5) · [`useEffect / flush`](#file-frontend-src-usestudytime-ts-s6) · [`flush / then`](#file-frontend-src-usestudytime-ts-s7) · [`flush / then`](#file-frontend-src-usestudytime-ts-s8) · [`flush / finally`](#file-frontend-src-usestudytime-ts-s9) · [`useEffect / pause`](#file-frontend-src-usestudytime-ts-s10) · [`useEffect / interact`](#file-frontend-src-usestudytime-ts-s11) · [`useEffect / visibility`](#file-frontend-src-usestudytime-ts-s12) · [`useEffect / finish`](#file-frontend-src-usestudytime-ts-s13) · [`useEffect / setInterval`](#file-frontend-src-usestudytime-ts-s14) · [`useEffect / cleanup`](#file-frontend-src-usestudytime-ts-s15)

<a id="file-frontend-src-usestudytime-ts-s1"></a>

- **`flushStudyTime`** · [L5](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L5)<br>
  `flushStudyTime() → Promise<void>`<br>
  Finish and await the active view’s pending study-time reports when one exists.

<a id="file-frontend-src-usestudytime-ts-s2"></a>

- **`useStudyTime`** · [L9](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L9)<br>
  `useStudyTime(clockOffset: number | null, active: boolean, refreshLibrary: () => void) → void`<br>
  Track focused practice intervals, stop accounting during inactivity and flush reports on lifecycle events.

<a id="file-frontend-src-usestudytime-ts-s3"></a>

- **`useStudyTime / useEffect`** · [L10](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L10)<br>
  `useEffect() → (() => void) | undefined`<br>
  Register focus, visibility and input listeners plus a periodic reporter during an active practice view.

<a id="file-frontend-src-usestudytime-ts-s4"></a>

- **`useEffect / now`** · [L12](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L12)<br>
  `now() → number`<br>
  Convert the monotonic browser clock to estimated server epoch milliseconds.

<a id="file-frontend-src-usestudytime-ts-s5"></a>

- **`useEffect / foreground`** · [L13](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L13)<br>
  `foreground() → boolean`<br>
  Check that the document is visible and its window has focus.

<a id="file-frontend-src-usestudytime-ts-s6"></a>

- **`useEffect / flush`** · [L18](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L18)<br>
  `flush(at: number) → void`<br>
  Split eligible time into intervals of up to 15 seconds and POST them with keepalive. Cap idle accrual at two minutes.

<a id="file-frontend-src-usestudytime-ts-s7"></a>

- **`flush / then`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L27)<br>
  `then() → void`<br>
  Discard this completion and return without a value.

<a id="file-frontend-src-usestudytime-ts-s8"></a>

- **`flush / then`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L27)<br>
  `then() → void`<br>
  Discard this completion and return without a value.

<a id="file-frontend-src-usestudytime-ts-s9"></a>

- **`flush / finally`** · [L29](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L29)<br>
  `finally() → boolean`<br>
  Release the completed operation with `pending.delete(report)`.

<a id="file-frontend-src-usestudytime-ts-s10"></a>

- **`useEffect / pause`** · [L34](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L34)<br>
  `pause() → void`<br>
  Report elapsed eligible time and suspend active accounting.

<a id="file-frontend-src-usestudytime-ts-s11"></a>

- **`useEffect / interact`** · [L38](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L38)<br>
  `interact() → void`<br>
  Resume counting on foreground input and close any elapsed idle interval.

<a id="file-frontend-src-usestudytime-ts-s12"></a>

- **`useEffect / visibility`** · [L45](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L45)<br>
  `visibility() → void`<br>
  Resume or pause tracking according to document visibility and focus.

<a id="file-frontend-src-usestudytime-ts-s13"></a>

- **`useEffect / finish`** · [L49](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L49)<br>
  `finish() → Promise<void>`<br>
  Stop counting and wait for all in-flight reports.

<a id="file-frontend-src-usestudytime-ts-s14"></a>

- **`useEffect / setInterval`** · [L54](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L54)<br>
  `setInterval() → void`<br>
  Run the scheduled update with `foreground() ? flush(now()) : pause()`.

<a id="file-frontend-src-usestudytime-ts-s15"></a>

- **`useEffect / cleanup`** · [L62](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/src/useStudyTime.ts#L62)<br>
  `cleanup() → void`<br>
  Remove event listeners and the timer, unregister the shared flush function and refresh the library after the final report.

<a id="file-frontend-tsconfig-app-json"></a>

### `frontend/tsconfig.app.json`

Configure type checking for browser application code. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/tsconfig.app.json)

<a id="file-frontend-tsconfig-json"></a>

### `frontend/tsconfig.json`

Reference the app and tooling TypeScript projects. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/tsconfig.json)

<a id="file-frontend-tsconfig-node-json"></a>

### `frontend/tsconfig.node.json`

Configure TypeScript for Node-side build tooling. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/tsconfig.node.json)

<a id="file-frontend-vite-config-ts"></a>

### `frontend/vite.config.ts`

Register the React and Tailwind Vite plugins and map the @ import alias to frontend/src. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/frontend/vite.config.ts)

<a id="mod-infra"></a>

## Infra

Dashboard service, persistence schema, deployment, release tests, documentation and recorded evidence. [File index](#files)

<a id="file-dockerignore"></a>

### `.dockerignore`

Exclude files from the Docker image build context. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/.dockerignore)

<a id="file-github-workflows-grace-yml"></a>

### `.github/workflows/grace.yml`

GitHub Actions verification and dev release jobs. Tests run before the deploy job can publish or update DOKS. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/.github/workflows/grace.yml)

<a id="file-gitignore"></a>

### `.gitignore`

Repository-wide exclusions for build output, dependencies and local configuration. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/.gitignore)

<a id="file-dockerfile"></a>

### `Dockerfile`

Multi-stage container build for frontend assets and Rust binaries, assembled into the runtime image. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/Dockerfile)

**Symbols**<br>
[`build-cache main`](#file-dockerfile-s1)

<a id="file-dockerfile-s1"></a>

- **`build-cache main`** · [L4](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/Dockerfile#L4)<br>
  `fn main() -> ()`<br>
  Temporary Rust entry point created inside the builder stage. Cargo compiles dependencies before the real application source is copied.

<a id="file-readme-md"></a>

### `README.md`

Project overview, installation, architecture and operating instructions. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/README.md)

<a id="file-assets-gantt-chart-png"></a>

### `assets/gantt-chart.png`

Project schedule figure embedded in project documentation. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/assets/gantt-chart.png)

<a id="file-assets-grace-program-diagram-png"></a>

### `assets/grace-program-diagram.png`

System design figure used to explain Grace’s components. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/assets/grace-program-diagram.png)

<a id="file-assets-orchestration-decision-flow-png"></a>

### `assets/orchestration-decision-flow.png`

Orchestration decision diagram for the project documentation. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/assets/orchestration-decision-flow.png)

<a id="file-backend-cargo-lock"></a>

### `backend/Cargo.lock`

Resolved Rust dependency versions for the project build. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/Cargo.lock)

<a id="file-backend-cargo-toml"></a>

### `backend/Cargo.toml`

Rust package metadata, crates and build configuration. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/Cargo.toml)

<a id="file-backend-migrations-0001-init-sql"></a>

### `backend/migrations/0001_init.sql`

Create the initial learner, session, paper, question, answer and progress tables and UTC formatting helper. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0001_init.sql)

**Symbols**<br>
[`utc_iso`](#file-backend-migrations-0001-init-sql-s1)

<a id="file-backend-migrations-0001-init-sql-s1"></a>

- **`utc_iso`** · [L63](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0001_init.sql#L63)<br>
  `utc_iso(t TIMESTAMPTZ) RETURNS TEXT`<br>
  Format a PostgreSQL timestamp as UTC text for API responses.

<a id="file-backend-migrations-0002-free-usernames-sql"></a>

### `backend/migrations/0002_free_usernames.sql`

Relax the initial database username constraint. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0002_free_usernames.sql)

<a id="file-backend-migrations-0003-default-paper-sql"></a>

### `backend/migrations/0003_default_paper.sql`

Add the default-paper marker and enforce uniqueness per owner. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0003_default_paper.sql)

<a id="file-backend-migrations-0004-progress-revision-sql"></a>

### `backend/migrations/0004_progress_revision.sql`

Add a revision counter to paper progress for optimistic concurrency. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0004_progress_revision.sql)

<a id="file-backend-migrations-0005-paper-library-sql"></a>

### `backend/migrations/0005_paper_library.sql`

Add paper folders, ownership constraints and persistent starter-delivery slots. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0005_paper_library.sql)

<a id="file-backend-migrations-0006-study-time-sql"></a>

### `backend/migrations/0006_study_time.sql`

Create per-user daily interval storage for study-time accumulation. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0006_study_time.sql)

<a id="file-backend-migrations-0007-devops-sql"></a>

### `backend/migrations/0007_devops.sql`

Create operator membership and persistent operation logs with lookup indexes. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/migrations/0007_devops.sql)

<a id="file-backend-src-bin-dashboard-cluster-rs"></a>

### `backend/src/bin/dashboard/cluster.rs`

Kubernetes API and pod-log watchers that produce the live topology. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs)

**Local type declarations**

- `type Fault = Box<dyn Error + Send + Sync>;` [L12](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L12)
- `struct Kube { client: Client, }` [L15](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L15)
- `struct PodEvent { id: String, action: &'static str, pod: String, time: u64, }` [L94](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L94)

**Symbols**<br>
[`Kube::new`](#file-backend-src-bin-dashboard-cluster-rs-s1) · [`Kube::get`](#file-backend-src-bin-dashboard-cluster-rs-s2) · [`path`](#file-backend-src-bin-dashboard-cluster-rs-s3) · [`items`](#file-backend-src-bin-dashboard-cluster-rs-s4) · [`project`](#file-backend-src-bin-dashboard-cluster-rs-s5) · [`pod_transition`](#file-backend-src-bin-dashboard-cluster-rs-s6) · [`uid`](#file-backend-src-bin-dashboard-cluster-rs-s7) · [`lines`](#file-backend-src-bin-dashboard-cluster-rs-s8) · [`list_watch`](#file-backend-src-bin-dashboard-cluster-rs-s9) · [`project list item`](#file-backend-src-bin-dashboard-cluster-rs-s15) · [`publish initial list`](#file-backend-src-bin-dashboard-cluster-rs-s16) · [`consume watch event`](#file-backend-src-bin-dashboard-cluster-rs-s17) · [`apply resource change`](#file-backend-src-bin-dashboard-cluster-rs-s18) · [`observe`](#file-backend-src-bin-dashboard-cluster-rs-s10) · [`log_tail`](#file-backend-src-bin-dashboard-cluster-rs-s11) · [`consume pod log line`](#file-backend-src-bin-dashboard-cluster-rs-s19) · [`attribute request to pod`](#file-backend-src-bin-dashboard-cluster-rs-s20) · [`observe_logs`](#file-backend-src-bin-dashboard-cluster-rs-s12) · [`retain pod log task`](#file-backend-src-bin-dashboard-cluster-rs-s21) · [`start pod log follower`](#file-backend-src-bin-dashboard-cluster-rs-s22) · [`pod_history_tracks_identities_once_across_updates_and_replacements`](#file-backend-src-bin-dashboard-cluster-rs-s13) · [`service_edges_include_only_routable_pods`](#file-backend-src-bin-dashboard-cluster-rs-s14)

<a id="file-backend-src-bin-dashboard-cluster-rs-s1"></a>

- **`Kube::new`** · [L20](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L20)<br>
  `fn new() -> Result<Self, Fault>`<br>
  Build an in-cluster Kubernetes HTTP client using the service account configuration.

<a id="file-backend-src-bin-dashboard-cluster-rs-s2"></a>

- **`Kube::get`** · [L29](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L29)<br>
  `async fn get(&self, path: &str, query: &[(&str, &str)], timeout: u64) -> Result<Response, Fault>`<br>
  Issue an authenticated GET against the Kubernetes API with the supplied path and query options.

<a id="file-backend-src-bin-dashboard-cluster-rs-s3"></a>

- **`path`** · [L44](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L44)<br>
  `fn path(kind: &str) -> String`<br>
  Map a dashboard resource group to its cluster-wide or namespaced Kubernetes API path.

<a id="file-backend-src-bin-dashboard-cluster-rs-s4"></a>

- **`items`** · [L60](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L60)<br>
  `fn items(v: &Value) -> impl Iterator<Item = &Value>`<br>
  Iterate the elements when the supplied JSON value is an array. Other values produce an empty iterator.

<a id="file-backend-src-bin-dashboard-cluster-rs-s5"></a>

- **`project`** · [L63](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L63)<br>
  `fn project(kind: &str, v: &Value) -> Option<Value>`<br>
  Project supported Kubernetes objects into the compact JSON shape consumed by the dashboard. Skip unusable objects.

<a id="file-backend-src-bin-dashboard-cluster-rs-s6"></a>

- **`pod_transition`** · [L101](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L101)<br>
  `fn pod_transition(events: &mut VecDeque<PodEvent>, name: &str, old: Option<&Value>, new: Option<&Value>) -> ()`<br>
  Compare pod identities and update bounded creation and deletion history across snapshots or watch events.

<a id="file-backend-src-bin-dashboard-cluster-rs-s7"></a>

- **`uid`** · [L107](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L107)<br>
  `uid(v: &Value) -> Option<String>`<br>
  Extract an owned pod UID for lifecycle comparison.

<a id="file-backend-src-bin-dashboard-cluster-rs-s8"></a>

- **`lines`** · [L129](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L129)<br>
  `async fn lines(mut response: Response, mut visit: impl FnMut(&[u8]) -> Result<(), Fault>) -> Result<(), Fault>`<br>
  Split a streaming HTTP body into bounded lines and dispatch each line to the supplied callback.

<a id="file-backend-src-bin-dashboard-cluster-rs-s9"></a>

- **`list_watch`** · [L151](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L151)<br>
  `async fn list_watch(k: &Kube, s: &Store, kind: &str) -> Result<(), Fault>`<br>
  List one resource kind, publish its baseline and apply watch events from its resource version. Signal feed errors for retry.

<a id="file-backend-src-bin-dashboard-cluster-rs-s15"></a>

- **`project list item`** · [L158](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L158)<br>
  `(v: &Value) -> Option<(String, Value)>`<br>
  Extract the object name and projection. Skip list entries outside the dashboard’s supported objects.

<a id="file-backend-src-bin-dashboard-cluster-rs-s16"></a>

- **`publish initial list`** · [L165](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L165)<br>
  `(v: &mut View) -> ()`<br>
  Replace one resource group, reconcile initial pod lifecycle changes, mark the feed synchronized and reevaluate HPA state.

<a id="file-backend-src-bin-dashboard-cluster-rs-s17"></a>

- **`consume watch event`** · [L195](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L195)<br>
  `(line: &[u8]) -> Result<(), Fault>`<br>
  Decode a watch record, ignore bookmarks, propagate Kubernetes watch errors and apply resource changes.

<a id="file-backend-src-bin-dashboard-cluster-rs-s18"></a>

- **`apply resource change`** · [L206](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L206)<br>
  `(v: &mut View) -> bool`<br>
  Insert, update or remove one projected object. Return whether subscribers need a new snapshot.

<a id="file-backend-src-bin-dashboard-cluster-rs-s10"></a>

- **`observe`** · [L230](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L230)<br>
  `async fn observe(k: Kube, s: Store, kind: &'static str) -> ()`<br>
  Repeat list/watch for one kind. Track synchronization and reconnect after failure.

<a id="file-backend-src-bin-dashboard-cluster-rs-s11"></a>

- **`log_tail`** · [L239](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L239)<br>
  `async fn log_tail(k: Kube, s: Store, pod: String) -> ()`<br>
  Follow an app pod’s logs and correlate structured demo login records with dashboard requests.

<a id="file-backend-src-bin-dashboard-cluster-rs-s19"></a>

- **`consume pod log line`** · [L254](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L254)<br>
  `(line: &[u8]) -> Result<(), Fault>`<br>
  Read a structured login event and correlate it with the matching demo request.

<a id="file-backend-src-bin-dashboard-cluster-rs-s20"></a>

- **`attribute request to pod`** · [L261](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L261)<br>
  `(state: &mut View) -> bool`<br>
  Set pod name and server status on the matching request and report whether state changed.

<a id="file-backend-src-bin-dashboard-cluster-rs-s12"></a>

- **`observe_logs`** · [L283](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L283)<br>
  `async fn observe_logs(k: Kube, s: Store) -> ()`<br>
  Maintain pod log followers as the set of application pods changes.

<a id="file-backend-src-bin-dashboard-cluster-rs-s21"></a>

- **`retain pod log task`** · [L296](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L296)<br>
  `(pod: &String, task: &mut JoinHandle<()>) -> bool`<br>
  Keep running-pod followers. Abort followers for pods that have disappeared.

<a id="file-backend-src-bin-dashboard-cluster-rs-s22"></a>

- **`start pod log follower`** · [L307](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L307)<br>
  `() -> JoinHandle<()>`<br>
  Spawn a log-tail task for a newly discovered application pod.

<a id="file-backend-src-bin-dashboard-cluster-rs-s13"></a>

- **`pod_history_tracks_identities_once_across_updates_and_replacements`** · [L320](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L320)<br>
  `fn pod_history_tracks_identities_once_across_updates_and_replacements() -> ()`<br>
  Test pod history tracks identities once across updates and replacements.

<a id="file-backend-src-bin-dashboard-cluster-rs-s14"></a>

- **`service_edges_include_only_routable_pods`** · [L337](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/cluster.rs#L337)<br>
  `fn service_edges_include_only_routable_pods() -> ()`<br>
  Test service edges include only routable pods.

<a id="file-backend-src-bin-dashboard-load-test-rs"></a>

### `backend/src/bin/dashboard/load_test.rs`

State machine, authorization and pulse leases for the operator’s HPA demo. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs)

**Local type declarations**

- `enum Phase { Idle, Running, Reached, Stopped, TimedOut, Interrupted, }` [L8](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L8)
- `struct CpuWarning { time: u64, cpu: u64, target: u64, }` [L18](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L18)
- `struct Test { phase: Phase, deadline: u64, started: u64, initial: u64, cpu_warning: Option<CpuWarning>, first_desired: Option<u64>, first_scale_ms: Option<u64>, ready_ms: Option<u64>, }` [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L25)
- `enum Command { Start, Stop, }` [L137](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L137)

**Symbols**<br>
[`Test as Default::default`](#file-backend-src-bin-dashboard-load-test-rs-s1) · [`enabled`](#file-backend-src-bin-dashboard-load-test-rs-s2) · [`available`](#file-backend-src-bin-dashboard-load-test-rs-s3) · [`observed`](#file-backend-src-bin-dashboard-load-test-rs-s4) · [`above_target`](#file-backend-src-bin-dashboard-load-test-rs-s5) · [`finish`](#file-backend-src-bin-dashboard-load-test-rs-s6) · [`monitor`](#file-backend-src-bin-dashboard-load-test-rs-s7) · [`publish timer transition`](#file-backend-src-bin-dashboard-load-test-rs-s15) · [`lease`](#file-backend-src-bin-dashboard-load-test-rs-s8) · [`change`](#file-backend-src-bin-dashboard-load-test-rs-s9) · [`session_guard`](#file-backend-src-bin-dashboard-load-test-rs-s10) · [`operator_control`](#file-backend-src-bin-dashboard-load-test-rs-s11) · [`apply operator command`](#file-backend-src-bin-dashboard-load-test-rs-s16) · [`warning_is_observed_once_and_survives_the_scaling_decision`](#file-backend-src-bin-dashboard-load-test-rs-s12) · [`status`](#file-backend-src-bin-dashboard-load-test-rs-s13) · [`target_timeout_and_repeat_click`](#file-backend-src-bin-dashboard-load-test-rs-s14)

<a id="file-backend-src-bin-dashboard-load-test-rs-s1"></a>

- **`Test as Default::default`** · [L36](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L36)<br>
  `fn default() -> Self`<br>
  Initialize an idle run with empty warning, scale and readiness timestamps.

<a id="file-backend-src-bin-dashboard-load-test-rs-s2"></a>

- **`enabled`** · [L50](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L50)<br>
  `fn enabled() -> bool`<br>
  Read GRACE_HPA_DEMO and return true for the value 1.

<a id="file-backend-src-bin-dashboard-load-test-rs-s3"></a>

- **`available`** · [L54](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L54)<br>
  `fn available(view: &View) -> Option<u64>`<br>
  Read the application Deployment’s available replica count from the current snapshot.

<a id="file-backend-src-bin-dashboard-load-test-rs-s4"></a>

- **`observed`** · [L58](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L58)<br>
  `fn observed(view: &View) -> bool`<br>
  Check that Deployment and HPA feeds are synchronized and the five-replica demonstration has usable measurements.

<a id="file-backend-src-bin-dashboard-load-test-rs-s5"></a>

- **`above_target`** · [L70](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L70)<br>
  `fn above_target(hpa: Option<&serde_json::Value>, time: u64) -> Option<CpuWarning>`<br>
  Return the time, CPU and target for a valid CPU sample strictly above its positive target.

<a id="file-backend-src-bin-dashboard-load-test-rs-s6"></a>

- **`finish`** · [L77](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L77)<br>
  `fn finish(view: &mut View, time: u64) -> bool`<br>
  Update a running test. Record the first over-target sample and first desired-replica increase separately. End at five available replicas, timeout or lost observation.

<a id="file-backend-src-bin-dashboard-load-test-rs-s7"></a>

- **`monitor`** · [L116](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L116)<br>
  `async fn monitor(s: Store) -> ()`<br>
  Refresh load-test state once per second and notify subscribers when it changes.

<a id="file-backend-src-bin-dashboard-load-test-rs-s15"></a>

- **`publish timer transition`** · [L118](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L118)<br>
  `(v: &mut View) -> bool`<br>
  Reevaluate the load test at the current time and notify watchers only when a displayed field changes.

<a id="file-backend-src-bin-dashboard-load-test-rs-s8"></a>

- **`lease`** · [L122](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L122)<br>
  `async fn lease(State(s): State<Store>) -> StatusCode`<br>
  Return 204 while a pod may generate one load pulse. Return 200 when it should wait.

<a id="file-backend-src-bin-dashboard-load-test-rs-s9"></a>

- **`change`** · [L142](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L142)<br>
  `fn change(view: &mut View, cmd: Command, time: u64) -> StatusCode`<br>
  Apply Start or Stop to the shared run. An accepted start sets a three-minute deadline. A repeated start during a run is idempotent.

<a id="file-backend-src-bin-dashboard-load-test-rs-s10"></a>

- **`session_guard`** · [L174](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L174)<br>
  `async fn session_guard(req: axum::extract::Request, next: axum::middleware::Next) -> axum::response::Response`<br>
  Verify the internal request marker and ask the app to confirm operator access for the forwarded session before processing controls.

<a id="file-backend-src-bin-dashboard-load-test-rs-s11"></a>

- **`operator_control`** · [L211](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L211)<br>
  `async fn operator_control(State(s): State<Store>, Json(cmd): Json<Command>) -> StatusCode`<br>
  Apply a decoded command to shared state and return the resulting HTTP status.

<a id="file-backend-src-bin-dashboard-load-test-rs-s16"></a>

- **`apply operator command`** · [L213](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L213)<br>
  `(v: &mut View) -> ()`<br>
  Apply Start or Stop and capture the HTTP status for the control handler.

<a id="file-backend-src-bin-dashboard-load-test-rs-s12"></a>

- **`warning_is_observed_once_and_survives_the_scaling_decision`** · [L221](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L221)<br>
  `fn warning_is_observed_once_and_survives_the_scaling_decision() -> ()`<br>
  Test warning is observed once and survives the scaling decision.

<a id="file-backend-src-bin-dashboard-load-test-rs-s13"></a>

- **`status`** · [L229](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L229)<br>
  `status(cpu: integer, desired: integer) -> Value`<br>
  Build a synthetic HPA status for the warning transition test.

<a id="file-backend-src-bin-dashboard-load-test-rs-s14"></a>

- **`target_timeout_and_repeat_click`** · [L272](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/load_test.rs#L272)<br>
  `fn target_timeout_and_repeat_click() -> ()`<br>
  Test target timeout and repeat click.

<a id="file-backend-src-bin-dashboard-main-rs"></a>

### `backend/src/bin/dashboard/main.rs`

Dashboard binary. Owns the shared view, event ingestion, operator/public HTTP routes and SSE streams. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs)

**Local type declarations**

- `type Store = Arc<watch::Sender<View>>;` [L35](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L35)
- `struct View { resources: BTreeMap<String, BTreeMap<String, Value>>, synced: BTreeMap<String, bool>, updated: u64, run: Option<Run>, probes: VecDeque<Probe>, pod_events: VecDeque<cluster::PodEvent>, uptime_url: Option<String>, load_test: Option<load_test::Test>, }` [L38](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L38)
- `struct Run { started: u64, requests: Vec<Row>, }` [L49](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L49)
- `struct Row { id: String, client: Option<Completion>, pod: Option<String>, server_status: Option<u16>, }` [L54](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L54)
- `struct Completion { id: String, start: u64, end: u64, status: Option<u16>, timeout: bool, }` [L62](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L62)
- `struct Probe { time: u64, ms: u32, ok: bool, }` [L71](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L71)
- `enum Input { Run { ids: Vec<String>, started: u64 }, Result(Completion), Probe(Probe), }` [L78](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L78)

**Symbols**<br>
[`now`](#file-backend-src-bin-dashboard-main-rs-s1) · [`apply`](#file-backend-src-bin-dashboard-main-rs-s2) · [`ingest`](#file-backend-src-bin-dashboard-main-rs-s3) · [`publish demo input`](#file-backend-src-bin-dashboard-main-rs-s20) · [`snapshot`](#file-backend-src-bin-dashboard-main-rs-s4) · [`viewer_state`](#file-backend-src-bin-dashboard-main-rs-s5) · [`viewer_snapshot`](#file-backend-src-bin-dashboard-main-rs-s6) · [`ready`](#file-backend-src-bin-dashboard-main-rs-s7) · [`events`](#file-backend-src-bin-dashboard-main-rs-s8) · [`viewer_events`](#file-backend-src-bin-dashboard-main-rs-s9) · [`event_stream`](#file-backend-src-bin-dashboard-main-rs-s10) · [`next SSE snapshot`](#file-backend-src-bin-dashboard-main-rs-s21) · [`presentation_link`](#file-backend-src-bin-dashboard-main-rs-s11) · [`main`](#file-backend-src-bin-dashboard-main-rs-s12) · [`GET /app.js`](#file-backend-src-bin-dashboard-main-rs-s17) · [`GET /style.css`](#file-backend-src-bin-dashboard-main-rs-s18) · [`viewer GET /`](#file-backend-src-bin-dashboard-main-rs-s19) · [`public_snapshot_contains_only_cluster_activity`](#file-backend-src-bin-dashboard-main-rs-s13) · [`readiness_requires_all_cluster_feeds`](#file-backend-src-bin-dashboard-main-rs-s14) · [`duplicate_run_preserves_completion_and_old_results_are_rejected`](#file-backend-src-bin-dashboard-main-rs-s15) · [`run`](#file-backend-src-bin-dashboard-main-rs-s16)

<a id="file-backend-src-bin-dashboard-main-rs-s1"></a>

- **`now`** · [L84](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L84)<br>
  `fn now() -> u64`<br>
  Return the current Unix timestamp in milliseconds.

<a id="file-backend-src-bin-dashboard-main-rs-s2"></a>

- **`apply`** · [L91](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L91)<br>
  `fn apply(view: &mut View, input: Input) -> Result<(), StatusCode>`<br>
  Merge a demo packet into the current run or probe history. Reject stale or conflicting inputs as specified by its variant.

<a id="file-backend-src-bin-dashboard-main-rs-s3"></a>

- **`ingest`** · [L150](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L150)<br>
  `async fn ingest(State(store): State<Store>, headers: HeaderMap, Json(input): Json<Input>) -> StatusCode`<br>
  Accept a demo packet on the ingestion listener and publish the updated state to subscribers.

<a id="file-backend-src-bin-dashboard-main-rs-s20"></a>

- **`publish demo input`** · [L161](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L161)<br>
  `(view: &mut View) -> bool`<br>
  Consume the validated input once. Capture rejection status or mark the accepted view for publication.

<a id="file-backend-src-bin-dashboard-main-rs-s4"></a>

- **`snapshot`** · [L170](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L170)<br>
  `async fn snapshot(State(s): State<Store>) -> Json<Value>`<br>
  Serialize the complete operator dashboard state into JSON.

<a id="file-backend-src-bin-dashboard-main-rs-s5"></a>

- **`viewer_state`** · [L173](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L173)<br>
  `fn viewer_state(v: &View) -> Value`<br>
  Build the public view by selecting cluster information intended for presentation. Returns resources, synced, updated and pod_events.

<a id="file-backend-src-bin-dashboard-main-rs-s6"></a>

- **`viewer_snapshot`** · [L176](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L176)<br>
  `async fn viewer_snapshot(State(s): State<Store>) -> Json<Value>`<br>
  Return the filtered viewer state as JSON.

<a id="file-backend-src-bin-dashboard-main-rs-s7"></a>

- **`ready`** · [L179](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L179)<br>
  `async fn ready(State(s): State<Store>) -> StatusCode`<br>
  Check synchronization of the required resource feeds and return an HTTP readiness status.

<a id="file-backend-src-bin-dashboard-main-rs-s8"></a>

- **`events`** · [L190](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L190)<br>
  `async fn events(State(s): State<Store>) -> impl IntoResponse`<br>
  Open a server-sent event stream of operator snapshots.

<a id="file-backend-src-bin-dashboard-main-rs-s9"></a>

- **`viewer_events`** · [L193](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L193)<br>
  `async fn viewer_events(State(s): State<Store>) -> impl IntoResponse`<br>
  Open a server-sent event stream of public snapshots.

<a id="file-backend-src-bin-dashboard-main-rs-s10"></a>

- **`event_stream`** · [L196](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L196)<br>
  `fn event_stream(s: Store, viewer: bool) -> impl IntoResponse`<br>
  Subscribe to the current state and subsequent changes. Serialize either the public or operator representation as SSE.

<a id="file-backend-src-bin-dashboard-main-rs-s21"></a>

- **`next SSE snapshot`** · [L198](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L198)<br>
  `((rx, first): (watch::Receiver<View>, bool)) -> Future<Output = Option<(Result<Event, Infallible>, (watch::Receiver<View>, bool))>>`<br>
  Emit the initial snapshot immediately. Wait for state changes before subsequent events. End when the watch sender closes.

<a id="file-backend-src-bin-dashboard-main-rs-s11"></a>

- **`presentation_link`** · [L219](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L219)<br>
  `async fn presentation_link() -> Result<Html<String>, StatusCode>`<br>
  Build the presentation landing response using the configured entry address.

<a id="file-backend-src-bin-dashboard-main-rs-s12"></a>

- **`main`** · [L232](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L232)<br>
  `async fn main() -> ()`<br>
  Initialize dashboard state, Kubernetes watchers and optional load controls. Serve public, private and ingestion routes on their respective listeners.

<a id="file-backend-src-bin-dashboard-main-rs-s17"></a>

- **`GET /app.js`** · [L250](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L250)<br>
  `() -> Future<Output = ([(&str, &str); 1], &'static str)>`<br>
  Serve the embedded dashboard JavaScript with its MIME type.

<a id="file-backend-src-bin-dashboard-main-rs-s18"></a>

- **`GET /style.css`** · [L259](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L259)<br>
  `() -> Future<Output = ([(&str, &str); 1], &'static str)>`<br>
  Serve the embedded dashboard stylesheet with its MIME type.

<a id="file-backend-src-bin-dashboard-main-rs-s19"></a>

- **`viewer GET /`** · [L271](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L271)<br>
  `() -> Future<Output = Html<String>>`<br>
  Serve the embedded HTML with the public-viewer flag.

<a id="file-backend-src-bin-dashboard-main-rs-s13"></a>

- **`public_snapshot_contains_only_cluster_activity`** · [L319](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L319)<br>
  `fn public_snapshot_contains_only_cluster_activity() -> ()`<br>
  Test public snapshot contains only cluster activity.

<a id="file-backend-src-bin-dashboard-main-rs-s14"></a>

- **`readiness_requires_all_cluster_feeds`** · [L331](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L331)<br>
  `async fn readiness_requires_all_cluster_feeds() -> ()`<br>
  Test readiness requires all cluster feeds.

<a id="file-backend-src-bin-dashboard-main-rs-s15"></a>

- **`duplicate_run_preserves_completion_and_old_results_are_rejected`** · [L345](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L345)<br>
  `fn duplicate_run_preserves_completion_and_old_results_are_rejected() -> ()`<br>
  Test duplicate run preserves completion and old results are rejected.

<a id="file-backend-src-bin-dashboard-main-rs-s16"></a>

- **`run`** · [L348](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/main.rs#L348)<br>
  `run() -> Input`<br>
  Construct the duplicate run fixture used to check ingestion idempotence.

<a id="file-backend-src-bin-dashboard-metrics-rs"></a>

### `backend/src/bin/dashboard/metrics.rs`

Prometheus query definitions and range-query responses for the dashboard charts. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/metrics.rs)

**Local type declarations**

- `type ResultSet = Result<Json<Value>, StatusCode>;` [L68](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/metrics.rs#L68)

**Symbols**<br>
[`ranges`](#file-backend-src-bin-dashboard-metrics-rs-s1) · [`viewer_ranges`](#file-backend-src-bin-dashboard-metrics-rs-s2) · [`query`](#file-backend-src-bin-dashboard-metrics-rs-s3) · [`query one range`](#file-backend-src-bin-dashboard-metrics-rs-s4)

<a id="file-backend-src-bin-dashboard-metrics-rs-s1"></a>

- **`ranges`** · [L70](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/metrics.rs#L70)<br>
  `async fn ranges() -> ResultSet`<br>
  Query the full operator set of Prometheus time series.

<a id="file-backend-src-bin-dashboard-metrics-rs-s2"></a>

- **`viewer_ranges`** · [L74](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/metrics.rs#L74)<br>
  `async fn viewer_ranges() -> ResultSet`<br>
  Query the public subset of metric ranges for the presentation view.

<a id="file-backend-src-bin-dashboard-metrics-rs-s3"></a>

- **`query`** · [L88](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/metrics.rs#L88)<br>
  `async fn query(viewer: bool, end: u64) -> ResultSet`<br>
  Execute the selected Prometheus range queries and assemble timestamped chart data and per-query availability. Query the preceding 900 seconds with 15-second steps. Viewer mode selects CPU, memory, root filesystem, HPA CPU and inbound/outbound pod traffic.

<a id="file-backend-src-bin-dashboard-metrics-rs-s4"></a>

- **`query one range`** · [L102](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/backend/src/bin/dashboard/metrics.rs#L102)<br>
  `((key, query): &(&str, &str)) -> Future<Output = (&str, Option<Value>)>`<br>
  Issue one labeled Prometheus query. Return the metric key and its optional JSON result for the shared response.

<a id="file-compose-yaml"></a>

### `compose.yaml`

Local multi-container stack for the application and PostgreSQL with persistent storage and readiness checks. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/compose.yaml)

<a id="file-dashboard-readme-md"></a>

### `dashboard/README.md`

Dashboard deployment, data sources and demonstration procedures. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/README.md)

<a id="file-dashboard-evidence-readme-md"></a>

### `dashboard/evidence/README.md`

Guide to the recorded monitoring evidence and rehearsal artifacts. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/README.md)

<a id="file-dashboard-evidence-burst-in-flight-png"></a>

### `dashboard/evidence/burst-in-flight.png`

Recorded figure showing ten concurrent login requests while the burst is running. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/burst-in-flight.png)

<a id="file-dashboard-evidence-console-png"></a>

### `dashboard/evidence/console.png`

Recorded figure showing the operations console. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/console.png)

<a id="file-dashboard-evidence-dashboard-png"></a>

### `dashboard/evidence/dashboard.png`

Recorded figure showing the live cluster dashboard. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/dashboard.png)

<a id="file-dashboard-evidence-failure-json"></a>

### `dashboard/evidence/failure.json`

Captured data from a login run with an intentional failure. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/failure.json)

<a id="file-dashboard-evidence-hpa-button-json"></a>

### `dashboard/evidence/hpa-button.json`

Captured data from the dashboard-triggered scaling rehearsal. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/hpa-button.json)

<a id="file-dashboard-evidence-hpa-button-png"></a>

### `dashboard/evidence/hpa-button.png`

Recorded figure showing the dashboard-triggered scaling rehearsal. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/hpa-button.png)

<a id="file-dashboard-evidence-hpa-json"></a>

### `dashboard/evidence/hpa.json`

Captured data from desired and available replicas during autoscaling. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/hpa.json)

<a id="file-dashboard-evidence-login-json"></a>

### `dashboard/evidence/login.json`

Captured data from a login burst at baseline replica count. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/login.json)

<a id="file-dashboard-evidence-login-png"></a>

### `dashboard/evidence/login.png`

Recorded figure showing a login burst at baseline replica count. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/login.png)

<a id="file-dashboard-evidence-metrics-json"></a>

### `dashboard/evidence/metrics.json`

Captured data from Prometheus series availability and samples. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/metrics.json)

<a id="file-dashboard-evidence-pod-flow-jpg"></a>

### `dashboard/evidence/pod-flow.jpg`

Recorded figure showing request flow to application pods. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/pod-flow.jpg)

<a id="file-dashboard-evidence-practice-hpa-120-json"></a>

### `dashboard/evidence/practice-hpa-120.json`

Captured data from fixed and autoscaled practice arms at 120 scheduled journeys per second. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-hpa-120.json)

<a id="file-dashboard-evidence-practice-hpa-60-json"></a>

### `dashboard/evidence/practice-hpa-60.json`

Captured data from fixed and autoscaled practice arms at 60 scheduled journeys per second. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-hpa-60.json)

<a id="file-dashboard-evidence-practice-hpa-json"></a>

### `dashboard/evidence/practice-hpa.json`

Captured data from the baseline fixed-versus-autoscaled learner workflow experiment. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-hpa.json)

<a id="file-dashboard-evidence-practice-hpa-md"></a>

### `dashboard/evidence/practice-hpa.md`

Written interpretation of the baseline fixed-versus-autoscaled learner workflow experiment. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-hpa.md)

<a id="file-dashboard-evidence-practice-hpa-png"></a>

### `dashboard/evidence/practice-hpa.png`

Recorded figure showing the baseline fixed-versus-autoscaled learner workflow experiment. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-hpa.png)

<a id="file-dashboard-evidence-practice-pressure-md"></a>

### `dashboard/evidence/practice-pressure.md`

Written interpretation of practice throughput, latency and database pressure at higher offered load. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-pressure.md)

<a id="file-dashboard-evidence-practice-pressure-png"></a>

### `dashboard/evidence/practice-pressure.png`

Recorded figure showing practice throughput, latency and database pressure at higher offered load. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/practice-pressure.png)

<a id="file-dashboard-evidence-scaled-login-json"></a>

### `dashboard/evidence/scaled-login.json`

Captured data from login distribution after the app scaled. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/scaled-login.json)

<a id="file-dashboard-evidence-scaled-login-png"></a>

### `dashboard/evidence/scaled-login.png`

Recorded figure showing login distribution after the app scaled. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/dashboard/evidence/scaled-login.png)

<a id="file-k8s-base-app-yaml"></a>

### `k8s/base/app.yaml`

Application Deployment and Service with probes, resource requests and runtime configuration. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/base/app.yaml)

<a id="file-k8s-base-hpa-yaml"></a>

### `k8s/base/hpa.yaml`

HorizontalPodAutoscaler for application replicas driven by CPU utilization. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/base/hpa.yaml)

<a id="file-k8s-base-kustomization-yaml"></a>

### `k8s/base/kustomization.yaml`

Collect common resources and generate shared deployment configuration. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/base/kustomization.yaml)

<a id="file-k8s-base-namespace-yaml"></a>

### `k8s/base/namespace.yaml`

Define the grace namespace for separate lifecycle management. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/base/namespace.yaml)

<a id="file-k8s-base-postgres-yaml"></a>

### `k8s/base/postgres.yaml`

Application database Service and PostgreSQL StatefulSet with a persistent claim template. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/base/postgres.yaml)

<a id="file-k8s-doks-caddyfile"></a>

### `k8s/doks/Caddyfile`

Configure the cloud HTTP/TLS reverse proxy to forward traffic to the application. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/Caddyfile)

<a id="file-k8s-doks-readme-md"></a>

### `k8s/doks/README.md`

Cloud cluster setup, configuration and operating instructions. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/README.md)

<a id="file-k8s-doks-backup-sh"></a>

### `k8s/doks/backup.sh`

CronJob entry script. dump writes a PostgreSQL archive. upload verifies it in Spaces and applies retention. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh)

**Entry contract.** Entry modes are dump and upload. The archive and latest-filename marker pass between their containers through a shared volume.

**Symbols**<br>
[`file_size`](#file-k8s-doks-backup-sh-s1) · [`spaces_aws`](#file-k8s-doks-backup-sh-s2) · [`normalize_prefix`](#file-k8s-doks-backup-sh-s3) · [`run_dump`](#file-k8s-doks-backup-sh-s4) · [`cleanup_old_backups`](#file-k8s-doks-backup-sh-s5) · [`run_upload`](#file-k8s-doks-backup-sh-s6)

<a id="file-k8s-doks-backup-sh-s1"></a>

- **`file_size`** · [L17](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh#L17)<br>
  `file_size(path: string) -> stdout: byte count, exit status`<br>
  Read a file’s size and print decimal bytes without padding.

<a id="file-k8s-doks-backup-sh-s2"></a>

- **`spaces_aws`** · [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh#L21)<br>
  `spaces_aws(args: string...) -> AWS CLI stdout and exit status`<br>
  Run the AWS CLI against the configured Spaces endpoint.

<a id="file-k8s-doks-backup-sh-s3"></a>

- **`normalize_prefix`** · [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh#L25)<br>
  `normalize_prefix(prefix: string) -> stdout: normalized prefix`<br>
  Normalize the object-key prefix before listing or uploading.

<a id="file-k8s-doks-backup-sh-s4"></a>

- **`run_dump`** · [L34](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh#L34)<br>
  `run_dump() -> archive and latest-filename marker on disk, exit status`<br>
  Run pg_dump and check the archive before publishing the local marker for the uploader.

<a id="file-k8s-doks-backup-sh-s5"></a>

- **`cleanup_old_backups`** · [L69](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh#L69)<br>
  `cleanup_old_backups(prefix: string) -> object deletions and exit status`<br>
  List backup objects and remove eligible expired archives under the selected prefix.

<a id="file-k8s-doks-backup-sh-s6"></a>

- **`run_upload`** · [L110](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.sh#L110)<br>
  `run_upload() -> private backup object in Spaces, exit status`<br>
  Read the dump marker, upload the archive, verify its remote size and invoke retention cleanup.

<a id="file-k8s-doks-backup-yaml"></a>

### `k8s/doks/backup.yaml`

Schedule the cloud database backup and provide its containers, shared volume and secret references. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/backup.yaml)

<a id="file-k8s-doks-caddy-yaml"></a>

### `k8s/doks/caddy.yaml`

Declare the HTTPS entry Deployment, external Service and persistent Caddy state. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/caddy.yaml)

<a id="file-k8s-doks-kustomization-yaml"></a>

### `k8s/doks/kustomization.yaml`

Compose the DOKS overlay with cloud image, configuration, TLS and backup resources. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/doks/kustomization.yaml)

<a id="file-k8s-minikube-kustomization-yaml"></a>

### `k8s/minikube/kustomization.yaml`

Apply local image and runtime overrides for the Minikube rehearsal. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/minikube/kustomization.yaml)

<a id="file-k8s-monitoring-access-yaml"></a>

### `k8s/monitoring/access.yaml`

Service account, RBAC permissions and bindings used by the dashboard watchers. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/monitoring/access.yaml)

<a id="file-k8s-monitoring-dashboard-yaml"></a>

### `k8s/monitoring/dashboard.yaml`

Run the dashboard service and expose its application ports to cluster callers. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/monitoring/dashboard.yaml)

<a id="file-k8s-monitoring-kustomization-yaml"></a>

### `k8s/monitoring/kustomization.yaml`

Assemble dashboard and monitoring access resources. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/monitoring/kustomization.yaml)

<a id="file-k8s-monitoring-minikube-entry-yaml"></a>

### `k8s/monitoring/minikube-entry.yaml`

Provide a local proxy entry through the real Kubernetes application Service. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/monitoring/minikube-entry.yaml)

<a id="file-k8s-monitoring-minikube-prometheus-values-yaml"></a>

### `k8s/monitoring/minikube-prometheus-values.yaml`

Override Prometheus settings for the local Minikube filesystem and environment. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/monitoring/minikube-prometheus-values.yaml)

<a id="file-k8s-monitoring-prometheus-values-yaml"></a>

### `k8s/monitoring/prometheus-values.yaml`

Configure Prometheus components and scrape targets for node, Kubernetes and app metrics. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/k8s/monitoring/prometheus-values.yaml)

<a id="file-proposal-md"></a>

### `proposal.md`

Project proposal and original delivery plan. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/proposal.md)

<a id="file-requirements-proposal-requirements-md"></a>

### `requirements/proposal requirements.md`

Course requirements for the project proposal. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/requirements/proposal%20requirements.md)

<a id="file-requirements-requirements-md"></a>

### `requirements/requirements.md`

Course specification for project implementation and deliverables. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/requirements/requirements.md)

<a id="file-scripts-compare-practice-hpa-py"></a>

### `scripts/compare-practice-hpa.py`

Compare learner workload measurements with fixed and autoscaled replicas in Minikube. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py)

**Entry contract.** Reads the rehearsal accounts and rate arguments. Writes comparison JSON with fixed and HPA arms in the requested output file.

**Symbols**<br>
[`kube`](#file-scripts-compare-practice-hpa-py-s1) · [`limit`](#file-scripts-compare-practice-hpa-py-s2) · [`Learner.__init__`](#file-scripts-compare-practice-hpa-py-s3) · [`Learner.call`](#file-scripts-compare-practice-hpa-py-s4) · [`Learner.logout`](#file-scripts-compare-practice-hpa-py-s5) · [`Learner.prepare`](#file-scripts-compare-practice-hpa-py-s6) · [`Learner.journey`](#file-scripts-compare-practice-hpa-py-s7) · [`cpu_milli`](#file-scripts-compare-practice-hpa-py-s8) · [`observe`](#file-scripts-compare-practice-hpa-py-s9) · [`summary`](#file-scripts-compare-practice-hpa-py-s10) · [`arm`](#file-scripts-compare-practice-hpa-py-s11) · [`arm.worker`](#file-scripts-compare-practice-hpa-py-s12) · [`wait_two`](#file-scripts-compare-practice-hpa-py-s13) · [`main`](#file-scripts-compare-practice-hpa-py-s14) · [`lambda in module entry point`](#file-scripts-compare-practice-hpa-py-s15)

<a id="file-scripts-compare-practice-hpa-py-s1"></a>

- **`kube`** · [L21](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L21)<br>
  `kube(*args: str) -> str`<br>
  Run kubectl against the rehearsal profile and namespace. Return stdout or raise on failure.

<a id="file-scripts-compare-practice-hpa-py-s2"></a>

- **`limit`** · [L25](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L25)<br>
  `limit(old: int, new: int) -> None`<br>
  Patch the application HPA maximum only if its current value matches old.

<a id="file-scripts-compare-practice-hpa-py-s3"></a>

- **`Learner.__init__`** · [L36](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L36)<br>
  `__init__(self: Learner, account: dict[str, str]) -> None`<br>
  Initialize a persistent HTTP connection and empty session and paper state for one learner.

<a id="file-scripts-compare-practice-hpa-py-s4"></a>

- **`Learner.call`** · [L42](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L42)<br>
  `call(self: Learner, method: str, path: str, body: JSON = None) -> dict`<br>
  Make a JSON request, retain a returned cookie and decode successful responses. Raise BadResponse for non-2xx status.

<a id="file-scripts-compare-practice-hpa-py-s5"></a>

- **`Learner.logout`** · [L56](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L56)<br>
  `logout(self: Learner) -> None`<br>
  Revoke the current session and clear the local cookie even if the call fails.

<a id="file-scripts-compare-practice-hpa-py-s6"></a>

- **`Learner.prepare`** · [L62](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L62)<br>
  `prepare(self: Learner, file: dict) -> None`<br>
  Log in, reuse or upload the named paper, remember its ID and log out.

<a id="file-scripts-compare-practice-hpa-py-s7"></a>

- **`Learner.journey`** · [L71](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L71)<br>
  `journey(self: Learner) -> tuple[dict[str, float], list[str], int]`<br>
  Time a login, library read, answer, navigation and resume cycle. Return timings, errors and attempted call count.

<a id="file-scripts-compare-practice-hpa-py-s8"></a>

- **`cpu_milli`** · [L131](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L131)<br>
  `cpu_milli(value: str) -> float`<br>
  Convert Kubernetes CPU quantities in cores, nano-, micro- or millicores to millicores.

<a id="file-scripts-compare-practice-hpa-py-s9"></a>

- **`observe`** · [L138](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L138)<br>
  `observe() -> dict`<br>
  Sample the HPA, Deployment, PostgreSQL counters and database-container CPU in one observation.

<a id="file-scripts-compare-practice-hpa-py-s10"></a>

- **`summary`** · [L149](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L149)<br>
  `summary(rows: list[tuple]) -> dict`<br>
  Aggregate started journeys, failures, calls, error counts and p50/p95/p99 timings.

<a id="file-scripts-compare-practice-hpa-py-s11"></a>

- **`arm`** · [L160](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L160)<br>
  `arm(learners: list[Learner], rate: int) -> dict`<br>
  Run one scheduled workload, gather interval and overall statistics and report missed starts.

<a id="file-scripts-compare-practice-hpa-py-s12"></a>

- **`arm.worker`** · [L163](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L163)<br>
  `worker(i: int) -> list[tuple]`<br>
  Run the journeys assigned to worker i and return its timestamped result rows.

<a id="file-scripts-compare-practice-hpa-py-s13"></a>

- **`wait_two`** · [L194](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L194)<br>
  `wait_two() -> None`<br>
  Wait for the app to return to its two-replica baseline before the next experiment.

<a id="file-scripts-compare-practice-hpa-py-s14"></a>

- **`main`** · [L203](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L203)<br>
  `main() -> None`<br>
  Run fixed and autoscaled workload arms, collect evidence and restore the HPA limit.

<a id="file-scripts-compare-practice-hpa-py-s15"></a>

- **`lambda in module entry point`** · [L241](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/compare-practice-hpa.py#L241)<br>
  `(*signal_args: object) -> Never`<br>
  Evaluate `lambda *_: sys.exit(143)`.

<a id="file-scripts-dashboard-demo-py"></a>

### `scripts/dashboard-demo.py`

Command-line demonstration client for synchronized login bursts, availability probes and sustained traffic. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py)

**Entry contract.** Entry modes are burst, probe and scale. Each takes --url. Burst and scale read an external accounts file. Run and probe packets go to the local dashboard ingestion endpoint.

**Symbols**<br>
[`millis`](#file-scripts-dashboard-demo-py-s1) · [`NoRedirect.redirect_request`](#file-scripts-dashboard-demo-py-s2) · [`send`](#file-scripts-dashboard-demo-py-s3) · [`publish`](#file-scripts-dashboard-demo-py-s4) · [`accounts`](#file-scripts-dashboard-demo-py-s5) · [`login`](#file-scripts-dashboard-demo-py-s6) · [`logout`](#file-scripts-dashboard-demo-py-s7) · [`burst`](#file-scripts-dashboard-demo-py-s8) · [`burst.one`](#file-scripts-dashboard-demo-py-s9) · [`probe`](#file-scripts-dashboard-demo-py-s10) · [`scale`](#file-scripts-dashboard-demo-py-s11) · [`scale.worker`](#file-scripts-dashboard-demo-py-s12)

<a id="file-scripts-dashboard-demo-py-s1"></a>

- **`millis`** · [L18](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L18)<br>
  `millis() -> int`<br>
  Read epoch time in milliseconds for dashboard packet timestamps.

<a id="file-scripts-dashboard-demo-py-s2"></a>

- **`NoRedirect.redirect_request`** · [L23](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L23)<br>
  `redirect_request(self: NoRedirect, *args: object) -> None`<br>
  Decline redirect requests so the opener returns the original HTTP response status.

<a id="file-scripts-dashboard-demo-py-s3"></a>

- **`send`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L27)<br>
  `send(url: str, data: JSON = None, headers: dict[str,str] = None, timeout: float = 5) -> tuple[int, HTTPMessage]`<br>
  Send an HTTP request without ambient proxies or redirects. Return status and headers for success or an HTTP error.

<a id="file-scripts-dashboard-demo-py-s4"></a>

- **`publish`** · [L39](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L39)<br>
  `publish(packet: dict) -> None`<br>
  Submit a demo packet to local ingestion and require 204. Retry transient transport errors.

<a id="file-scripts-dashboard-demo-py-s5"></a>

- **`accounts`** · [L52](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L52)<br>
  `accounts() -> list[dict[str,str]]`<br>
  Read the file named by GRACE_DEMO_ACCOUNTS. Require ten distinct credential pairs.

<a id="file-scripts-dashboard-demo-py-s6"></a>

- **`login`** · [L63](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L63)<br>
  `login(base: str, account: dict[str,str], request_id: str = None) -> tuple[int, HTTPMessage]`<br>
  Submit credentials and optional correlation ID. Return response status and headers for logout.

<a id="file-scripts-dashboard-demo-py-s7"></a>

- **`logout`** · [L70](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L70)<br>
  `logout(base: str, headers: HTTPMessage) -> None`<br>
  Extract the session cookie, submit logout and require success.

<a id="file-scripts-dashboard-demo-py-s8"></a>

- **`burst`** · [L77](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L77)<br>
  `burst(base: str, wrong: bool) -> bool`<br>
  Launch ten simultaneous login requests, publish their outcomes and check optional intentional failure.

<a id="file-scripts-dashboard-demo-py-s9"></a>

- **`burst.one`** · [L84](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L84)<br>
  `one(i: int) -> int or None`<br>
  Perform one synchronized login, publish timing and outcome and revoke a successful session.

<a id="file-scripts-dashboard-demo-py-s10"></a>

- **`probe`** · [L105](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L105)<br>
  `probe(base: str) -> None`<br>
  Continuously send availability probes and publish their observations.

<a id="file-scripts-dashboard-demo-py-s11"></a>

- **`scale`** · [L120](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L120)<br>
  `scale(base: str, seconds: int, pause: float) -> None`<br>
  Generate bounded login/logout traffic with parallel workers for the requested interval.

<a id="file-scripts-dashboard-demo-py-s12"></a>

- **`scale.worker`** · [L125](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-demo.py#L125)<br>
  `worker(i: int) -> int`<br>
  Loop on one learner’s login/logout pair and return its completed login count.

<a id="file-scripts-dashboard-deploy-sh"></a>

### `scripts/dashboard-deploy.sh`

Deploy the dashboard into the named Kubernetes context. Apply Minikube-specific rehearsal configuration when the script detects that context. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/dashboard-deploy.sh)

**Entry contract.** Inputs are the kubectl context and optional --enable-hpa-demo. Reads the current app image and configuration. Applies dashboard resources to the selected cluster.

<a id="file-scripts-deploy-dev-sh"></a>

### `scripts/deploy-dev.sh`

Publish and verify the tested dev image, roll out DOKS and handle an eligible failed rollout. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh)

**Entry contract.** Inputs come from the Actions runner, tested image, registry and cluster environment. Writes release tags, cluster Deployment state and the job summary.

**Symbols**<br>
[`retry`](#file-scripts-deploy-dev-sh-s1) · [`digest_of`](#file-scripts-deploy-dev-sh-s2) · [`published_digest`](#file-scripts-deploy-dev-sh-s3) · [`tag_matches`](#file-scripts-deploy-dev-sh-s4) · [`publish_alias`](#file-scripts-deploy-dev-sh-s5) · [`check_head`](#file-scripts-deploy-dev-sh-s6) · [`previous_homepage`](#file-scripts-deploy-dev-sh-s7) · [`rollback`](#file-scripts-deploy-dev-sh-s8)

<a id="file-scripts-deploy-dev-sh-s1"></a>

- **`retry`** · [L7](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L7)<br>
  `retry(command: string, args: string...) -> command stdout and exit status`<br>
  Retry the supplied command up to the script’s limit.

<a id="file-scripts-deploy-dev-sh-s2"></a>

- **`digest_of`** · [L16](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L16)<br>
  `digest_of(image_ref: string) -> stdout: digest or empty, exit status`<br>
  Inspect the registry reference. Distinguish an absent tag from lookup errors.

<a id="file-scripts-deploy-dev-sh-s3"></a>

- **`published_digest`** · [L28](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L28)<br>
  `published_digest(image_ref: string) -> stdout: digest, exit status`<br>
  Require an existing nonempty registry digest.

<a id="file-scripts-deploy-dev-sh-s4"></a>

- **`tag_matches`** · [L32](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L32)<br>
  `tag_matches(image_ref: string, expected_digest: string) -> exit status`<br>
  Test that the registry reference resolves to the expected image digest.

<a id="file-scripts-deploy-dev-sh-s5"></a>

- **`publish_alias`** · [L36](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L36)<br>
  `publish_alias(tag: string) -> registry tag, exit status`<br>
  Create a missing tag for the current image or check an existing one for agreement.

<a id="file-scripts-deploy-dev-sh-s6"></a>

- **`check_head`** · [L47](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L47)<br>
  `check_head() -> exit status or early job exit`<br>
  Read the remote dev head. End the deployment early if a newer revision superseded this release.

<a id="file-scripts-deploy-dev-sh-s7"></a>

- **`previous_homepage`** · [L97](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L97)<br>
  `previous_homepage() -> exit status`<br>
  Compare the current public homepage against its captured pre-deployment bytes.

<a id="file-scripts-deploy-dev-sh-s8"></a>

- **`rollback`** · [L100](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-dev.sh#L100)<br>
  `rollback() -> process exit`<br>
  On a release error, restore the prior app image when the live image still matches the attempted release. Wait for readiness and check the homepage.

<a id="file-scripts-deploy-doks-monitoring-sh"></a>

### `scripts/deploy-doks-monitoring.sh`

Install or update cloud monitoring and preserve an explicitly enabled rehearsal. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/deploy-doks-monitoring.sh)

**Entry contract.** Input is a kubectl context. Installs or upgrades the Prometheus Helm release, then invokes dashboard-deploy.sh for the same cluster.

<a id="file-scripts-release-version-sh"></a>

### `scripts/release-version.sh`

Accept a Git commit and print its release version from the first-parent dev history. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/release-version.sh)

<a id="file-scripts-render-release-sh"></a>

### `scripts/render-release.sh`

Accept the pinned registry image, render the DOKS manifests, validate the required objects and print YAML. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/scripts/render-release.sh)

**Entry contract.** Input is the tested registry image reference. Output is validated Kubernetes YAML on stdout. Invalid references or missing manifest objects cause a nonzero exit.

<a id="file-tests-check-site-py"></a>

### `tests/check_site.py`

Compare served HTML and frontend assets against the tested build. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/check_site.py)

**Entry contract.** Inputs are a base URL and the tested frontend directory. Exits successfully when health, HTML and referenced local assets match.

**Symbols**<br>
[`Assets.__init__`](#file-tests-check-site-py-s1) · [`Assets.handle_starttag`](#file-tests-check-site-py-s2) · [`check_site`](#file-tests-check-site-py-s3) · [`check_site.check`](#file-tests-check-site-py-s4)

<a id="file-tests-check-site-py-s1"></a>

- **`Assets.__init__`** · [L11](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/check_site.py#L11)<br>
  `__init__(self: Assets) -> None`<br>
  Initialize the HTML parser and its collection of referenced assets.

<a id="file-tests-check-site-py-s2"></a>

- **`Assets.handle_starttag`** · [L15](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/check_site.py#L15)<br>
  `handle_starttag(self: Assets, tag: str, attrs: list[tuple[str,str or None]]) -> None`<br>
  Collect relevant script and stylesheet URLs from HTML start tags.

<a id="file-tests-check-site-py-s3"></a>

- **`check_site`** · [L23](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/check_site.py#L23)<br>
  `check_site(base: str, directory: pathlib.Path) -> None`<br>
  Compare the publicly served homepage and referenced build assets with a local build directory. Fail on mismatches.

<a id="file-tests-check-site-py-s4"></a>

- **`check_site.check`** · [L24](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/check_site.py#L24)<br>
  `check(path: str, expected: bytes) -> None`<br>
  Fetch a path from the target origin and compare the response with the expected local bytes.

<a id="file-tests-generate-paper-cjs"></a>

### `tests/generate-paper.cjs`

Node test for the serverless action with mocked model responses. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/generate-paper.cjs)

**Symbols**<br>
[`test`](#file-tests-generate-paper-cjs-s1) · [`test / method`](#file-tests-generate-paper-cjs-s2) · [`test / from`](#file-tests-generate-paper-cjs-s3)

<a id="file-tests-generate-paper-cjs-s1"></a>

- **`test`** · [L5](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/generate-paper.cjs#L5)<br>
  `test(t: TestContext) → Promise<void>`<br>
  Exercise explanation compatibility, count bounds, selected question types and generated-paper validation against mocked model responses.

<a id="file-tests-generate-paper-cjs-s2"></a>

- **`test / method`** · [L9](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/generate-paper.cjs#L9)<br>
  `method() → Promise<Response>`<br>
  Replace fetch with a model completion response containing the current fixture content.

<a id="file-tests-generate-paper-cjs-s3"></a>

- **`test / from`** · [L20](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/generate-paper.cjs#L20)<br>
  `from(_: number, i: number) → { id: string; type: string; }`<br>
  Compute the value or action for `from` with `({ id: 'q' + i, type: i % 2 ? 'sentence' : 'choice' })`.

<a id="file-tests-smoke-py"></a>

### `tests/smoke.py`

Public readiness checks and deeper integration tests against isolated Compose stacks. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py)

**Symbols**<br>
[`Client.__init__`](#file-tests-smoke-py-s1) · [`Client.request`](#file-tests-smoke-py-s2) · [`_try_json`](#file-tests-smoke-py-s3) · [`wait_ready`](#file-tests-smoke-py-s4) · [`run_sql`](#file-tests-smoke-py-s5) · [`seed_sessions`](#file-tests-smoke-py-s6) · [`check_practice_grading`](#file-tests-smoke-py-s7) · [`check_practice_grading.submit`](#file-tests-smoke-py-s8) · [`check_practice_grading.write`](#file-tests-smoke-py-s9) · [`check_practice_grading.expect_stats`](#file-tests-smoke-py-s10) · [`main`](#file-tests-smoke-py-s11) · [`run_checks`](#file-tests-smoke-py-s12) · [`lambda in run_checks`](#file-tests-smoke-py-s13) · [`lambda in run_checks`](#file-tests-smoke-py-s14) · [`run_checks.navigate`](#file-tests-smoke-py-s15)

<a id="file-tests-smoke-py-s1"></a>

- **`Client.__init__`** · [L27](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L27)<br>
  `__init__(self, base_url: str, session: str | None=None) -> None`<br>
  Initialize the test API client with an origin and optional session.

<a id="file-tests-smoke-py-s2"></a>

- **`Client.request`** · [L31](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L31)<br>
  `request(self, method: str, path: str, body: object | None=None) -> tuple[int, dict | None]`<br>
  Send the requested method, path and optional JSON body. Return the status and decoded response for both success and HTTP errors.

<a id="file-tests-smoke-py-s3"></a>

- **`_try_json`** · [L53](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L53)<br>
  `_try_json(raw_resp: bytes) -> dict | None`<br>
  Return a parsed JSON result when decoding succeeds, otherwise None.

<a id="file-tests-smoke-py-s4"></a>

- **`wait_ready`** · [L62](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L62)<br>
  `wait_ready(client: Client) -> None`<br>
  Poll readiness until the stack responds or the test times out.

<a id="file-tests-smoke-py-s5"></a>

- **`run_sql`** · [L74](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L74)<br>
  `run_sql(sql: str) -> None`<br>
  Run fixture SQL against the disposable Compose database and fail on command errors.

<a id="file-tests-smoke-py-s6"></a>

- **`seed_sessions`** · [L81](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L81)<br>
  `seed_sessions(username: str, count: int) -> list[str]`<br>
  Create a test user and database-backed sessions. Return their raw test tokens.

<a id="file-tests-smoke-py-s7"></a>

- **`check_practice_grading`** · [L93](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L93)<br>
  `check_practice_grading(client: Client, paper_id: str) -> None`<br>
  Exercise answer grading, resubmission, error cases and persistence against a live test stack.

<a id="file-tests-smoke-py-s8"></a>

- **`check_practice_grading.submit`** · [L97](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L97)<br>
  `submit(qid: str, body: dict) -> tuple[int, dict | None]`<br>
  Write an answer for a local question ID using the test’s current revision.

<a id="file-tests-smoke-py-s9"></a>

- **`check_practice_grading.write`** · [L100](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L100)<br>
  `write(path: str, body: dict) -> tuple[int, dict or None]`<br>
  Send a revision-aware write, update the test revision on success and return the status and payload.

<a id="file-tests-smoke-py-s10"></a>

- **`check_practice_grading.expect_stats`** · [L108](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L108)<br>
  `expect_stats(stats: dict, answered: int, correct: int, incorrect: int) -> None`<br>
  Assert that returned grade counts match the expected answered, correct and incorrect totals.

<a id="file-tests-smoke-py-s11"></a>

- **`main`** · [L204](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L204)<br>
  `main() -> None`<br>
  Always check service readiness. Run the mutating integration checks only on a loopback origin with a grace-ci or grace-release Compose project.

<a id="file-tests-smoke-py-s12"></a>

- **`run_checks`** · [L228](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L228)<br>
  `run_checks(user_a: Client, user_b: Client, resume_session: str) -> None`<br>
  Exercise ownership boundaries, library delivery, grading, concurrent progress and study-time persistence with seeded sessions.

<a id="file-tests-smoke-py-s13"></a>

- **`lambda in run_checks`** · [L231](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L231)<br>
  `(client: Client) -> tuple[int, dict | None]`<br>
  Evaluate `lambda client: client.request('GET', '/api/papers')`.

<a id="file-tests-smoke-py-s14"></a>

- **`lambda in run_checks`** · [L251](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L251)<br>
  `(body: dict) -> tuple[int, dict | None]`<br>
  Evaluate `lambda body: user_a.request('POST', route, body)`.

<a id="file-tests-smoke-py-s15"></a>

- **`run_checks.navigate`** · [L317](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/tests/smoke.py#L317)<br>
  `navigate(client: Client) -> tuple[int, dict or None]`<br>
  Submit a competing position write with revision zero to check that only one writer wins.

<a id="file-user-guide-md"></a>

### `user guide.md`

Learner instructions for using Grace. [Source](https://github.com/Liyourong/grace/blob/caeefc32cbdf5f6bf50c6ed79df757cb269d2355/user%20guide.md)
