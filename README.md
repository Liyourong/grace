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

Many language-learning platforms follow fixed curricula that do not match a learner's own exam prep plan or assignment mistakes. Learners who write their own exercises end up switching between separate question sheets, answer keys, and notes. And tracking past mistakes may gets tedious, especially during short study sessions or when switching devices.

Take an example: a student reviewing French relative pronouns has fifteen minutes on a laptop before leaving home, then the student can only use the phone on the Uber. With Grace, the student uploads a custom JSON quiz, gets immediate grading, and resumes at the exact saved question on the phone. AI-generated exercises and on-demand explanations are available when extra practices or clarifications are needed. Grace is introduced to reduce these chores while exploring how cloud computing can support personalized practice across devices.

## 3. Objectives

Grace is designed to support personalized language practice and covers five cloud-engineering objectives:

1. **Persistent learning progress:** Preserve answers, grades, practice positions, and active study time across sessions and devices, while rejecting stale overwrites.
2. **Cloud deployment and scalability:** Run the containerized app on DigitalOcean Kubernetes (DOKS) with request distribution, persistent PostgreSQL storage, and CPU-based autoscaling so it scales smoothly.
3. **Operational reliability:** Make releases and recovery repeatable with automated tests, GitHub Actions CI/CD, health probes, and daily PostgreSQL backups to DigitalOcean Spaces so operations stay consistent.
4. **Personalized practice:** Let authenticated users upload private, validated JSON quizzes on any subject or generate French quizzes with AI for practice.
5. **Immediate feedback:** Grade multiple-choice, translation, and sentence questions consistently with reference answers and optional AI explanations for immediate feedback.

The team verifies these objectives through learner workflows, integration tests, deployment checks, database restart tests, and recorded scaling runs to confirm they work together.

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

As shown in Figure 4.1, user requests follow this pattern. First, user requests reach Caddy, which forwards them to Kubernetes. Then DOKS routes them to a ready Pod for processing and execution. The Pod verifies the session, grades the answer, and returns the result after PostgreSQL commits the answer, grade, and updated position in one transaction. If a quiz question needs to be generated or an answer explanation is needed, Grace will send a request through DigitalOcean’s serverless function. All the traffic mentioned is recorded and forwarded to the monitoring dashboards. Below is the detailed introduction around the system architecture:

### 4.3 Containerization

#### 4.3.1 Design Choice — Package the three modules in one application image

The team kept authentication, papers, and practice in one Pod. So, during a autoscaling event, the entire application scales together. A single Pod can handle an answer submission without network calls between other pods. Kubernetes can therefore scale the entire application with one Deployment and one autoscaler. 

#### 4.3.2 Trade-off — Modules cannot scale independently

Kubernetes scales whole application Pods. If grading load rises while authentication and paper management traffic stays low, each new Pod still runs all three modules. The team therefore cannot add capacity for grading alone.

### 4.4 State Management and Persistent Storage

#### 4.4.1 Design Choice — PostgreSQL with mounted block storage

All application Pods read the same learner records from PostgreSQL. Each learner’s practice position on each paper has a revision number. Grace checks the revision in the transaction that saves the answer, grade, and position. The database stores the latest answer for each question. A PersistentVolumeClaim (PVC) lets a replacement database Pod attach the existing block volume.

#### 4.4.2 Design Trade-off — Reliable data with briefdatabase downtime

A single PostgreSQL instance gives all replicas a consistent record. The volume preserves data across Pod replacement, but learners must wait for PostgreSQL to become ready before they can resume. This problem might introduce risks in delays especially when user activity is high.

### 4.5 Kubernetes Orchestration and Scaling

#### 4.5.1 Design Choice — DigitalOcean Kubernetes with autoscaling

The team chose DigitalOcean Kubernetes (DOKS) for three operations that Grace needs. A Horizontal Pod Autoscaler (HPA) adjusts the number of application Pods according to demand. A PersistentVolumeClaim (PVC) lets a replacement PostgreSQL Pod reattach the existing block volume. A Kubernetes CronJob schedules daily database backups to DigitalOcean Spaces. Kubernetes provides a robust platform for managing and scaling the application, so the team could take advantage of that.

