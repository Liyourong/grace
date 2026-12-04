# Grace: Final Report

## 1. Team Information

Grace was built by a four-member team for ECE1779: Introduction to Cloud Computing, Fall 2026, at the University of Toronto.

| Full Name | Student Number | Email | Primary Role |
| --- | --- | --- | --- |
| Liyourong Wang | 1007867541 | liyourong.wang@mail.utoronto.ca | System Architecture and Cloud Infrastructure |
| Yiyun Mao | 1007302401 | yiyun.mao@mail.utoronto.ca | Paper Management, Validation, and Database Backups |
| Minwen Chen | 1008029045 | minwen.chen@mail.utoronto.ca | Authentication and Access Control |
| Xinyu Liu | 1012848536 | xinyul.liu@mail.utoronto.ca | Grading, Progress Tracking, and AI Integration |

## 2. Motivation

Many language-learning platforms follow fixed curricula that do not match a learner's own exam prep or assignment mistakes. Learners who write their own exercises end up switching between separate question sheets, answer keys, and notes. Tracking past mistakes gets tedious, especially during short study sessions or when switching devices.

Take a student reviewing French relative pronouns for fifteen minutes on a laptop before leaving home, then picking up on a phone later. With Grace, the student uploads a custom JSON quiz, gets immediate grading, and resumes at the exact saved question on the phone. AI-generated exercises and on-demand explanations are available when extra practice or clarification helps. We chose Grace to reduce this bookkeeping while exploring how cloud computing can support personalized practice across devices.

## 3. Objectives

Grace supports personalized language practice and covers five cloud-engineering objectives:

1. **Persistent learning progress:** Preserve answers, grades, practice positions, and active study time across sessions and devices while rejecting stale overwrites.
2. **Cloud deployment and scalability:** Run the containerized app on DigitalOcean Kubernetes (DOKS) with request distribution, persistent PostgreSQL storage, and CPU-based autoscaling.
3. **Operational reliability:** Make releases and recovery repeatable with automated tests, GitHub Actions CI/CD, health probes, and daily PostgreSQL backups to DigitalOcean Spaces.
4. **Personalized practice:** Let authenticated users upload private, validated JSON quizzes on any subject or generate French quizzes with AI.
5. **Immediate feedback:** Grade multiple-choice, translation, and sentence questions consistently with reference answers and optional AI explanations.

We verify these objectives through learner workflows, integration tests, deployment checks, database restart tests, and recorded scaling runs.

## 4. Technical Stack

### 4.1 Overview

| Layer | Technology and role |
| --- | --- |
| Browser | React and TypeScript display the paper library, submit answers, and show saved progress. |
| Web entry | Caddy manages HTTPS certificates and forwards traffic to the application Service. |
| Application | Rust, Axum, and Tokio serve the frontend and handle account, paper, and practice APIs. |
| Data and storage | PostgreSQL 17 stores shared records, backed by Docker volumes locally and DigitalOcean block storage on DOKS. |
| Orchestration | Docker builds the image, Docker Compose runs local tests, and Kubernetes runs on Minikube (rehearsals) and DOKS (live). |
| Build and release | GitHub Actions runs CI/CD, DigitalOcean Container Registry stores images, and Kustomize configures each environment. |
| Scaling and monitoring | Kubernetes HPA scales replicas; Prometheus and an SSE dashboard handle metrics and traces. |
| Email | SendGrid delivers registration verification codes. |
| AI services | A Node.js function on DigitalOcean Functions calls OpenAI for paper generation and explanations. |
| Backup | A Kubernetes CronJob runs `pg_dump` and uploads private archives to DigitalOcean Spaces. |

### 4.2 Cloud Architecture and Implementation

<p align="center">
  <a href="assets/grace-deployed-architecture.png"><img src="assets/grace-deployed-architecture.png" alt="Grace DOKS architecture diagram" width="640"></a>
</p>

<p align="center"><em>Figure 4.1. Grace architecture on DigitalOcean Kubernetes.</em></p>

Caddy forwards requests to the application Service, which routes them to a ready Rust Pod. The Pod verifies the session, grades the answer, and returns the result after PostgreSQL commits the answer, grade, and updated position in one transaction.

### 4.3 Containerization and Local Development

#### 4.3.1 Design Choice: Package the three modules in one application image

Authentication, papers, and practice live in one Rust service. A multistage Docker build bundles the Rust binaries and React frontend into one image that runs as an unprivileged user (`nobody`). In local development and CI, Compose starts the app after PostgreSQL passes its health check.

