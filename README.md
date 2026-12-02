# Grace: Final Report

## 1. Team Information

Grace was developed by a four-member team for ECE1779 — Introduction to Cloud Computing, Fall 2026, at the University of Toronto.

| Full Name | Student Number | Email | Primary Role |
| --- | --- | --- | --- |
| Liyourong Wang | 1007867541 | liyourong.wang@mail.utoronto.ca | System Architect and Cloud Infra |
| Yiyun Mao | 1007302401 | yiyun.mao@mail.utoronto.ca | Paper Management, Validation, and Database Backups |
| Minwen Chen | 1008029045 | minwen.chen@mail.utoronto.ca | Authentication and Access Control |
| Xinyu Liu | 1012848536 | xinyul.liu@mail.utoronto.ca | Grading, Progress Tracking, and AI Integration |

## 2. Motivation

Language learners work toward specific goals, such as preparing for a proficiency exam, reviewing mistakes from assignments, or improving a particular grammar skill. Many learning platforms organize practice around predefined curricula, which may not align with learners' own study materials. Learners who prepare their own exercises often switch between question sheets, reference answers, and notes to check their work and track progress. Revisiting the same questions and keeping track of previous mistakes can require additional manual effort, especially when studying in short sessions or switching between devices.

Consider a student preparing for a French exam who wants to review relative pronouns. The student has collected exercises from class and previous mistakes but only has fifteen minutes to study before leaving home. After completing several questions on a laptop, the student wants to continue on a phone later without searching for the last completed question or checking earlier answers again. With Grace, the student can upload a custom quiz, receive immediate feedback, and resume from the saved position on another device. AI-generated exercises and on-demand explanations provide support when the student needs more practice or clarification.

Our team chose this project because it addresses a practical learning problem while exploring how cloud computing can support continuous, personalized learning. By keeping exercises, submitted answers, and progress together in an accessible service, Grace reduces the administrative effort associated with self-directed practice. Learners can spend more time understanding their mistakes and developing their skills rather than managing their study materials and records.

## 3. Objectives

Grace aims to deliver a personalized learning service while demonstrating practical cloud computing techniques. The project has five objectives:

1. **Personalized practice:** Support independent learning by allowing authenticated users to upload private, validated JSON quizzes on any subject or generate French practice quizzes with AI.
2. **Immediate feedback:** Provide consistent grading for multiple-choice, translation, and sentence questions, with feedback and optional AI explanations.
3. **Persistent learning progress:** Preserve submitted answers, grading results, practice positions, and study time across sessions and devices, while preventing outdated updates from overwriting newer progress.
4. **Cloud deployment and scalability:** Deploy the containerized application on DigitalOcean Kubernetes and demonstrate request distribution, persistent database storage, and CPU-based application scaling.
5. **Operational reliability:** Establish repeatable deployment and recovery procedures using automated tests, GitHub Actions, health checks, and scheduled PostgreSQL backups to DigitalOcean Spaces.

These objectives are assessed through learner workflows, integration tests, deployment checks, database persistence demonstrations, and recorded scaling experiments.

## 4. Technical Stack

### 4.1 Technology Overview

| Layer | Technology and role |
| --- | --- |
| Browser | **React and TypeScript** display papers, submit answers, and show saved progress. |
| Web entry | **Caddy** manages the HTTPS certificate and forwards requests to the application Service. |
| Application | **Rust, Axum, and Tokio** serve the frontend and handle account, paper, and practice requests. |
| Data and storage | **PostgreSQL 17** holds shared records. **Docker volumes** and **DigitalOcean block storage** preserve data in the local and cloud deployments, respectively. |
| Containers and orchestration | **Docker** builds the image. **Docker Compose** runs local tests. **Kubernetes** runs on Minikube for rehearsals and on DigitalOcean Kubernetes (DOKS) for the live service. |
| Build and release | **GitHub Actions** tests the image. **DigitalOcean Container Registry** stores it. **Kustomize** sets the release image in the deployment configuration. |
| Scaling and monitoring | The **Horizontal Pod Autoscaler (HPA)** uses Kubernetes resource metrics to adjust replicas. **Prometheus** collects cluster and application metrics. |
| Email verification | **SendGrid** delivers registration codes. |
| AI services | A **Node.js** function on **DigitalOcean Functions** calls **OpenAI** to generate French papers and explain saved answers. |
| Database backup | A **Kubernetes CronJob** runs `pg_dump` and sends a private archive to **DigitalOcean Spaces**. |

