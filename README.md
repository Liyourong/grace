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

1. **Persistent learning progress:** Preserve submitted answers, grading results, practice positions, and study time across sessions and devices, while preventing outdated updates from overwriting newer progress.
2. **Cloud deployment and scalability:** Deploy the containerized application on DigitalOcean Kubernetes and demonstrate request distribution, persistent database storage, and CPU-based application scaling.
3. **Operational reliability:** Establish repeatable deployment and recovery procedures using automated tests, GitHub Actions, health checks, and scheduled PostgreSQL backups to DigitalOcean Spaces.
4. **Personalized practice:** Support independent learning by allowing authenticated users to upload private, validated JSON quizzes on any subject or generate French practice quizzes with AI.
5. **Immediate feedback:** Provide consistent grading for multiple-choice, translation, and sentence questions, with feedback and optional AI explanations.

These objectives are assessed through learner workflows, integration tests, deployment checks, database persistence demonstrations, and recorded scaling experiments.

## 4. Technical Stack

### Overview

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

<p align="center">
  <a href="assets/grace-deployed-architecture.png"><img src="assets/grace-deployed-architecture.png" alt="Grace deployment. Browser requests pass through Caddy and the application Service to a ready Rust Pod. All application Pods share PostgreSQL and its persistent volume. Solid arrows show the practice and storage paths. Dashed arrows show supporting operations." width="640"></a>
</p>

<p align="center"><em>Figure 1. Grace architecture on DigitalOcean Kubernetes.</em></p>

Caddy forwards an answer to the application Service, which routes it to a ready Pod. The Pod checks the learner’s session, reads the question, and grades the answer. Grace returns the grade after PostgreSQL commits the answer, grade, and practice position in one transaction.

### 4.3 Containerization and Local Development

#### 4.3.1 Design Choice — Package the three modules in one application image

Authentication, papers, and practice share one Rust application. A multistage Docker build packages the Rust executables and React frontend in one image that runs as an unprivileged user. During development and integration tests, Compose starts the application after PostgreSQL passes its health check.

#### 4.3.2 Design Trade-off — One release, shared scaling

One image lets module owners test and release their work together. A grading change requires a release of the whole application. Scaling grading also adds replicas of the other two modules.

### 4.4 State Management and Persistent Storage

#### 4.4.1 Design Choice — Share progress in PostgreSQL and check each revision

All application Pods read the same learner records from PostgreSQL. Each learner’s practice position on each paper has a revision number. Grace checks the revision in the transaction that saves the answer, grade, and position.

In a test, two sessions tried to update the same revision. One write succeeded. The other returned HTTP 409, and the first write remained intact.

The database stores the latest answer for each question. A PersistentVolumeClaim (PVC) lets a replacement database Pod attach the existing block volume.

#### 4.4.2 Design Trade-off — Persistent data, brief database downtime

A single PostgreSQL instance gives all replicas a consistent record. The volume preserves data across Pod replacement, but learners must wait for PostgreSQL to become ready before they can resume.

### 4.5 Kubernetes Orchestration and Scaling

#### 4.5.1 Design Choice — Use CPU to scale application Pods on DigitalOcean Kubernetes

Swarm offered a shorter path from our Compose prototype. We chose Kubernetes to manage application scaling, persistent volumes, and scheduled backups together. Our prototype already ran on DigitalOcean, so we could reuse that environment and keep block storage, Functions, and Spaces in one region.

The HPA adjusts the Deployment between two and five application Pods. A new Pod must complete a PostgreSQL query within two seconds to pass its readiness check. The Service can route around an unavailable application Pod. A restart of the single Caddy replica can still interrupt public access.

#### 4.5.2 Design Trade-off — More application replicas, more database connections