#### 4.3.2 Design Trade-off: One release, shared scaling

One image lets module owners test and release together. The downside is that a grading change redeploys the whole app, and scaling grading scales all three modules together.

### 4.4 State Management and Persistent Storage

#### 4.4.1 Design Choice: Share progress in PostgreSQL and check each revision

All Pods share learner state in PostgreSQL. Each learner's practice position on a paper has a revision number checked inside the write transaction. In a concurrent two-session test, one write succeeded while the stale update returned HTTP 409 without overwriting the first write. A PersistentVolumeClaim (PVC) attaches the existing block volume to any replacement database Pod.

#### 4.4.2 Design Trade-off: Persistent data, brief database downtime

A single PostgreSQL StatefulSet gives all app replicas consistent reads and preserves data across Pod restarts, at the cost of brief downtime while PostgreSQL restarts.

### 4.5 Kubernetes Orchestration and Scaling

#### 4.5.1 Design Choice: Use CPU to scale application Pods on DigitalOcean Kubernetes

Swarm offered a shorter jump from Compose, but we chose Kubernetes on DigitalOcean to handle autoscaling, CSI persistent volumes, and CronJob backups in the same region as Functions and Spaces.

The HPA scales the Deployment from two to five Pods. New Pods must pass a 2-second PostgreSQL readiness query before receiving traffic. The Service routes around failed app Pods, though restarting the single Caddy replica still interrupts public access briefly.

#### 4.5.2 Design Trade-off: More application replicas, more database connections