### 4.2 Cloud Architecture and Implementation

![Grace deployment. Browser requests pass through Caddy and the application Service to a ready Rust Pod. All application Pods share PostgreSQL and its persistent volume.](assets/grace-deployed-architecture.png)

*Figure 1. Grace on DOKS. Solid arrows show the practice and storage paths. Dashed arrows show supporting operations.*

When a learner submits an answer, Caddy forwards the request to the application Service. The Service routes it to a ready application Pod. The Pod identifies the learner from the session and reads the question from that learner's paper. The practice module grades the answer. One database transaction saves the answer, grade, and practice position. Only after the transaction commits does the browser receive the result.

#### 4.2.1 Containerization and Local Development

##### Design Choice

We kept authentication, papers, and practice in one Rust application. We used Docker Compose to run the application with PostgreSQL during development and integration tests.

The Docker build compiles the Rust executables and builds the React frontend in separate stages. The final image contains the executables and frontend files and runs as an unprivileged user. Compose starts the application after PostgreSQL passes its health check. One integration test uploads a paper, submits a wrong answer, corrects it, and checks that the answered count stays at one.

##### Design Trade-off — One release, shared scaling

Separate module owners could test their work together and release one application image. A change to one module requires a release of the whole application. Adding capacity for grading also adds replicas of the authentication and paper modules.

#### 4.2.2 State Management and Persistent Storage

##### Design Choice

We used one PostgreSQL instance for shared state. We gave each learner's progress on each paper a revision number. The server checks this number in the same transaction that saves the answer, grade, and practice position.

In the integration test, two sessions submitted position changes from the same revision. One received HTTP 200 (success). The other received HTTP 409 (conflict). A later answer with an old revision also failed. A fresh read confirmed that the saved answer, grade, and practice position were intact.

A PersistentVolumeClaim (PVC) lets a replacement PostgreSQL Pod attach the existing block volume. In the DOKS demonstration, the learner could reopen the saved answer after the database Pod restarted. A separate CronJob exports the database to Spaces for archive recovery.

##### Design Trade-off — Persistent data, brief database downtime

A single database gives every application replica the same current record. A stale device must reload that record before it can save again. The volume preserves records during a Pod restart, but database access pauses until PostgreSQL is ready. The daily archive provides a separate recovery point.

#### 4.2.3 Kubernetes Orchestration and Scaling

##### Design Choice

We selected Kubernetes for orchestration and DigitalOcean for the live deployment. Docker Swarm offered a shorter path from our Compose prototype. With Kubernetes, we could manage storage through a PVC, scale the application through the HPA, and schedule backups through a CronJob. Fly.io was the other provider permitted by the course. Our prototype already ran on DigitalOcean, so DOKS let us build on that deployment and use DigitalOcean block storage, Functions, and Spaces in one region.

A Deployment manages two to five application replicas. The autoscaler targets 70% of the CPU requested by the application Pods. Before a new Pod receives traffic, its readiness check must complete a PostgreSQL query within two seconds. If one application Pod restarts, the Service can route requests to the other ready Pods. Caddy has one replica, so a gateway restart can still interrupt public access.

##### Design Trade-off — More application replicas, more database connections

Kubernetes added configuration and troubleshooting work. Keeping the deployment on DigitalOcean also ties parts of the release process to that provider, including registry access and volume provisioning. At runtime, each extra application Pod opens a connection pool against the same database. In a Minikube test at 15 scheduled practice workflows per second, the peak sampled connection count rose from three with two fixed Pods to eight with autoscaling. Both runs peaked at one active database session, and five-second samples showed no lock waits. Section 5.2 compares completion rates and answer times at both loads.

#### 4.2.4 Deployment and Release Verification

##### Design Choice

We verify the release at two points. The pipeline tests the image with PostgreSQL before deployment. It then checks what a learner receives through the public HTTPS endpoint.