Kubernetes adds configuration work, and DigitalOcean supplies the registry and volumes. Each extra application Pod also opens a PostgreSQL connection pool. At 15 scheduled practice workflows per second on Minikube, peak sampled connections rose from three with two fixed Pods to eight with autoscaling. Both runs peaked at one active database session, and five-second samples showed no lock waits. [Section 5.2](#52-live-operations-and-autoscaling) shows when new Pods began serving logins.

### 4.6 Deployment and Release Verification

#### 4.6.1 Design Choice — Test the release image and verify the public site

GitHub Actions runs module, frontend, and function checks. On a push to `dev`, it tests the release image with PostgreSQL in Compose and deploys the tested image to DOKS. It compares the public homepage and frontend files with the image contents. If a rollout check fails after the image change, it attempts to restore the previous image and checks the public homepage.

#### 4.6.2 Design Trade-off — A second image test adds release time

A second Compose run costs release time but catches packaging errors before rollout. An image rollback can restore service only if the previous code still works with the deployed database schema.

### 4.7 Monitoring and Observability

#### 4.7.1 Design Choice — Trace requests with readiness events, metrics, and logs

Kubernetes events show when a Pod becomes ready. Operators use Prometheus metrics to inspect load and request logs to identify the serving Pod or trace an answer through lookup, grading, and storage.

#### 4.7.2 Design Trade-off — Pod-level visibility depends on cluster availability

A cluster outage takes the dashboard offline. An external HTTPS readiness probe still lets operators check whether learners can reach the service.

### 4.8 External Service Integration

#### 4.8.1 Design Choice — Run AI in a function and grade answers in Rust

Rust grades each answer. A DigitalOcean Function calls OpenAI for paper generation and optional explanations. Grace validates generated papers before saving them. In a function test, a request for two questions produced only one, and the function rejected it.

#### 4.8.2 Design Trade-off — On-demand AI adds an external dependency

An external call can time out. Grace releases the database connection before requesting an explanation, so a slow AI response does not occupy a connection needed for practice.

## 5. Features

### Overview

| Feature | How it meets the project objective in [§3](#3-objectives) | Course requirement demonstrated |
| --- | --- | --- |
| [5.1 Cross-device progress](#51-cross-device-progress-and-study-time) | **1. Persistent learning progress.** Learners resume at their saved question across devices. | 1. PostgreSQL and persistent storage |
| [5.2 Live operations and autoscaling](#52-live-operations-and-autoscaling) | **2. Cloud deployment and scalability.** Operators can see new application Pods serve requests under load. | 1. Orchestration approach: Docker Swarm or Kubernetes<br>2. Monitoring and observability<br>3. Real-time functionality<br>4. Auto-scaling and high availability |
| [5.3 Release and recovery](#53-release-reliability-and-data-recovery) | **3. Operational reliability.** Operators verify each release and keep daily recovery copies of learner records. | 1. PostgreSQL and persistent storage<br>2. CI/CD pipeline<br>3. Backup and recovery |
| [5.4 Private paper library](#54-private-paper-library-and-personalized-practice) | **4. Personalized practice.** Learners build a private library from uploaded or generated papers. | 1. Serverless integration<br>2. Security enhancements<br>3. Integration with external services |
| [5.5 Grading and explanations](#55-grading-feedback-and-ai-explanations) | **5. Immediate feedback.** Learners get a grade on submission and can request an explanation. | 1. Serverless integration<br>2. Integration with external services |

### 5.1 Cross-Device Progress and Study Time

In Figure 5.1, the learner selects **Continue** on a phone while the same paper is open on a laptop. Both devices show question 2 at revision 7. The phone saves question 3 first, advancing the revision to 8. When the laptop tries to save question 1 with revision 7, Grace keeps question 3 and the laptop reloads it.

<p align="center">
  <a href="assets/cross-device-progress.svg"><img src="assets/cross-device-progress.svg" alt="The phone saves question 3. The laptop later tries to save question 1 with an older revision, then reloads the phone’s saved position." width="640"></a>
</p>

<p align="center"><em>Figure 5.1. Two devices share one practice position.</em></p>

The Overview counts active practice across devices. The timer pauses when the learner leaves the tab or stops interacting for two minutes. In an integration test, intervals of 15 and 10 seconds overlapped by five seconds. PostgreSQL counted 20 seconds, even when one device submitted its interval twice.

### 5.2 Live Operations and Autoscaling

In Figure 5.2, two application Pods serve logins on Minikube. Average CPU use reaches 110% of requested CPU, above the HPA target of 70%. Kubernetes adds Pods, and the Service routes traffic to them once they pass the readiness check.

All ten logins in the next batch succeeded. The logs showed that each new Pod handled two. After the load stopped and the cooldown ended, the application returned to two Pods.

<p align="center">
  <a href="assets/login-autoscaling.svg"><img src="assets/login-autoscaling.svg" alt="The Service routes logins to two ready Pods. CPU rises above target. Kubernetes adds Pods, and both new Pods handle logins after they pass the readiness check." width="640"></a>
</p>

<p align="center"><em>Figure 5.2. New Pods serve logins in Minikube.</em></p>

The dashboard shows when each Pod becomes ready. Its request logs let operators confirm when that Pod serves a learner. In the separate [DOKS demonstration](#9-video-demo), operators saw the application scale from two Pods to five. [View the dashboard with two ready Pods](assets/feature-live-operations.png).

### 5.3 Release Reliability and Data Recovery

Figure 5.3 shows both jobs passing for a `dev` release. The verify job tests the application image. The deploy job checks that the commit is still current, deploys the image, and verifies the files learners receive.

In the [DOKS video](#9-video-demo), a replacement database Pod attached the existing volume. The learner reopened the saved answer after the restart.

Each day at 05:00 Toronto time, a CronJob uploads a PostgreSQL archive to DigitalOcean Spaces and verifies the upload before removing archives older than seven days. The recovery runbook directs operators to restore an archive into an empty database and check a learner’s paper, answer, and practice position there.

<p align="center">
  <a href="assets/feature-release.png"><img src="assets/feature-release.png" alt="GitHub Actions shows successful verify and deploy jobs for a push to dev." width="640"></a>
</p>

<p align="center"><em>Figure 5.3. GitHub Actions verifies and deploys the release.</em></p>

### 5.4 Private Paper Library and Personalized Practice

Grace creates the account and first session when the learner enters the code delivered by SendGrid. The learner can upload a JSON paper on any subject that fits the question formats or request French exercises by topic, count, and question type.

Both paths use the same validator before a paper enters the private library. For generated papers, Grace also checks the requested question count and types. Figure 5.4 shows an upload rejected for an invalid option, a repeated question ID, and a missing answer list.

Grace takes paper ownership from the signed-in session. In a test, the uploaded file named a different owner. The uploader could open the paper, and a second learner received HTTP 404. Deleting a folder kept the paper, its saved answers, and its practice position.

<p align="center">
  <a href="assets/feature-paper-validation.png"><img src="assets/feature-paper-validation.png" alt="The upload form lists three validation errors. The learner’s saved paper is visible in the Travel French folder." width="640"></a>
</p>

<p align="center"><em>Figure 5.4. Grace flags three errors in an uploaded paper.</em></p>

### 5.5 Grading, Feedback, and AI Explanations

Grace compares a choice with the answer key or matches normalized text against accepted answers. Grace keeps the answer key hidden until submission. The learner can then review the original answer, grade, reference answer, and feedback. Figure 5.5 shows an updated score after a correction. The answered count stays at one.

Selecting **Explain** sends the saved answer, grade, and reference answer to the AI function after Grace checks access. If the learner changes questions, the browser discards the earlier response. If the call times out, the learner can retry or continue with the saved grade.

<p align="center">
  <a href="assets/feature-grading.png"><img src="assets/feature-grading.png" alt="The corrected answer has a green check, a reference answer, and feedback. The counter shows one answered and one correct." width="640"></a>
</p>

<p align="center"><em>Figure 5.5. Correcting an answer keeps the answered count at one.</em></p>

## 6. User Guide

Grace helps you practice French with papers of multiple-choice, translation and sentence questions. Your answers and position are saved to your account.

### 6.1 Register and verify your email

1. Open Grace and choose **Sign up**.
2. Enter a username (3 to 32 letters, digits or underscores), your email and a password (8 to 128 characters), then choose **Send verification code**.

<p align="center">
  <a href="assets/02-register.png"><img src="assets/02-register.png" alt="Registration form" width="640"></a>
</p>

<p align="center"><em>Figure 6.1. Account registration.</em></p>

3. Enter the six-digit code from the email and choose **Verify and create account**. Each code allows five attempts. **Resend code** unlocks after 60 seconds and sends the same code again.

<p align="center">
  <a href="assets/03-verify-code.png"><img src="assets/03-verify-code.png" alt="Code entry" width="640"></a>
</p>

<p align="center"><em>Figure 6.2. Email verification.</em></p>

If no email arrives, check your spam folder, wait a minute and choose **Resend code**. After five wrong codes, choose **Use a different email** and start again.

Your account starts with six starter papers. Sign in with your username and password. Usernames are not case-sensitive, so Alice and alice are the same account. Sessions last seven days, then Grace asks you to sign in again. Use the sign-out icon at the bottom of the sidebar to leave, and the monitor icon beside it to switch themes.

<p align="center">
  <a href="assets/04-overview.png"><img src="assets/04-overview.png" alt="Overview after registration" width="640"></a>
</p>

<p align="center"><em>Figure 6.3. Learning overview after signup.</em></p>

### 6.2 Open or add a paper

- To open a paper, pick it under **My papers**, or choose **Start practicing** or **Continue** on the Overview.
- To add one, choose **Upload a paper**, pick or drop a `.json` file (1 MiB max), choose **Upload**, then **Start practicing**. The page shows the format: JSON with `format_version` 1, `title` and `questions` (`id`, `type`, `prompt`, answers). Use `examples/french-basics.json` as a template (change `title` to avoid duplicating the starter paper). Each upload creates a new paper.
- To organize papers, use **New folder** and the **⋯** menu beside a paper.

<p align="center">
  <a href="assets/06-uploaded.png"><img src="assets/06-uploaded.png" alt="Paper saved after upload" width="640"></a>
</p>

<p align="center"><em>Figure 6.4. A paper saved after upload.</em></p>

### 6.3 Generate a paper with AI

Choose **Generate a paper** and describe the topic and level, such as "A2 French questions about travel". Pick 1 to 10 questions and optionally select question types; leave all types unchecked to let AI choose. Then choose **Generate with AI**, wait up to a minute, and open the result with **Open paper**. Generated papers appear under **My papers**.

<p align="center">
  <a href="assets/07-generate.png"><img src="assets/07-generate.png" alt="Generate form" width="640"></a>
</p>

<p align="center"><em>Figure 6.5. AI paper generation.</em></p>

If generation is unavailable or busy, try again later or ask your DevOps contact.

### 6.4 Submit an answer

For multiple choice, click an option. For translation and sentence questions, type in **Your answer** and press Enter (Shift+Enter adds a line) or click the arrow button. Answers can be up to 2,000 characters. Translation and sentence answers are checked against the paper's accepted answers, so valid alternatives count. Grace immediately shows Correct or Incorrect, the reference answer and a short explanation.

<p align="center">
  <a href="assets/10-feedback.png"><img src="assets/10-feedback.png" alt="Graded answer with Explain button" width="640"></a>
</p>

<p align="center"><em>Figure 6.6. Feedback on a submitted answer.</em></p>

You can edit and resubmit an answer; Grace warns about unsubmitted changes. Move with **Previous**, **Next** or the question numbers. **Finish** shows a summary, and you can review your answers afterwards.

### 6.5 Request an explanation

After an answer is graded, choose **Explain** for a short AI explanation. It appears under **Additional explanation** and never changes your grade. If you edited the answer, submit it first. If you see "Explanation is temporarily unavailable," choose **Retry Explain** later.

### 6.6 Resume on another device

Sign in with the same username and password. The Overview shows **Continue practice** with your latest paper, question number and answered count. Choose **Continue** to return to that question. The Overview also totals your study time, which counts only active practice, and answered questions.

<p align="center">
  <a href="assets/13-resume-overview.png"><img src="assets/13-resume-overview.png" alt="Overview on a second browser" width="640"></a>
</p>

<p align="center"><em>Figure 6.7. Saved progress in a second browser.</em></p>

Grace saves your position as you move between questions. If another device changed your progress, Grace asks you to review the latest position and try again.

### 6.7 Features that require DevOps access

Only operator accounts see the **DevOps** sidebar link, which opens `/devops/` with cluster topology, metrics, readiness, logs and load tests. DevOps must also configure SendGrid for verification emails and an AI function for generation and explanations. Without them, those features report as unavailable.

## 7. Development Guide

### 7.1 Environment setup and configuration

Start with Git on macOS (Apple Silicon or Intel) or Ubuntu or Debian Linux (arm64 or amd64). Run the following commands in one terminal. If you already have this checkout, start with the installer in the repository root.

```bash
git clone --branch dev https://github.com/Liyourong/grace.git
cd grace
bash scripts/install-prerequisites.sh
```

The installer checks Docker, Minikube, `kubectl`, and `curl`. The container build supplies Rust and Node.js. Continue when the installer prints `Ready for the Grace Minikube setup.` If you just installed Docker Desktop on macOS, open it and finish its setup. On Linux, make sure your user can run `docker info`. To repeat the check, run `bash scripts/install-prerequisites.sh --check`.

Start Minikube and build the application image. Keep this terminal open for the remaining steps.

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

For verification email and AI, save the team's credentials file as `~/Downloads/grace-services.txt`. Demo signup, uploads, grading, and saved progress work without this file.

### 7.2 Database initialization

```bash
# On an empty volume, PostgreSQL creates the grace database and the grace user.
# At startup, Grace applies any pending database migrations.
k -n grace create secret generic grace-db --from-literal=password=grace_local_only --dry-run=client -o yaml | k apply -f -
k -n grace create secret generic grace-sendgrid --from-literal=DEMO_EMAIL=learner@example.test --from-literal=DEMO_CODE=123456 --dry-run=client -o yaml | k apply -f -
k apply -k k8s/minikube
k -n grace rollout status statefulset/db --timeout=5m
```

### 7.3 Storage configuration

The database StatefulSet requests a 5 GiB persistent volume for accounts, answers, and practice positions. Check the persistent volume claim after the database is ready.

```bash
k -n grace get pvc data-db-0
```

Expect `STATUS` to show `Bound` and `CAPACITY` to show `5Gi`. A replacement database Pod uses the same volume. Deleting the Minikube profile removes the volume and its data.

### 7.4 Local development and testing, including instructions for verifying key features and workflows (automated testing is optional).

**Enable email and AI (optional).** If you saved the team's credentials file, run this command before opening Grace.

```bash
bash scripts/configure-local-services.sh
```

<details>
<summary>Alternative setup with your own credentials</summary>

If you already have a Grace Function, supply your own `grace-services.txt`. Use one `NAME=value` line for each setting: `SENDGRID_FROM_EMAIL`, `SENDGRID_API_KEY`, `GRACE_EXPLAIN_URL`, and `GRACE_EXPLAIN_TOKEN`. Run the configuration command above.

To deploy a new Grace Function, install [doctl](https://docs.digitalocean.com/reference/doctl/how-to/install/). Use a verified SendGrid sender and a key with **Mail Send** permission. Have a DigitalOcean token with `function:admin` permission and an OpenAI key with quota for `gpt-4.1-mini` ready.

```bash
doctl auth init
doctl serverless install
doctl serverless namespaces create --label grace-local-ai --region nyc1
bash scripts/configure-local-services.sh --deploy-function
```

The namespace command is for first use. On later runs, use `doctl serverless connect grace-local-ai` to select the same namespace. Each deployment creates a new Function access token and configures Minikube to use it. The Function holds the OpenAI key.

</details>

**Open Grace.** Run the following command and keep the terminal open. The script prints the local URL after `/health/ready` succeeds.

```bash
bash scripts/open-local-grace.sh
```

1. **Register.** Open the printed URL. For demo signup, use `learner@example.test` with code `123456`. To verify email delivery, use a new email address you control and enter the code from your inbox.
2. **Grade an answer.** Open **French Basics**. For question 1, select **Bonjour**. When Grace shows **Correct**, select **Next**.
3. **Resume practice.** Open the same URL in a private browser window. Sign in with the same username and password. Select **Continue**. Grace should open question 2 and show question 1 as correct.
4. **Upload a paper.** Save a copy of `examples/french-basics.json` and change its `title` to `Upload check`. Select **Upload a paper**, choose the copy, and select **Upload**. Open **Upload check** under **My papers** and confirm that the first question appears.
5. **Check AI (optional).** Select **Generate a paper** and generate one question. Open the paper and submit an answer. Select **Explain**. An explanation should appear under the graded answer.

<details>
<summary>Optional: verify that progress survives a database Pod replacement</summary>

Open **French Basics** and leave it on question 2. Press **Ctrl+C** in the terminal that runs Grace. Run these commands in that terminal:

```bash
k -n grace delete pod db-0
k -n grace rollout status statefulset/db --timeout=5m
bash scripts/open-local-grace.sh
```

Open the printed URL in a fresh browser session. Sign in and open **French Basics**. Check that question 2 opens and question 1 still shows as correct.

</details>

<details>
<summary>Run a local code change</summary>

After editing the application, press **Ctrl+C** in the Minikube terminal. From the repository root, rebuild the image and restart the application Pods.

```bash
minikube -p "$GRACE_PROFILE" image build -t grace:local .
k -n grace rollout restart deployment/app
bash scripts/open-local-grace.sh
```

Open the printed URL and repeat the workflow you changed.

</details>

<details>
<summary>Check the running application from a terminal</summary>

Keep the Minikube terminal open. Open a second terminal in the repository root. Run the commands below and paste the local Grace URL at the prompt. Expect HTTP 200 from the readiness check and HTTP 401 from the account check because the request has no session cookie.

```sh
printf 'Local Grace URL: '
read -r BASE_URL
curl -i "$BASE_URL/health/ready"
curl -i "$BASE_URL/api/auth/me"
```

To check the public routes with Python 3, run this command in the same terminal.

```sh
python3 tests/smoke.py "$BASE_URL"
```

</details>

<details>
<summary>Run the automated tests (optional)</summary>

For the backend tests, install stable Rust with Cargo. For the frontend checks and AI Function tests, install Node.js 24 with npm. Run these commands from the repository root.

```sh
(cd backend && cargo test --locked)
(cd frontend && npm ci && npm run lint && npm run build)
node --test tests/generate-paper.cjs
```

</details>

## 8. Deployment Information

The live application is at <https://146-190-191-107.sslip.io>.

Open it in a signed-out browser. The Grace "Welcome back" sign-in page should load. Grace runs on DigitalOcean Kubernetes and is redeployed on each push to `dev`.

## 9. Video Demo

Watch the 2-minute 27-second walkthrough of Grace running live on DigitalOcean Kubernetes:

- [Grace Demo Video (`grace-demo-final.mp4`, Google Drive)](https://drive.google.com/file/d/1Vkab8WXXtig-T6ZOQz9y0AAOQfbm25wX/view?usp=drivesdk)

The walkthrough starts at the live URL (`https://146-190-191-107.sslip.io`), signs in as `grace_test`, submits an answer with immediate grading, requests an AI explanation through the DigitalOcean Function, and then shows the live DigitalOcean Kubernetes dashboard: cluster topology, PostgreSQL persistence across a pod restart, HPA autoscaling under CPU load (2 to 5 pods), request logs, and Prometheus metrics.

## 10. AI Assistance & Verification (Summary)

### 10.1 Overview

We used AI in three areas:

- **Architecture exploration.** AI reduced the effort needed to prototype several designs before we committed to one. Our comparison of Docker Swarm and Kubernetes is one example. [See §10.2](#102-architecture-exploration)
- **Documentation.** As the code changed, AI helped us maintain local technical notes as a project wiki. The notes recorded what each merge added and how the new code worked. Other AI agents could use the same notes to answer follow-up questions or continue the work.
- **Frontend development.** We decided early to include a React frontend. AI helped us draft its architecture and identify the data each screen needed. We used that analysis to define the API requests and responses. The team implemented the corresponding Rust endpoints, and AI helped generate the React code that called them.

In long sessions, earlier decisions could fall outside the model's context window. Its summary could then drift from the team's original intent. We also found that AI tended to endorse a design we proposed, even when another option deserved consideration. Deployment exposed a further limit: a successful run on one machine could leave assumptions about another machine untested. [See §10.3](#103-a-limitation-of-the-ai-assisted-deployment-guide)

### 10.2 Architecture Exploration

#### Initial Team Reasoning

Our initial idea for Grace came from a practical limitation in existing language learning apps mentioned in previous sections. We want a cloud service where users practice their custom language exercises.

We formed two technical hypotheses initially. First, we defined a JSON schema so users could write exercises externally. Second, as our MVP already ran on Docker Compose, we assumed Docker Swarm would be the orchestration choice since it reuses Compose configuration.

We also proposed an open question to investigate:
- Which is more practical on DigitalOcean once we add persistent PostgreSQL storage, auto-scaling, and scheduled backups, Docker Swarm or Kubernetes?

#### Exploration and Evaluation

We checked these assumptions through team discussion, local MVP testing, and AI-assisted demos. Tests of our local Docker Compose + PostgreSQL setup confirmed that a mounted volume keeps user records across container restarts.

For cloud-orchestration-platform decisions, we asked AI to build demos for both Docker Swarm and Kubernetes and compared how they perform:

![Orchestration decision flow: Initial Idea (Docker Swarm) to AI Demos (Swarm vs. K8s) to Check (PVC, HPA & CronJob) to Decision (Kubernetes DOKS)](assets/orchestration-decision-flow.png)

*Figure 3. Orchestration platform evaluation and decision flow*

| Dimension | AI Demo A: Docker Swarm | AI Demo B: Kubernetes (`minikube` / DOKS) |
| :--- | :--- | :--- |
| **Initial Setup** | Directly reuses `docker-compose.yml` | More YAML upfront (`Deployment`, `Service`, `PVC`) |
| **PostgreSQL Storage** | Must pin DB to one node (`node.role == manager`) or a rescheduled container mounts an empty local disk | Reattaches volumes across pod restarts using `do-block-storage` CSI and `PersistentVolumeClaims` |
| **Auto-Scaling** | No built-in auto-scaler; needs custom scripts calling `docker service scale` | Built-in CPU/memory scaling via `HorizontalPodAutoscaler` |
| **Backups** | Host crontab tied to one machine | Cluster `CronJob` and `Secret` running `pg_dump` |

Although AI highlighted Swarm's quick setup, comparing both demos showed that Swarm creates maintenance issues for volume failover and scaling. We dropped the Swarm idea and chose Kubernetes (`minikube` locally, then DigitalOcean Kubernetes) because the extra YAML setup upfront saves us from writing custom workarounds for autoscaling, volume failover, and scheduled backups.

### 10.3 A limitation of the AI-assisted deployment guide

When we first tried the AI-assisted deployment guide, we could not open Grace in the browser. A successful Kubernetes rollout alone did not tell us whether a learner could reach the application. We revised the guide with Codex. The startup script now selects a free local port, configures Grace to accept requests from that address, and checks `/health/ready` through the port-forward before it prints the URL.

We asked AI agents to repeat the setup from a clean checkout. On the test Mac, ports 8090 through 8092 were occupied. The script selected port 8093. A browser test submitted an answer and opened a fresh session. The learner returned to question 2 with question 1 still marked correct. A separate Ubuntu container test stopped at `docker info` because the Docker daemon was unavailable. That run exposed a gap in the Linux instructions and left first-time deployment on a native Linux host unverified. [Deployment test record](ai-session.md)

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