Kubernetes adds manifest overhead, and each replica opens a PostgreSQL connection pool. In our [measured Minikube HPA comparison](dashboard/evidence/practice-hpa.md) at 15 workflows/s, peak sampled connections rose from three (2 fixed Pods) to eight (autoscaled). Active DB sessions stayed at one with zero sampled lock waits. [Section 5.2](#52-live-operations-and-autoscaling) shows new Pods serving logins.

### 4.6 Deployment and Release Verification

#### 4.6.1 Design Choice: Test the release image and verify the public site

GitHub Actions runs Rust, frontend, and Function tests. On pushes to `dev`, it tests the built image with PostgreSQL in Compose, deploys to DOKS, and checks that the public homepage and assets match the image. Failed post-rollout checks trigger an automatic rollback to the previous image and recheck the homepage.

#### 4.6.2 Design Trade-off: A second image test adds release time

Testing the built image in Compose adds release time, but it catches packaging errors before rollout. Image rollback only works while the deployed database schema stays backward-compatible.

### 4.7 Monitoring and Observability

#### 4.7.1 Design Choice: Trace requests with readiness events, metrics, and logs

Prometheus scrapes node, kubelet, and Grace metrics every 15 seconds ([Prometheus config](k8s/monitoring/prometheus-values.yaml)). The [operations dashboard](dashboard/README.md) ([manifest](k8s/monitoring/dashboard.yaml)) streams live topology and Pod readiness events over Server-Sent Events (SSE) and queries PostgreSQL for seven-day request traces across lookup, grading, and storage.

#### 4.7.2 Design Trade-off: Pod-level visibility depends on cluster availability

A cluster outage takes Prometheus and the dashboard offline, and in-cluster Alertmanager is disabled (`alertmanager.enabled: false`). External availability alerting therefore relies on DigitalOcean Uptime (linked via `UPTIME_URL`) and an external HTTPS readiness probe.

### 4.8 External Service Integration

#### 4.8.1 Design Choice: Run AI in a function and grade answers in Rust

Rust grades answers deterministically. A DigitalOcean Function holds the OpenAI API key and handles generation and optional explanations; Rust uses a separate invocation token. Generated papers pass the upload validator before storage. A mocked Function test rejected a response with one question instead of two.

#### 4.8.2 Design Trade-off: On-demand AI adds an external dependency

Grace releases the database connection before requesting Explain. Its 30-second backend timeout exceeds the Function's 24-second OpenAI timeout; upstream processing is not guaranteed to stop when a caller times out.

## 5. Features

| Feature | How it meets the objective in [§3](#3-objectives) | Course requirements demonstrated |
| --- | --- | --- |
| [5.1 Cross-device progress](#51-cross-device-progress-and-study-time) | **1. Persistent learning progress.** Learners resume at their saved question across devices. | PostgreSQL and persistent storage |
| [5.2 Live operations & autoscaling](#52-live-operations-and-autoscaling) | **2. Cloud deployment and scalability.** Operators see new application Pods serve traffic under load. | Kubernetes orchestration, Monitoring and observability, Real-time (SSE), Autoscaling and application-tier availability |
| [5.3 Release & recovery](#53-release-reliability-and-data-recovery) | **3. Operational reliability.** Releases are verified before and after rollout, and learner records are backed up daily. | PostgreSQL and persistent storage, CI/CD pipeline, Backup and recovery |
| [5.4 Private paper library](#54-private-paper-library-and-personalized-practice) | **4. Personalized practice.** Learners build a private library from uploaded or AI-generated papers. | Serverless integration, Security enhancements, External services |
| [5.5 Grading & explanations](#55-grading-feedback-and-ai-explanations) | **5. Immediate feedback.** Learners get deterministic grades on submission and optional AI explanations. | Serverless integration, External services |

### 5.1 Cross-Device Progress and Study Time

In Figure 5.1, the learner selects **Continue** on a phone while the same paper is open on a laptop. Both devices show question 2 at revision 7. The phone saves question 3 first, advancing the revision to 8. When the laptop tries to save question 1 with revision 7, Grace rejects the stale update, keeps question 3, and automatically reloads the latest position on the laptop.

<p align="center">
  <a href="assets/cross-device-progress.svg"><img src="assets/cross-device-progress.svg" alt="Cross-device revision conflict" width="640"></a>
</p>

<p align="center"><em>Figure 5.1. Two devices share one practice position.</em></p>

The Overview totals active practice across devices, pausing when the learner leaves the tab or stays idle for two minutes. In an integration test, intervals of 15 and 10 seconds overlapped by five seconds, and one device submitted its interval twice. PostgreSQL still counted 20 seconds.

### 5.2 Live Operations and Autoscaling

In Figure 5.2, two application Pods serve logins on Minikube until average CPU reaches 110% of requested CPU, above the 70% HPA target. Kubernetes adds Pods, and the Service routes traffic to them once they pass readiness. All ten logins in the next batch succeeded, with logs confirming that each new Pod served two. After load stopped and cooldown ended, the deployment returned to two Pods.

<p align="center">
  <a href="assets/login-autoscaling.svg"><img src="assets/login-autoscaling.svg" alt="Minikube HPA autoscaling" width="640"></a>
</p>

<p align="center"><em>Figure 5.2. New Pods serve logins in Minikube.</em></p>

The [operations dashboard](dashboard/README.md) streams live cluster topology and Pod readiness events over Server-Sent Events (`EventSource`), and its request logs show when each new Pod serves a learner. In the [DOKS demonstration](#9-video-demo), Grace scaled from two Pods to five ([view the dashboard with two ready Pods](assets/feature-live-operations.png)).

### 5.3 Release Reliability and Data Recovery

Figure 5.3 shows both GitHub Actions jobs passing for a `dev` release: `verify` tests the built image, and `deploy` confirms the commit is still current, updates DOKS, and checks the live frontend files learners receive. In the [DOKS video](#9-video-demo), a replacement PostgreSQL Pod reattached the existing volume and the learner reopened the saved answer after the restart. This verifies volume persistence, not restoration from a backup archive.

Daily at 05:00 Toronto time, the [PostgreSQL backup CronJob](k8s/doks/backup.yaml) uploads a compressed archive to DigitalOcean Spaces and verifies the upload before deleting archives older than seven days. The [backup and restore runbook](k8s/doks/README.md) shows how to restore an archive into an empty database and check a learner's paper, answer, and practice position there.

<p align="center">
  <a href="assets/feature-release.png"><img src="assets/feature-release.png" alt="GitHub Actions release jobs" width="640"></a>
</p>

<p align="center"><em>Figure 5.3. GitHub Actions verifies and deploys the release.</em></p>

### 5.4 Private Paper Library and Personalized Practice

Grace creates the account and first session once the learner enters a six-digit code sent by SendGrid. Learners can upload JSON papers on any subject that fits the supported question formats, or generate French papers by topic, count, and question type. Both paths run the same validator before storage, with extra count and type checks for AI output. Figure 5.4 shows an upload rejected for an invalid option, a repeated question ID, and a missing answer list.

Paper ownership always comes from the signed-in session. In tests, an uploaded file naming a different owner still belonged to the uploader, a second learner received HTTP 404, and deleting a folder kept its papers, saved answers, and practice positions intact.

<p align="center">
  <a href="assets/feature-paper-validation.png"><img src="assets/feature-paper-validation.png" alt="Paper upload validation errors" width="640"></a>
</p>

<p align="center"><em>Figure 5.4. Grace flags three errors in an uploaded paper.</em></p>

### 5.5 Grading, Feedback, and AI Explanations

Grace grades option IDs and compares normalized text with accepted answers, withholding answer keys until submission. Normalization can treat accent differences as equivalent, while valid alternatives outside the key may be rejected. Learners review their original answer, grade, reference answer, and feedback. Figure 5.5 shows a correction without increasing the answered count.

After access checks, **Explain** sends the question, saved answer, grade, and reference answer to the Function. The frontend ignores stale responses after edits or navigation; failures permit retries without changing the saved grade.

<p align="center">
  <a href="assets/feature-grading.png"><img src="assets/feature-grading.png" alt="Graded answer feedback" width="640"></a>
</p>

<p align="center"><em>Figure 5.5. Correcting an answer keeps the answered count at one.</em></p>

## 6. User Guide

Grace helps you practice French with multiple-choice, translation, and sentence questions, saving your answers and position to your account.

### 6.1 Register and verify your email

1. Open Grace and choose **Sign up**.
2. Enter a username (3 to 32 letters, digits, or underscores), email, and password (8 to 128 characters), then choose **Send verification code**.

<p align="center">
  <a href="assets/02-register.png"><img src="assets/02-register.png" alt="Registration" width="640"></a>
</p>

<p align="center"><em>Figure 6.1. Account registration.</em></p>

3. Enter the six-digit email code and choose **Verify and create account**. Each code allows five attempts. **Resend code** unlocks after 60 seconds and resends the same code.

<p align="center">
  <a href="assets/03-verify-code.png"><img src="assets/03-verify-code.png" alt="Verification" width="640"></a>
</p>

<p align="center"><em>Figure 6.2. Email verification.</em></p>

If no email arrives, check spam, wait a minute, and choose **Resend code**. After five wrong attempts, choose **Use a different email** to start over.

New accounts start with six starter papers. Usernames are case-insensitive (`Alice` and `alice` match), and sessions last seven days. Use the bottom sidebar icons to sign out or switch themes.

<p align="center">
  <a href="assets/04-overview.png"><img src="assets/04-overview.png" alt="Overview" width="640"></a>
</p>

<p align="center"><em>Figure 6.3. Learning overview after signup.</em></p>

### 6.2 Open or add a paper

- Open a paper from **My papers**, **Start practicing**, or **Continue** on the Overview.
- To upload one, choose **Upload a paper**, drop or pick a `.json` file (1 MiB max), and click **Upload**. Files use `format_version: 1`, `title`, and `questions` (`id`, `type`, `prompt`, answers). Use `examples/french-basics.json` as a template with a new `title`; each upload creates a new paper.
- Organize papers with **New folder** and the **⋯** menu beside each paper.

<p align="center">
  <a href="assets/06-uploaded.png"><img src="assets/06-uploaded.png" alt="Uploaded paper" width="640"></a>
</p>

<p align="center"><em>Figure 6.4. A paper saved after upload.</em></p>

### 6.3 Generate a paper with AI

Choose **Generate a paper**, describe the topic and level (such as `"A2 French questions about travel"`), pick 1 to 10 questions, and optionally select question types (leave all unchecked to let AI choose). Click **Generate with AI**, wait up to a minute, then open the result via **Open paper** or **My papers**. If generation is busy, retry later. If saving is uncertain, check **My papers** before retrying to avoid duplicates.

<p align="center">
  <a href="assets/07-generate.png"><img src="assets/07-generate.png" alt="AI generator" width="640"></a>
</p>

<p align="center"><em>Figure 6.5. AI paper generation.</em></p>

### 6.4 Submit an answer

Click an option for multiple choice. For translation and sentence questions, type in **Your answer** (up to 2,000 characters) and press Enter (Shift+Enter adds a line) or click the arrow button. Grace matches accepted answer variants automatically and shows Correct or Incorrect, the reference answer, and a short explanation.

<p align="center">
  <a href="assets/10-feedback.png"><img src="assets/10-feedback.png" alt="Graded feedback" width="640"></a>
</p>

<p align="center"><em>Figure 6.6. Feedback on a submitted answer.</em></p>

Edit and resubmit answers as needed. Move with **Previous**, **Next**, or question numbers. **Finish** summarizes submitted answers; unsubmitted drafts are not saved across devices or page reloads.

### 6.5 Request an explanation

After grading, choose **Explain** for a short AI explanation under **Additional explanation**; it never changes your grade. Submit any edited answer first, and use **Retry Explain** if the service is temporarily unavailable.

### 6.6 Resume on another device

Sign in with the same credentials on another device. Overview shows **Continue practice** with your latest paper, question number, and answered count. Click **Continue** to return straight to that question. Overview also totals active study time and answered questions.

<p align="center">
  <a href="assets/13-resume-overview.png"><img src="assets/13-resume-overview.png" alt="Resume overview" width="640"></a>
</p>

<p align="center"><em>Figure 6.7. Saved progress in a second browser.</em></p>

Grace saves your position as you navigate. If another device changes progress, Grace reloads the latest state and asks you to review it before retrying.

### 6.7 Features that require DevOps access

Only operator accounts see the **DevOps** sidebar link (`/devops/`) for cluster topology, metrics, readiness, logs, and load tests. SendGrid email verification and the AI Function need operator setup; without them, those features show as unavailable.

## 7. Development Guide

### 7.1 Environment setup and configuration

Start with Git on macOS (Apple Silicon or Intel) or Ubuntu/Debian Linux (arm64 or amd64), and Python 3 for verification commands. Run from a fresh checkout or start with the installer in an existing repository:

```bash
git clone --branch dev https://github.com/Liyourong/grace.git
cd grace
bash scripts/install-prerequisites.sh
```

The installer checks Docker, Minikube, `kubectl`, and `curl`; the container build supplies Rust and Node.js. Continue once it prints `Ready for the Grace Minikube setup.` If you just installed Docker Desktop on macOS, open it and complete setup; on Linux, verify your user can run `docker info`. To recheck prerequisites later, run `bash scripts/install-prerequisites.sh --check`.

Start Minikube and build the image, keeping this terminal open for the remaining steps:

```bash
export GRACE_PROFILE=grace-local-guide
mkdir -p "$HOME/.kube"
export KUBECONFIG="$HOME/.kube/grace-local-guide.config"
k() { kubectl --context "$GRACE_PROFILE" "$@"; }

minikube start -p "$GRACE_PROFILE" --driver=docker
minikube -p "$GRACE_PROFILE" addons enable metrics-server
minikube -p "$GRACE_PROFILE" image build -t grace:local .

k apply -f k8s/base/namespace.yaml
```

For verification email and AI, save the team's credentials file as `~/Downloads/grace-services.txt` (**Credentials sent to TA**). See [`.env.example`](.env.example) for the environment configuration template. Demo signup, uploads, grading, and saved progress work without this file.

### 7.2 Database initialization

```bash
# On an empty volume, PostgreSQL creates the grace database and user.
# At startup, Grace applies any pending database migrations.
k -n grace create secret generic grace-db --from-literal=password=grace_local_only --dry-run=client -o yaml | k apply -f -
k -n grace create secret generic grace-sendgrid --from-literal=DEMO_EMAIL=learner@example.test --from-literal=DEMO_CODE=123456 --dry-run=client -o yaml | k apply -f -
k apply -k k8s/minikube
k -n grace rollout status statefulset/db --timeout=5m
```

### 7.3 Storage configuration

The database StatefulSet requests a 5 GiB persistent volume for accounts, answers, and practice positions. Check the persistent volume claim after PostgreSQL is ready:

```bash
k -n grace get pvc data-db-0
```

Expect `STATUS` to show `Bound` and `CAPACITY` to show `5Gi`. A replacement database Pod attaches the same volume; deleting the Minikube profile removes the volume and its data.

### 7.4 Local Development and Verification

**Enable email and AI (optional).** If you saved the team's credentials file, run this command before opening Grace:

```bash
bash scripts/configure-local-services.sh
```

<details>
<summary>Alternative setup with your own credentials</summary>

If you already have a Grace Function, supply your own `grace-services.txt` with one `NAME=value` line each for `SENDGRID_FROM_EMAIL`, `SENDGRID_API_KEY`, `GRACE_EXPLAIN_URL`, and `GRACE_EXPLAIN_TOKEN`, then run the command above.

To deploy a new Grace Function, install [doctl](https://docs.digitalocean.com/reference/doctl/how-to/install/). Have a verified SendGrid sender with a **Mail Send** key, a DigitalOcean token with `function:admin` permission, and an OpenAI key with quota for `gpt-4.1-mini` ready:

```bash
doctl auth init
doctl serverless install
doctl serverless namespaces create --label grace-local-ai --region nyc1
bash scripts/configure-local-services.sh --deploy-function
```

The namespace command is for first use; on later runs use `doctl serverless connect grace-local-ai`. Each deployment creates a new Function access token and updates Minikube; the Function holds the OpenAI key.

</details>

**Open Grace.** Run this command and keep the terminal open; it prints the local URL after `/health/ready` succeeds:

```bash
bash scripts/open-local-grace.sh
```

1. **Register.** Open the printed URL. Use `learner@example.test` with code `123456` for demo signup, or use an email address you control to verify SendGrid delivery.
2. **Grade an answer.** Open **French Basics**, select **Bonjour** for question 1, confirm **Correct**, and select **Next**.
3. **Resume practice.** Open the same URL in a private browser window, sign in with the same credentials, and select **Continue**. Question 2 should open with question 1 still marked correct.
4. **Upload a paper.** Save a copy of `examples/french-basics.json` with `title` changed to `Upload check`, upload it under **Upload a paper**, and confirm it opens under **My papers**.
5. **Check AI (optional).** Select **Generate a paper** for one question, open it, submit an answer, and select **Explain** to verify the explanation appears.

<details>
<summary>Optional: verify that progress survives a database Pod replacement</summary>

Leave **French Basics** on question 2, press **Ctrl+C** in the Grace terminal, and run:

```bash
k -n grace delete pod db-0
k -n grace rollout status statefulset/db --timeout=5m
bash scripts/open-local-grace.sh
```

Open the printed URL in a fresh browser session, sign in, and open **French Basics**. Confirm question 2 opens and question 1 still shows as correct.

</details>

<details>
<summary>Run a local code change</summary>

After editing the application, press **Ctrl+C** in the Minikube terminal, rebuild the image from the repository root, restart the Pods, and reopen Grace:

```bash
minikube -p "$GRACE_PROFILE" image build -t grace:local .
k -n grace rollout restart deployment/app
bash scripts/open-local-grace.sh
```

</details>

<details>
<summary>Check the running application from a terminal</summary>

Keep the Minikube terminal open, open a second terminal in the repository root, and paste the local Grace URL at the prompt. Expect HTTP 200 from `/health/ready` and HTTP 401 from `/api/auth/me` (no session cookie), followed by public route checks via `tests/smoke.py`:

```sh
printf 'Local Grace URL: '
read -r BASE_URL
curl -i "$BASE_URL/health/ready"
curl -i "$BASE_URL/api/auth/me"
python3 tests/smoke.py "$BASE_URL"
```

</details>

<details>
<summary>Run the automated tests (optional)</summary>

Install stable Rust/Cargo for backend tests and Node.js 24/npm for frontend and AI Function tests, then run from the repository root:

```sh
(cd backend && cargo test --locked)
(cd frontend && npm ci && npm run lint && npm run build)
node --test tests/generate-paper.cjs
```

</details>

## 8. Deployment Information

Live URL: <https://146-190-191-107.sslip.io>

Opening it in a signed-out browser loads the "Welcome back" sign-in page. Grace runs on DigitalOcean Kubernetes and redeploys on pushes to `dev`.

## 9. Video Demo

Watch the 2-minute 27-second walkthrough on DigitalOcean Kubernetes:

- [Grace Demo Video (`grace-demo-final.mp4`, Google Drive)](https://drive.google.com/file/d/1Vkab8WXXtig-T6ZOQz9y0AAOQfbm25wX/view?usp=drivesdk)

The walkthrough opens `https://146-190-191-107.sslip.io`, signs in as `grace_test`, submits an answer for immediate grading, requests an AI explanation via DigitalOcean Functions, and demonstrates the DOKS operations dashboard: cluster topology, PostgreSQL PVC persistence across a Pod restart, HPA scaling (2 to 5 Pods), request logs, and Prometheus metrics.

## 10. AI Assistance & Verification (Summary)

### 10.1 Overview

We used AI in architecture, implementation, and documentation:

- **Architecture exploration.** AI reduced the time needed to prototype alternatives before we committed, such as comparing Docker Swarm and Kubernetes ([see §10.2](#102-architecture-exploration)).
- **Documentation.** As the code changed, AI helped maintain local technical notes recording what each merge added so teammates and other agents could follow how new code worked.
- **Implementation and debugging.** AI helped scaffold React calls for team-defined Rust APIs and identify an Explain timeout mismatch. Frontend checks, integration tests, and manual browser tests supported verification; [PR #40](https://github.com/Liyourong/grace/pull/40) records the timeout fix and its checks ([AI interaction](ai-session.md#211-session-explain-timeout-and-error-handling)).

In long sessions, earlier decisions could drop out of context and cause drift. AI also tended to agree with our first design even when another option deserved a closer look. Deployment testing showed another limit: a guide that works on one machine can leave host assumptions untested ([see §10.3](#103-a-limitation-of-the-ai-assisted-deployment-guide)).

### 10.2 Architecture Exploration

#### Initial Team Reasoning

Our initial idea targeted the custom-exercise gap from §2. We started with two hypotheses: a JSON schema would let learners write exercises outside the app, and Docker Swarm would be the simplest orchestrator since our MVP already ran on Docker Compose. That raised one open question: which orchestrator is more practical on DigitalOcean once persistent PostgreSQL storage, autoscaling, and scheduled backups are required?

#### Exploration and Evaluation

We checked these hypotheses through team discussion, local MVP persistence tests (confirming a Compose volume preserved PostgreSQL records across restarts), and side-by-side AI-built Swarm and Kubernetes demos:

<p align="center">
  <a href="assets/orchestration-decision-flow.png"><img src="assets/orchestration-decision-flow.png" alt="Orchestration decision flow" width="640"></a>
</p>

<p align="center"><em>Figure 10.1. Orchestration platform evaluation and decision flow.</em></p>

| Dimension | AI Demo A: Docker Swarm | AI Demo B: Kubernetes (`minikube` / DOKS) |
| :--- | :--- | :--- |
| **Initial Setup** | Directly reuses `docker-compose.yml` | More YAML upfront (`Deployment`, `Service`, `PVC`) |
| **PostgreSQL Storage** | Must pin DB to one node (`node.role == manager`) or a rescheduled container mounts an empty local disk | Reattaches volumes across restarts via `do-block-storage` CSI and `PersistentVolumeClaims` |
| **Auto-Scaling** | No built-in autoscaler; needs custom scripts calling `docker service scale` | Built-in CPU/memory scaling via `HorizontalPodAutoscaler` |
| **Backups** | Host crontab tied to one machine | Cluster `CronJob` and `Secret` running `pg_dump` |

Although AI pointed out Swarm's fast initial setup, comparing both demos showed Swarm needed custom workarounds for volume failover, scaling, and backups. We dropped Swarm and chose Kubernetes (`minikube` locally, DOKS in production).

### 10.3 A limitation of the AI-assisted deployment guide

When we first tried the AI-assisted local deployment guide, Pods rolled out cleanly yet Grace would not open in a browser. Rollout readiness alone did not prove local reachability. Revising the guide with Codex, we updated `scripts/open-local-grace.sh` to pick a free port, configure allowed origins for that address, and verify `/health/ready` through the port-forward before printing the URL.

Clean-checkout agent tests verified the fix on macOS: with ports 8090 to 8092 occupied, the script picked port 8093, and a fresh browser session confirmed question 2 reopened with question 1 still marked correct. A separate Ubuntu container test stopped at `docker info` because no Docker daemon was running, exposing a gap in the Linux instructions and leaving first-time native Linux setup unverified ([deployment test record](ai-session.md#221-session-reproducing-the-local-deployment)).

## 11. Individual Contributions

### 11.1 Liyourong Wang: Architecture, Deployment, and Observability

Liyourong led architecture, shared module interfaces, and DOKS deployment, including the CI/CD pipeline, release verification, rollback checks, monitoring dashboard, and HPA demonstrations. Liyourong contributed to AI quiz generation, prepared the presentation introduction, and integrated the final report's architecture, technical sections, and deployment verification.

Representative work: [PR #8](https://github.com/Liyourong/grace/pull/8), [PR #27](https://github.com/Liyourong/grace/pull/27), [PR #36](https://github.com/Liyourong/grace/pull/36), [PR #39](https://github.com/Liyourong/grace/pull/39), [PR #48](https://github.com/Liyourong/grace/pull/48), [PR #50](https://github.com/Liyourong/grace/pull/50), [PR #51](https://github.com/Liyourong/grace/pull/51).

### 11.2 Yiyun Mao: Paper Management, Validation, and Backups

Yiyun implemented JSON validation, preserved question identifiers, and integrated normalized accepted-answer validation, backed by unit and HTTP tests. Yiyun developed the PostgreSQL backup CronJob, Spaces retention scripts, and recovery runbook, prepared the remaining presentation sections and live demonstration, added the final video walkthrough, and improved the development guide and generation error handling. Yiyun also reviewed and revised the final report in PR #52.

Representative work: [PR #21](https://github.com/Liyourong/grace/pull/21), [PR #23](https://github.com/Liyourong/grace/pull/23), [Backup implementation](https://github.com/Liyourong/grace/commit/4bf627788cad57efc3eacb0de5a67784fb3eaa90), [PR #47](https://github.com/Liyourong/grace/pull/47), [PR #49](https://github.com/Liyourong/grace/pull/49), [PR #52](https://github.com/Liyourong/grace/pull/52).

### 11.3 Minwen Chen: Authentication and Access Control

Minwen implemented registration and password authentication with input validation, Argon2id hashing, and database-backed sessions. Minwen integrated SendGrid verification, resend restrictions, frontend verification, secret configuration, and integration-test setup. Minwen established the final report structure and documented user workflows, development setup, and deployment information.

Representative work: [PR #20](https://github.com/Liyourong/grace/pull/20), [PR #32](https://github.com/Liyourong/grace/pull/32), [PR #45](https://github.com/Liyourong/grace/pull/45).

### 11.4 Xinyu Liu: Grading, Practice Progress, and AI Integration

Xinyu implemented Unicode normalization, deterministic grading for all three question types, feedback handling, and revision-based optimistic concurrency control for cross-device practice. Xinyu integrated AI explanations through DigitalOcean Functions with retry controls and stale-response suppression, increased the Explain timeout from 12 to 30 seconds, and added diagnostic logging. Verification included Rust unit tests, HTTP integration and two-session regression tests, and manual checks. Xinyu drafted the project plan, refined the proposal, and prepared the report's motivation, objectives, team information, and contribution sections.

Representative work: [PR #9](https://github.com/Liyourong/grace/pull/9), [PR #11](https://github.com/Liyourong/grace/pull/11), [PR #22](https://github.com/Liyourong/grace/pull/22), [PR #24](https://github.com/Liyourong/grace/pull/24), [PR #25](https://github.com/Liyourong/grace/pull/25), [PR #33](https://github.com/Liyourong/grace/pull/33), [PR #35](https://github.com/Liyourong/grace/pull/35), [PR #40](https://github.com/Liyourong/grace/pull/40), [PR #46](https://github.com/Liyourong/grace/pull/46).

### 11.5 Shared Contributions

The team collaborated on frontend improvements, monitoring, deployment integration, and documentation. Liyourong and Xinyu jointly contributed to AI quiz generation ([PR #37](https://github.com/Liyourong/grace/pull/37), [PR #38](https://github.com/Liyourong/grace/pull/38), [PR #39](https://github.com/Liyourong/grace/pull/39)).

## 12. Lessons Learned and Concluding Remarks

### 12.1 Our first end-to-end cloud deployment

Grace was our team's first experience taking a cloud service from local development to a public release. We packaged the application with Docker, ran it alongside PostgreSQL locally, and deployed it on DigitalOcean Kubernetes. Opening Grace through its public IP address made that work tangible. A learner could open a browser, create a paper, and submit an answer without installing any of our tools. Once someone could use Grace that way, we had a responsibility to keep their work safe the next time we deployed.

### 12.2 What we learned from a question we had missed

The four of us brought different perspectives to Grace, and AI helped us explore ideas early. During the proposal review, our TA, Yiren Zhao, asked what would happen if a learner updated the same paper from two devices. Our team and our AI agents had both assumed that the learner would finish on one device before continuing on the other. We had overlooked the laptop tab that might still be open after the learner moved to their phone. We thank Yiren for that question. It changed how we defined a successful save and led us to test whether an older tab could overwrite newer progress.

### 12.3 Choosing what to build

We thank Professor Chen for teaching us a wide range of cloud technologies and for the thoughtful feedback throughout the course. One question stayed with us. How much complexity could we justify for learners who wanted to practice for a few minutes and pick up where they left off? Professor Chen also encouraged us to consider who would read our work. A learner opening Grace needs to know how to resume a paper. A teammate maintaining Grace needs to understand how we protect that learner's progress. Those readers need different details.

For us, learning to make those tradeoffs was the most valuable part of the project. There will always be another technology to try. With four people and a deadline, we had to decide which problems deserved our time, where a simpler design would serve our learners, and what we could responsibly maintain after deployment. We will carry those questions into our next project.