GitHub Actions runs Rust unit tests, frontend checks, and function tests. On a push to `dev`, the release job tests the registry image in Compose and deploys it to DOKS. After the rollout, it compares the public homepage and frontend files with the files from that image. If an application rollout check fails after the image change, the job attempts to restore the previous image and verifies the public homepage.

##### Design Trade-off — A second image test adds release time

Testing the registry image adds a second Compose run to the release. It lets the team catch an image or packaging error before the rollout. An image rollback restores application code. It can recover service only if that code still works with the deployed database schema.

#### 4.2.5 Monitoring and Observability

##### Design Choice

We combined Kubernetes readiness events, Prometheus metrics, and per-request logs to determine whether new Pods actually served learners.

In one Minikube rehearsal, the application grew from two ready Pods to four. Readiness events showed when each Pod became available. CPU readings showed what triggered scaling. The next ten logins all succeeded. The original Pods handled five and one. Each new Pod handled two. For an answer submission, an operator can use its trace identifier to inspect question lookup, grading, and the database transaction.

##### Design Trade-off — Pod-level visibility depends on cluster availability

An in-cluster dashboard can show which Pod handled a request, but a cluster outage also takes the dashboard offline. An external HTTPS readiness probe gives the operator a separate view of service availability.

#### 4.2.6 External Service Integration

##### Design Choice

We kept grading in the Rust application and used a DigitalOcean Function for AI generation and explanations. The application validates each generated paper before it enters a learner's library.

The function requests a candidate paper from OpenAI. The application checks the result against the upload rules and the requested question count and types. In one function test, the request specified two questions and the simulated model returned one. The function rejected the result.

##### Design Trade-off — On-demand AI adds an external dependency

An AI request adds an external network call and can time out. For an explanation, Grace reads the saved answer and grade, then releases the database connection before calling the function. A learner can retry a failed explanation and continue practice with the original grade.

## 5. Features

### Overview

| Feature | How it meets the project objective in §3 | Course requirement demonstrated |
| --- | --- | --- |
| 5.1 Cross-device progress | **3. Persistent learning progress.** A learner resumes at the saved question. A stale device cannot overwrite it, and overlapping sessions count study time once. | 1. PostgreSQL and persistent storage |
| 5.2 Live operations and autoscaling | **4. Cloud deployment and scalability.** Under load, Kubernetes adds application Pods. The operator can see when a new Pod starts serving requests. | 1. Orchestration approach: Docker Swarm or Kubernetes<br>2. Monitoring and observability<br>3. Real-time functionality<br>4. Auto-scaling and high availability |
| 5.3 Release and recovery | **5. Operational reliability.** Each release checks what the public site serves. Learner records survive a database Pod restart, and daily archives provide recovery points. | 1. PostgreSQL and persistent storage<br>2. CI/CD pipeline<br>3. Backup and recovery |
| 5.4 Private paper library | **1. Personalized practice.** A learner can use their own material or request French exercises for a chosen topic. Both paths produce a validated paper in that learner's library. | 1. Serverless integration<br>2. Security enhancements<br>3. Integration with external services |
| 5.5 Grading and explanations | **2. Immediate feedback.** The learner receives a grade as soon as the answer is saved. They can request an explanation or keep practicing with the saved result. | 1. Serverless integration<br>2. Integration with external services |

### 5.1 Cross-Device Progress and Study Time

In Figure 5.1, a learner leaves a paper open on a laptop and selects **Continue** on a phone. Both devices show question 2. Both have read revision 7, the version number Grace uses to track changes to this learner’s progress on this paper.

The first arrow shows the phone saving question 3. The phone sends revision 7 with the request. It matches the revision in PostgreSQL, so Grace saves question 3 and advances the revision to 8. The next arrow shows the learner selecting question 1 on the laptop. The laptop still sends revision 7. Grace keeps question 3 because the revisions differ. The final arrow shows the laptop reloading question 3 at revision 8. Earlier answers and grades remain available on both devices.

<p align="center">
  <a href="assets/cross-device-progress.svg"><img src="assets/cross-device-progress.svg" alt="The phone saves question 3. The laptop later tries to save question 1 with an older revision, then reloads the phone’s saved position." width="640"></a>