#### 4.5.2 Design Trade-off — More application replicas, more database connections
Docker Swarm offered a shorter path from the team’s Compose prototype. In the Swarm demo, CPU-based scaling required a custom script, PostgreSQL depended on one node’s local disk, and a host scheduled the backups. Kubernetes gave the team a cluster-level mechanism for each task. For a service the size of Grace, there is also a cost with more configuration to write and more components to troubleshoot. The team accepted that cost to avoid maintaining those three operations separately.

### 4.6 Deployment and Release Verification

GitHub Actions runs module, frontend, and function checks. On a push to `dev`, it tests the release image with PostgreSQL in Compose and deploys the tested image to DOKS. It compares the public homepage and frontend files with the image contents. If a rollout check fails after the image change, it attempts to restore the previous image and checks the public homepage.

### 4.7 Monitoring and Observability

The team built the Grace operations dashboard that runs in the Kubernetes cluster. It shows CPU metrics from Prometheus, watches Kubernetes for changes in Pod readiness, and uses application logs to identify which Pod handled each request. It streams updates to the browser and during a scaling run, the team could follow a new Pod from creation to readiness and then identify the first login it served.

### 4.8 External Service Integration

#### 4.8.1 Design Choice — Run AI in a function and grade answers in Rust

Rust grades each answer. A DigitalOcean Function calls OpenAI for paper generation and optional explanations. Grace validates generated papers before saving them. In a function test, a request for two questions produced only one, and the function rejected it.

#### 4.8.2 Design Trade-off — On-demand AI adds an external dependency

A dedicated AI Pod would let the team scale paper generation and answer explanations independently and keep a worker ready for requests. The team would also have to deploy and monitor that worker and reserve cluster resources while it was idle. Grace uses a DigitalOcean Function because learners request AI only when they generate a paper or ask for an explanation. This saves the team from maintaining a separate Kubernetes workload, but gives it less control over startup latency. Each request must also finish within the function’s 50-second limit, which may be a constraint for more complex operations.

## 5. Features