</p>

*Figure 5.1. Two devices save a practice position on the same paper.*

The Overview also shows one study time total for the learner. Grace pauses the timer when the practice tab loses focus or the learner leaves the page. It stops counting after two minutes without input. PostgreSQL merges overlapping study intervals for each account. In an integration test, one account reported 15 seconds on one interval and 10 seconds on another. The intervals overlapped by five seconds, so the total was 20 seconds. Sending the first interval again kept the total at 20 seconds. A second account’s total stayed at zero.

### 5.2 Live Operations and Autoscaling

Figure 5.2 follows a login test on Minikube. At first, the Service sends logins to two ready application Pods. As more logins arrive, average CPU use reaches 110% of the CPU requested by the application Pods. The Horizontal Pod Autoscaler (HPA) has a target of 70%. It increases the desired replica count, and Kubernetes starts more Pods.

The new Pods must pass the readiness check before the Service can send them traffic. The final arrow shows what happened once four Pods were ready. All ten logins in the next batch succeeded. The request logs showed that each new Pod handled two of them. After the load stopped and the cooldown ended, the application returned to two Pods.

<p align="center">
  <a href="assets/login-autoscaling.svg"><img src="assets/login-autoscaling.svg" alt="The Service routes logins to two ready Pods. CPU rises above target. Kubernetes adds Pods, and both new Pods handle logins after they pass the readiness check." width="640"></a>
</p>

*Figure 5.2. From CPU load to the first logins served by the new application Pods in Minikube.*

An operator can follow the same sequence on the live dashboard. Cluster events show when a Pod becomes ready. Request logs identify the Pod that handled a login. In a separate DigitalOcean Kubernetes (DOKS) demonstration, the dashboard showed the application scaling from two Pods to five. [View the DOKS dashboard with two ready Pods](assets/feature-live-operations.png).

### 5.3 Release Reliability and Data Recovery

GitHub Actions checks changes before a release. It runs module and function tests, then starts the built application with PostgreSQL in Docker Compose for integration tests. After a push to `dev`, the deployment job checks that the commit is still current. It deploys the tested registry image, waits for ready replicas, and compares the public frontend files with the files in the image. If an application rollout check fails after the image change, the job attempts to restore the previous image and checks the public homepage.

The DOKS video demonstrates recovery after a database Pod restart. The replacement Pod used the existing block volume, and the learner could open the saved answer again.

Grace also keeps a recovery copy outside the cluster. Each day at 05:00 Toronto time, a CronJob runs `pg_dump` and uploads a private archive to DigitalOcean Spaces. After it verifies the upload, the job removes archives older than seven days. The recovery runbook describes a separate check for these archives. It instructs the operator to restore an archive into an empty database, connect a test instance of Grace, and verify an existing learner's paper, answer, and practice position.

<p align="center">
  <a href="assets/feature-release.png"><img src="assets/feature-release.png" alt="GitHub Actions shows successful verify and deploy jobs for a push to dev." width="640"></a>
</p>

*Figure 5.3. GitHub Actions run #42 processed commit `1118ece` on `dev`. The verify job took 2 min 34 s. The deploy job then completed in 1 min 2 s.*

### 5.4 Private Paper Library and Personalized Practice

Each learner has a private paper library. During registration, SendGrid delivers a verification code. Grace creates the account and its first session when the learner enters the correct code.

A learner with prepared exercises can upload a JSON paper on any subject that fits the supported question formats. A learner who needs new French exercises can select a topic, a question count, and optional question types. Grace sends that request to a DigitalOcean Function. Both paths use the same paper validator before saving. It checks question identifiers, options, and answer keys. For a generated paper, Grace also checks the requested count and types. Once the paper passes these checks, the learner can open it and start practicing.

The signed-in session determines who owns the paper. An integration test uploaded a paper with a different owner identifier in the file. The learner who uploaded it could open it. A second account received HTTP 404 when it requested the same paper. The learner can also move a paper into a folder. Deleting that folder preserves the paper, its saved answers, and its practice position.

<p align="center">
  <a href="assets/feature-paper-validation.png"><img src="assets/feature-paper-validation.png" alt="The upload form lists three validation errors. The learner’s saved paper is visible in the Travel French folder." width="640"></a>
</p>

*Figure 5.4. Grace rejected the sample upload and identified an invalid option, a duplicate question ID, and a missing answer list. The learner’s saved paper remained in the Travel French folder.*

### 5.5 Grading, Feedback, and AI Explanations

For a choice question, Grace compares the selected option with the answer key. For translation and sentence questions, it compares the normalized text with each accepted answer. Grace preserves the original text so the learner can review what they wrote. Before submission, the question response omits the answer key. After submission, Grace shows the grade, reference answer, and feedback. When a learner corrects a wrong answer, the score changes and the answered count stays at one.

The grading rules determine the score. Selecting **Explain** asks the AI to explain a grade that Grace has already saved. Grace checks access to the paper and sends the saved answer, reference answer, and grade to the DigitalOcean Function. If the learner changes questions before the explanation arrives, the browser discards the old response. If the request times out, the learner can retry or continue with the same grade and practice position.

<p align="center">
  <a href="assets/feature-grading.png"><img src="assets/feature-grading.png" alt="The corrected answer has a green check, a reference answer, and feedback. The counter shows one answered and one correct." width="640"></a>
</p>

*Figure 5.5. The learner changed an incorrect answer to the correct choice. Grace still counted one answered question and displayed the explanation from the paper. The learner could then select **Explain** for AI feedback.*

## 6. User Guide

Grace helps you practice French with papers of multiple-choice, translation and sentence questions. Your answers and position are saved to your account.

### 6.1 Register and verify your email

1. Open Grace and choose **Sign up**.
2. Enter a username (3 to 32 letters, digits or underscores), your email and a password (8 to 128 characters), then choose **Send verification code**.

![Registration form](assets/02-register.png)

3. Enter the six-digit code from the email and choose **Verify and create account**. Each code allows five attempts. **Resend code** unlocks after 60 seconds and sends the same code again.

![Code entry](assets/03-verify-code.png)

If no email arrives, check your spam folder, wait a minute and choose **Resend code**. After five wrong codes, choose **Use a different email** and start again.

Your account starts with six starter papers. Sign in with your username and password. Usernames are not case-sensitive, so Alice and alice are the same account. Sessions last seven days, then Grace asks you to sign in again. Use the sign-out icon at the bottom of the sidebar to leave, and the monitor icon beside it to switch themes.

![Overview after registration](assets/04-overview.png)

### 6.2 Open or add a paper

- To open a paper, pick it under **My papers**, or choose **Start practicing** or **Continue** on the Overview.
- To add one, choose **Upload a paper**, pick or drop a `.json` file (1 MiB max), choose **Upload**, then **Start practicing**. The page shows the format: JSON with `format_version` 1, `title` and `questions` (`id`, `type`, `prompt`, answers). Use `examples/french-basics.json` as a template (change `title` to avoid duplicating the starter paper). Each upload creates a new paper.
- To organize papers, use **New folder** and the **⋯** menu beside a paper.

![Paper saved after upload](assets/06-uploaded.png)

### 6.3 Generate a paper with AI

Choose **Generate a paper** and describe the topic and level, such as "A2 French questions about travel". Pick 1 to 10 questions and optionally select question types; leave all types unchecked to let AI choose. Then choose **Generate with AI**, wait up to a minute, and open the result with **Open paper**. Generated papers appear under **My papers**.

![Generate form](assets/07-generate.png)

If generation is unavailable or busy, try again later or ask your DevOps contact.

### 6.4 Submit an answer

For multiple choice, click an option. For translation and sentence questions, type in **Your answer** and press Enter (Shift+Enter adds a line) or click the arrow button. Answers can be up to 2,000 characters. Translation and sentence answers are checked against the paper's accepted answers, so valid alternatives count. Grace immediately shows Correct or Incorrect, the reference answer and a short explanation.

![Graded answer with Explain button](assets/10-feedback.png)

You can edit and resubmit an answer; Grace warns about unsubmitted changes. Move with **Previous**, **Next** or the question numbers. **Finish** shows a summary, and you can review your answers afterwards.

### 6.5 Request an explanation