| Feature | How it meets the objective in [§3](#3-objectives) | Core technical requirements demonstrated |
| --- | --- | --- |
| [5.1 Cross-device progress](#51-cross-device-progress-and-study-time) | **1. Persistent learning progress.** Learners resume at their saved question across devices. | PostgreSQL and persistent storage |
| [5.2 Live operations & autoscaling](#52-live-operations-and-autoscaling) | **2. Cloud deployment and scalability.** Operators see new application Pods serve traffic under load. | Kubernetes orchestration, Monitoring and observability, Real-time feedback, Autoscaling and high availability |
| [5.3 Release & recovery](#53-release-reliability-and-data-recovery) | **3. Operational reliability.** Releases are verified before and after rollout, and learner records are backed up daily. | PostgreSQL and persistent storage, CI/CD pipeline, Backup and recovery |
| [5.4 Private paper library](#54-private-paper-library-and-personalized-practice) | **4. Personalized practice.** Learners sign-up using Email verification from sendgrid, and build a private library from uploaded or AI-generated papers under HTTPS protocol. | Serverless integration, Security enhancements, External services |
| [5.5 Grading & explanations](#55-grading-feedback-and-ai-explanations) | **5. Immediate feedback.** Learners get deterministic grades on submission and optional AI explanations. | Serverless integration, External services |

### 5.1 Cross-Device Progress and Study Time

In Figure 5.1, the learner selects **Continue** on a phone while the same paper is open on a laptop. Both devices show question 2 at revision 7. The phone saves question 3 first, advancing the revision to 8. When the laptop tries to save question 1 with revision 7, Grace rejects the stale update, keeps question 3, and automatically reloads the latest position on the laptop.

<p align="center">
  <a href="assets/cross-device-progress.svg"><img src="assets/cross-device-progress.svg" alt="Cross-device revision conflict" width="640"></a>
</p>

<p align="center"><em>Figure 5.1. Two devices share one practice position.</em></p>



### 5.2 Live Operations and Autoscaling

In Figure 5.2, two application Pods serve logins on Minikube until average CPU reaches above the 70% HPA target. Kubernetes adds Pods, and the Service routes traffic to them once they pass readiness. After load stopped and cooldown ended, the deployment returned to two Pods.

<p align="center">
  <a href="assets/login-autoscaling.svg"><img src="assets/login-autoscaling.svg" alt="Minikube HPA autoscaling" width="640"></a>
</p>

<p align="center"><em>Figure 5.2. New Pods serve logins in Minikube.</em></p>

The Grace DevOps dashboard in Figure 5.3 shows two ready application Pods on DOKS. It streams cluster topology and Pod readiness updates through Server-Sent Events (`EventSource`). Its request logs show when each new Pod first serves a learner. In the [DOKS demonstration](#9-video-demo), Grace scaled from two application Pods to five.

<p align="center">
  <a href="assets/devops-dashboard-topology.png"><img src="assets/devops-dashboard-topology.png" alt="Grace DevOps dashboard showing one ready application Pod on each of two DOKS worker nodes" width="640"></a>
</p>

<p align="center"><em>Figure 5.3. Two ready application Pods on DOKS.</em></p>

### 5.3 Release Reliability and Data Recovery

Figure 5.4 shows both GitHub Actions jobs passing for a `dev` release: `verify` tests the built image, and `deploy` confirms the commit is still current, updates DOKS, and checks the live frontend files learners receive. In the [DOKS video](#9-video-demo), a replacement PostgreSQL Pod reattached the existing volume and the learner reopened the saved answer after the restart. This verifies volume persistence, not restoration from a backup archive.

Daily at 05:00 Toronto time, the [PostgreSQL backup CronJob](k8s/doks/backup.yaml) uploads a compressed archive to DigitalOcean Spaces and verifies the upload before deleting archives older than seven days. The [backup and restore runbook](k8s/doks/README.md) shows how to restore an archive into an empty database and check a learner's paper, answer, and practice position there.

<p align="center">
  <a href="assets/feature-release.png"><img src="assets/feature-release.png" alt="GitHub Actions release jobs" width="640"></a>
</p>

<p align="center"><em>Figure 5.4. GitHub Actions verifies and deploys the release.</em></p>

### 5.4 Private Paper Library and Personalized Practice

The user first access the Grace service under HTTPS connections. During their first visit, users create the account using a six-digit code in their email inboxes sent by SendGrid. Learners can upload JSON papers on any subject that fits the supported question formats, or generate papers as per their needs. Both paths run the same validator before storage. Figure 5.5 shows an upload rejected for an invalid option, a repeated question ID, and a missing answer list.

Paper ownership always comes from the signed-in session. In tests, an uploaded file naming a different owner still belonged to the uploader, a second learner received HTTP 404, and deleting a folder kept its papers, saved answers, and practice positions intact.

<p align="center">
  <a href="assets/feature-paper-validation.png"><img src="assets/feature-paper-validation.png" alt="Paper upload validation errors" width="640"></a>
</p>

<p align="center"><em>Figure 5.5. Grace flags three errors in an uploaded paper.</em></p>

### 5.5 Grading, Feedback, and AI Explanations

Grace grades option IDs and compares normalized text with accepted answers, withholding answer keys until submission. Normalization can treat accent differences as equivalent, while valid alternatives outside the key may be rejected. Learners review their original answer, grade, reference answer, and feedback. Figure 5.6 shows a correction.

After access checks, **Explain** sends the question, saved answer, grade, and reference answer to the Function. The frontend ignores stale responses after edits or navigation; failures permit retries without changing the saved grade.

<p align="center">
  <a href="assets/feature-grading.png"><img src="assets/feature-grading.png" alt="Graded answer feedback" width="640"></a>
</p>

<p align="center"><em>Figure 5.6. Correcting an answer keeps the answered count at one.</em></p>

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

If no email arrives, check spam, wait a minute, and choose **Resend code**. 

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

The team used AI in architecture, implementation, and documentation:

- **Architecture exploration.** AI reduced the time needed to prototype alternatives before the team committed, such as comparing Docker Swarm and Kubernetes ([see §10.2](#102-architecture-exploration)).
- **Documentation.** As the code changed, AI helped maintain local technical notes recording what each merge added so teammates and other agents could follow how new code worked.
- **Implementation and debugging.** AI helped scaffold React calls for team-defined Rust APIs and identify an Explain timeout mismatch. Frontend checks, integration tests, and manual browser tests supported verification; [PR #40](https://github.com/Liyourong/grace/pull/40) records the timeout fix and its checks ([AI interaction](ai-session.md#211-session-explain-timeout-and-error-handling)).

In long sessions, earlier decisions could drop out of context and cause drift. AI also tended to agree with the team’s first design even when another option deserved a closer look. Deployment testing showed another limit: a guide that works on one machine can leave host assumptions untested ([see §10.3](#103-a-limitation-of-the-ai-assisted-deployment-guide)).

### 10.2 Architecture Exploration

#### Initial Team Reasoning

The team’s initial idea targeted the custom-exercise gap from §2. The team started with two hypotheses: a JSON schema would let learners write exercises outside the app, and Docker Swarm would be the simplest orchestrator since its MVP already ran on Docker Compose. That raised one open question: which orchestrator is more practical on DigitalOcean once persistent PostgreSQL storage, autoscaling, and scheduled backups are required?

#### Exploration and Evaluation

The team checked these hypotheses through team discussion, local MVP persistence tests (confirming a Compose volume preserved PostgreSQL records across restarts), and side-by-side AI-built Swarm and Kubernetes demos:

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

Although AI pointed out Swarm's fast initial setup, comparing both demos showed Swarm needed custom workarounds for volume failover, scaling, and backups. The team dropped Swarm and chose Kubernetes (`minikube` locally, DOKS in production).

### 10.3 A limitation of the AI-assisted deployment guide

When the team first tried the AI-assisted local deployment guide, Pods rolled out cleanly yet Grace would not open in a browser. Rollout readiness alone did not prove local reachability. Revising the guide with Codex, the team updated `scripts/open-local-grace.sh` to pick a free port, configure allowed origins for that address, and verify `/health/ready` through the port-forward before printing the URL.

Clean-checkout agent tests verified the fix on macOS: with ports 8090 to 8092 occupied, the script picked port 8093, and a fresh browser session confirmed question 2 reopened with question 1 still marked correct. A separate Ubuntu container test stopped at `docker info` because no Docker daemon was running, exposing a gap in the Linux instructions and leaving first-time native Linux setup unverified ([deployment test record](ai-session.md#221-session-reproducing-the-local-deployment)).

### 10.4 Summary

With the time AI saved, the team could try things that would otherwise have been out of reach, including building two deployments to test an architecture decision. However, working with AI also added to the team’s workload because members had to verify the code, configurations, and documentation it produced. The team documented these interactions and its verification steps in [ai-session.md](ai-session.md).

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

### 12.1 The team’s first end-to-end cloud deployment

Grace was the team’s first experience taking a cloud service from local development to a public release. The team packaged the application with Docker, ran it alongside PostgreSQL locally, and deployed it on DigitalOcean Kubernetes. Opening Grace through its public IP address made that work tangible. A learner could open a browser, create a paper, and submit an answer without installing any of the team’s tools. Once someone could use Grace that way, the team had a responsibility to keep their work safe during the next deployment.

### 12.2 What the team learned from a question it had missed

The four team members brought different perspectives to Grace, and AI helped them explore ideas early. During the proposal review, the team’s TA, Yiren Zhao, asked what would happen if a learner updated the same paper from two devices. The team and its AI agents had both assumed that the learner would finish on one device before continuing on the other. The team had overlooked the laptop tab that might still be open after the learner moved to their phone. The team thanks Yiren for that question. It changed how the team defined a successful save and led the team to test whether an older tab could overwrite newer progress.

### 12.3 Choosing what to build

The team thanks Professor Chen for teaching its members a wide range of cloud technologies and for the thoughtful feedback throughout the course. One question stayed with the team. How much complexity could the team justify for learners who wanted to practice for a few minutes and pick up where they left off? Professor Chen also encouraged the team to consider who would read its work. A learner opening Grace needs to know how to resume a paper. A teammate maintaining Grace needs to understand how the team protects that learner's progress. Those readers need different details.

For the team, learning to make those tradeoffs was the most valuable part of the project. There will always be another technology to try. With four people and a deadline, the team had to decide which problems deserved its time, where a simpler design would serve its learners, and what it could responsibly maintain after deployment. The team will carry those questions into its next project.