After an answer is graded, choose **Explain** for a short AI explanation. It appears under **Additional explanation** and never changes your grade. If you edited the answer, submit it first. If you see "Explanation is temporarily unavailable," choose **Retry Explain** later.

### 6.6 Resume on another device

Sign in with the same username and password. The Overview shows **Continue practice** with your latest paper, question number and answered count. Choose **Continue** to return to that question. The Overview also totals your study time, which counts only active practice, and answered questions.

![Overview on a second browser](assets/13-resume-overview.png)

Grace saves your position as you move between questions. If another device changed your progress, Grace asks you to review the latest position and try again.

### 6.7 Features that require DevOps access

Only operator accounts see the **DevOps** sidebar link, which opens `/devops/` with cluster topology, metrics, readiness, logs and load tests. DevOps must also configure SendGrid for verification emails and an AI function for generation and explanations. Without them, those features report as unavailable.

## 7. Development Guide

### 7.1 Prerequisites

- POSIX shell (macOS/Linux Terminal; WSL or Git Bash on Windows), Git, `curl` and Python 3
- Running Docker with Compose v2 (easiest); add `minikube` and `kubectl` for local Kubernetes, or Rust 1.88+, Node.js 22.13+ and running PostgreSQL 16+ without Docker

### 7.2 Repository layout

- `backend/`: Rust API & SQL migrations; `frontend/`: React/Vite SPA; `dashboard/`: DevOps UI; `examples/`: sample papers; `functions/`: AI function; `k8s/`: manifests; `tests/`: tests

### 7.3 Quick start (Docker Compose)

```sh
git clone https://github.com/Liyourong/grace.git && cd grace
docker compose up --build -d --wait
```

Open <http://localhost:8090> (edit `compose.yaml` if port 8090 is taken; first build takes minutes; rerun to rebuild). For local signup without SendGrid, put `DEMO_EMAIL=you@example.com` and `DEMO_CODE=123456` in an untracked `.env`, then run `docker compose up -d`.

### 7.4 Local Kubernetes (Minikube)

```sh
minikube start && minikube addons enable metrics-server
docker build -t grace:local . && minikube image load grace:local
kubectl apply -f k8s/base/namespace.yaml
kubectl -n grace create secret generic grace-db --from-literal=password=grace_local_only
kubectl -n grace create secret generic grace-sendgrid \
  --from-literal=DEMO_EMAIL=you@example.com --from-literal=DEMO_CODE=123456
kubectl apply -k k8s/minikube
kubectl -n grace rollout status statefulset/db deployment/app
kubectl -n grace port-forward svc/app 8090:80
```

Open <http://localhost:8090> (2 `app` pods, HPA 2–5, `db` StatefulSet on a 5 GiB PVC). Clean up with `kubectl delete -k k8s/minikube` (keeps PVC) or `kubectl delete ns grace` (deletes data).

### 7.5 Without Docker

```sh
psql -U postgres -c "CREATE USER grace PASSWORD 'grace_local_only'" \
                 -c "CREATE DATABASE grace OWNER grace"
(cd frontend && npm ci && npm run build)
cd backend
DATABASE_URL=postgres://grace:grace_local_only@localhost:5432/grace \
STATIC_DIR=../frontend/dist APP_ORIGINS=http://localhost:8080 \
DEMO_EMAIL=you@example.com DEMO_CODE=123456 cargo run
```

Open <http://localhost:8080> (Linux: `sudo -u postgres psql`; macOS Homebrew: omit `-U postgres`). After editing `frontend/`, run `npm run build` and refresh (no backend restart; Vite has no proxy).

### 7.6 Environment variables & external credentials

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL connection URL (required) |
| `APP_ORIGINS` | Allowed browser origins (must match URL) |
| `STATIC_DIR`, `PORT` | Frontend dir (default `../frontend`), port (`8080`) |
| `COOKIE_SECURE` | `true` behind HTTPS only |
| `POSTGRES_PASSWORD` | Compose only (default `grace_local_only`) |
| `SENDGRID_API_KEY`, `SENDGRID_FROM_EMAIL` | Verification emails (unset returns `503`) |
| `DEMO_EMAIL`, `DEMO_CODE` | Fixed code for local signup without SendGrid |
| `GRACE_EXPLAIN_URL`, `GRACE_EXPLAIN_TOKEN` | AI function (`functions/` holds `OPENAI_API_KEY`) |
| `GRACE_TEST_PASSWORD_HASH` | Argon2id hash for `grace_test` (escape `$` as `$$` in `.env`) |

Compose loads `.env`; Minikube reads `grace-db` and `grace-sendgrid` Secrets. Never commit secrets. Sign-in, uploads, starter papers, grading and resuming need no external credentials.

### 7.7 PostgreSQL and persistent storage

On startup, Grace applies `backend/migrations` (`0001_init`–`0007_devops`) and creates auth tables automatically. Data persists in Compose volume `pgdata` (`down` keeps it; `down -v` deletes it), Minikube PVC `data-db-0` (survives `kubectl -n grace delete pod db-0`), or your local PostgreSQL directory. Inspect Compose DB via `docker compose exec db psql -U grace -d grace`.

### 7.8 Local tests

Run from repo root (first three need local Rust/Node; use `:8080` without Docker):

```sh
(cd backend && cargo test --locked)                # Rust unit tests
(cd frontend && npm ci && npm run lint && npm run build)
node --test tests/generate-paper.cjs               # AI function contract
python3 tests/smoke.py http://localhost:8090       # Grace must be running
```

CI (`.github/workflows/grace.yml`) runs these on PRs to `dev`. `smoke.py` checks public pages, health and anonymous `401`s; signed-in checks run only in CI.

### 7.9 Confirm startup and workflows

1. `docker compose ps` shows `db` healthy and `app` running (Minikube: `kubectl -n grace get pods,pvc,hpa`); logs end with `grace listening on 0.0.0.0:8080`.
2. `curl -i localhost:8090/health/ready` returns `200`; `curl -i localhost:8090/api/auth/me` returns `401` (`:8080` without Docker).
3. Sign up with `DEMO_EMAIL`/`DEMO_CODE`, answer a starter question, restart (`docker compose down && docker compose up -d` or `kubectl -n grace delete pod db-0`), and confirm the answer persists.

HTTP 403 ("Request origin not allowed") means `APP_ORIGINS` mismatches the browser URL. Stop Compose with `docker compose down` (`-v` deletes data).

## 8. Deployment Information

The live application is at <https://146-190-191-107.sslip.io>.

Open it in a signed-out browser. The Grace "Welcome back" sign-in page should load. Grace runs on DigitalOcean Kubernetes and is redeployed on each push to `dev`.

## 9. Video Demo

Watch the 2-minute 27-second walkthrough of Grace running live on DigitalOcean Kubernetes:

- [Grace Demo Video (`grace-demo-final.mp4`, Google Drive)](https://drive.google.com/file/d/1Vkab8WXXtig-T6ZOQz9y0AAOQfbm25wX/view?usp=drivesdk)

The walkthrough starts at the live URL (`https://146-190-191-107.sslip.io`), signs in as `grace_test`, submits an answer with immediate grading, requests an AI explanation through the DigitalOcean Function, and then shows the live DigitalOcean Kubernetes dashboard: cluster topology, PostgreSQL persistence across a pod restart, HPA autoscaling under CPU load (2 to 5 pods), request logs, and Prometheus metrics.

## 10. AI Assistance & Verification (Summary)

## 11. Individual Contributions

### 11.1 Minwen Chen — Authentication and Access Control

Minwen implemented separate registration and password-based login workflows, including input validation, Argon2id password hashing, and database-backed sessions. Minwen integrated SendGrid email verification, requiring a six-digit code before account creation. The work included resend restrictions, the frontend verification workflow, secret-based configuration, and updates to the integration test setup. These contributions established the authentication layer for private paper management and practice operations.

Representative work: [PR #20](https://github.com/Liyourong/grace/pull/20), [PR #32](https://github.com/Liyourong/grace/pull/32).

### 11.2 Xinyu Liu — Grading, Practice Progress, and AI Explanations

Xinyu implemented Unicode-based answer normalization and deterministic grading for multiple-choice, translation, and sentence questions, preserving original submissions for review. Xinyu fixed incorrect feedback rendering for unanswered questions and integrated AI explanations for saved answers through DigitalOcean Functions, including error handling, retry controls, and outdated response prevention. For cross-device practice, Xinyu introduced revision-based optimistic concurrency control and regression tests using separate sessions to prevent stale writes. Xinyu also improved AI reliability by increasing the Explain timeout from 12 to 30 seconds and adding diagnostic logging. Verification included Rust unit tests, HTTP integration tests, Docker builds, and manual checks of explanation behavior. Xinyu also drafted the project plan and refined proposal documentation.

Representative work: [PR #9](https://github.com/Liyourong/grace/pull/9), [PR #11](https://github.com/Liyourong/grace/pull/11), [PR #22](https://github.com/Liyourong/grace/pull/22), [PR #24](https://github.com/Liyourong/grace/pull/24), [PR #25](https://github.com/Liyourong/grace/pull/25), [PR #33](https://github.com/Liyourong/grace/pull/33), [PR #35](https://github.com/Liyourong/grace/pull/35), [PR #40](https://github.com/Liyourong/grace/pull/40).

### 11.3 Yiyun Mao — Paper Management, Validation, and Backups

Yiyun implemented server-side validation for uploaded JSON papers, checking question types, required fields, identifiers, and answer definitions before storage. The implementation preserves original question identifiers and provides grading keys internally to the practice module. Yiyun integrated shared normalization into the validator to reject accepted answers that become empty after normalization and added unit and HTTP tests. Yiyun also implemented the daily PostgreSQL backup CronJob and backup and retention scripts, and documented the restore procedure. For the project presentation, Yiyun prepared the remaining presentation sections, including the live demonstration.

Representative work: [PR #21](https://github.com/Liyourong/grace/pull/21), [PR #23](https://github.com/Liyourong/grace/pull/23), [Backup implementation](https://github.com/Liyourong/grace/commit/4bf627788cad57efc3eacb0de5a67784fb3eaa90).

### 11.4 Liyourong Wang — Architecture, Deployment, and Observability

Liyourong led the system architecture and integration, coordinating shared module interfaces and Kubernetes deployment on DigitalOcean. Liyourong developed the CI/CD pipeline for application image verification, automated deployment, and rollback checks, and led the integration of cluster monitoring and the operations dashboard. This work supported demonstrations of request distribution, resource utilization, and automatic scaling. Liyourong also contributed to AI quiz generation and prepared the introductory section of the project presentation.

Representative work: [PR #8](https://github.com/Liyourong/grace/pull/8), [PR #27](https://github.com/Liyourong/grace/pull/27), [PR #36](https://github.com/Liyourong/grace/pull/36), [PR #39](https://github.com/Liyourong/grace/pull/39).

### 11.5 Shared Contributions

The team collaborated on learner interface improvements, monitoring, deployment integration, and documentation. Liyourong and Xinyu jointly contributed to AI quiz generation. Representative shared work is documented in [PR #37](https://github.com/Liyourong/grace/pull/37), [PR #38](https://github.com/Liyourong/grace/pull/38), and [PR #39](https://github.com/Liyourong/grace/pull/39).

## 12. Lessons Learned and Concluding Remarks

### 12.1 Measure the time a learner waits for a grade

CPU readings explained why the autoscaler added Pods. Timing answer submissions showed what learners gained. At the lower test load, the extra Pods served requests, but learners saw little change in answer time. In the next test, we would set a target for answer time first. We would then increase the load and compare how long each configuration could meet that target.

### 12.2 Test two devices writing at the same time

We chose a shared database so a learner could open the same paper on a laptop and a phone. Both devices could still hold an old copy of the same practice position. We therefore required each update to include the revision that the device had read. In the integration test, two sessions tried to update the same revision at the same time. Grace accepted one request and rejected the other. The test also checked that a late answer could not overwrite the saved grade. For our next project, we would agree on this conflict rule when we define the save operation. We would test it with two active sessions from the first release. [Cross-device test](tests/smoke.py)

Grace brings a learner's paper, feedback, and practice position into one service. A student can submit an answer before leaving class and continue on a phone later. The grade and saved position remain available even when the next request reaches a different application Pod.
