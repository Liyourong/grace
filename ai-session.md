# AI Assistance and Verification

## Overview

The deployment and orchestrator prompts are reconstructed summaries of the team's questions rather than verbatim transcripts. The Explain session reproduces excerpts from the original code-review prompts and summarizes the AI's response.

- **Where AI helped.** We used it to [compare architectures](#11-architecture-exploration), maintain documentation, [build the frontend against our backend interfaces](#12-frontend-development), and check report claims against the implementation.
- **Where its output needed review.** AI sometimes [overstated what the evidence showed](#21-overstating-what-the-evidence-showed) or [overlooked deployment assumptions during a clean deployment](#221-session-reproducing-the-local-deployment). In [§2.1.1](#211-session-explain-timeout-and-error-handling), a confirmed timeout mismatch led to an unsupported claim about billing.
- **What changed in longer collaborations.** Agents could lose earlier requirements and agree too readily with our preferred design.

## 1. Benefits

### 1.1 Architecture exploration

AI made it inexpensive to test a second design before we committed to the first. We used two small deployments to examine the operational work each option would leave to our team.

#### 1.1.1 Session: Comparing Docker Swarm and Kubernetes

Before asking AI to compare orchestrators, our local MVP already ran on Docker Compose with PostgreSQL. Because Docker Swarm reuses Compose configuration, we expected Swarm to be the simpler choice on DigitalOcean, and we wanted to know how it would hold up once we added persistent PostgreSQL storage, autoscaling, and scheduled backups. The dialogue below retells the questions we used to compare both options.

##### Prompt

> Grace already runs locally with Docker Compose and PostgreSQL. Build two small DigitalOcean deployment demos, one for Docker Swarm and one for Kubernetes (`minikube` locally and DigitalOcean Kubernetes in production), so we can compare how each handles initial setup, persistent PostgreSQL storage, application autoscaling, and scheduled database backups.

##### AI Response

AI noted that Docker Swarm has a faster initial setup because it reuses `docker-compose.yml` with less configuration upfront than Kubernetes (`Deployment`, `Service`, and `PersistentVolumeClaim` manifests). It produced both small demo setups, summarized below:

| Dimension | AI Demo A: Docker Swarm | AI Demo B: Kubernetes (`minikube` / DOKS) |
| :--- | :--- | :--- |
| Initial setup | Directly reuses `docker-compose.yml` | More YAML upfront (`Deployment`, `Service`, `PVC`) |
| PostgreSQL storage | Must pin the database to one node (`node.role == manager`) or a rescheduled container mounts an empty local disk | Reattaches volumes across pod restarts using `do-block-storage` CSI and `PersistentVolumeClaims` |
| Auto-scaling | No built-in autoscaler; needs custom scripts calling `docker service scale` | Built-in CPU/memory scaling via `HorizontalPodAutoscaler` |
| Backups | Host `crontab` tied to one machine | Cluster `CronJob` and `Secret` running `pg_dump` |

##### Follow-up Prompt

> Swarm looks simpler to start, but what breaks on DigitalOcean if the PostgreSQL container moves to another node, traffic spikes past our starting replicas, or the machine running the backup cron job restarts?

##### Follow-up Response

> In Swarm, a local volume stays on the original host, so moving the PostgreSQL container to another node attaches an empty disk unless you pin the database to one node. Swarm also does not scale replicas on CPU or memory by itself, so you have to maintain a script that polls metrics and runs `docker service scale`. A host `crontab` stops running if that Droplet is replaced.
>
> In Kubernetes on DigitalOcean, the `do-block-storage` CSI driver can reattach a `PersistentVolumeClaim` when PostgreSQL restarts, `HorizontalPodAutoscaler` adjusts application replicas from CPU or memory metrics, and a cluster `CronJob` with a `Secret` runs `pg_dump` without tying the schedule to one host.

#### 1.1.2 How the Team Responded and Verified the Results

We checked our initial assumptions through team discussion, local MVP testing, and a side-by-side review of both AI demos. Testing the local Docker Compose and PostgreSQL setup confirmed that a mounted volume preserved user records across container restarts on one machine. That local check did not solve cross-node volume failover, traffic-driven scaling, or scheduled backups on DigitalOcean.

![Orchestration decision flow: Initial Idea (Docker Swarm) to AI Demos (Swarm vs. K8s) to Check (PVC, HPA & CronJob) to Decision (Kubernetes DOKS)](assets/orchestration-decision-flow.png)

*Figure 1. Orchestration platform evaluation and decision flow.*

Although AI emphasized Swarm's lower setup effort, comparing both demos showed that Swarm pushed volume failover, autoscaling, and backups onto custom scripts and single-host configuration. We rejected our initial Swarm hypothesis and chose Kubernetes (`minikube` locally, then DigitalOcean Kubernetes) because the extra YAML upfront avoided building and maintaining those workarounds.

These small demos tested basic setup and failure behavior before full implementation; we did not run a production Docker Swarm cluster on DigitalOcean. After choosing Kubernetes, we verified persistent PostgreSQL storage, CPU-based autoscaling, and scheduled backups directly on our `minikube` and DigitalOcean Kubernetes deployments ([postgres.yaml](k8s/base/postgres.yaml), [hpa.yaml](k8s/base/hpa.yaml), [backup.yaml](k8s/doks/backup.yaml), and [README §10.2](README.md#102-architecture-exploration)).

---

### 1.2 Frontend development

We decided early to build a React frontend. The team defined the backend features and the API contracts first. We then used AI across the entire `frontend/` directory to implement the client against those contracts. For example, the practice screen sends the selected option ID and the revision of the paper that the learner saw. The Rust backend grades the answer and returns the feedback that React displays. This division let us review the generated screen against a concrete request, response, and learner action. [Practice screen](frontend/src/Practice.tsx) · [API client](frontend/src/api.ts)

#### 1.2.1 Session: Building the React frontend

##### Prompt

> Give me the Grace frontend using React in frontend dir, connect them to the backend and test throughly

##### AI Response

Updated the [React frontend](frontend/) to use those APIs.

#### 1.2.2 How the Team Responded and Verified the Results

We used manual browser tests to check the learner workflow. To repeat the check, sign in, open **French Basics**, and select **Bonjour** for question 1. Check that the page shows **Correct**, then select **Next**. Sign in again in a private browser window and select **Continue**. The paper should open on question 2 with question 1 still marked correct.

## 2. Limitations of AI output

### 2.1 Overstating what the evidence showed

The review correctly identified that Grace stopped waiting for an explanation after 12 seconds while the Function allowed the model call up to 24 seconds. It then claimed that one click on **Retry** would incur a second charge. The timeout settings showed that two calls could overlap. They could not tell us whether both calls incurred a charge. We documented the billing risk as a possibility, and Xinyu increased the backend timeout to 30 seconds to give a slow explanation time to arrive.

#### 2.1.1 Session: Explain timeout and error handling

##### Prompt

Excerpt from Xinyu's November 24 defense and code-review discussion with ChatGPT (other questions omitted):

> **"When Explain times out after 12 seconds, does the OpenAI call stop?"** 

##### AI Response

Excerpt from ChatGPT's recommended answer in that review:

> The Function keeps waiting up to 24 seconds and the model call is still billed. If the learner clicks Retry, you pay twice for one explanation. This is the same timeout mismatch from before. Fixing it gives you a clean answer: "the backend waits longer than the model, so a slow answer still arrives."

At the time of the review, the Rust backend waited 12 seconds for Explain, while the Function allowed up to 24 seconds for OpenAI. A client timeout does not guarantee cancellation of the upstream request, so retrying may incur additional costs. We would align the timeout budgets and introduce request deduplication to reduce unnecessary calls.

The follow-up review identified the mismatch as a reliability issue, not a grading error. The original claim about paying twice was qualified: a retry may incur another charge, but this is not guaranteed.

#### 2.1.2 How the Team Responded and Verified the Results

- Xinyu changed the backend timeout to 30 seconds without changing the 55-second generation timeout, added diagnostics, and simplified the frontend error message. The implementation is recorded in [PR #40](https://github.com/Liyourong/grace/pull/40).
- The PR records successful Docker and frontend builds, Rust compilation, database and application health checks, HTTP 200 readiness, public and anonymous access checks, and the mocked Function contract test. These verify build and contract behavior; the PR checklist did not establish a new live slow-response or authenticated end-to-end Explain test.
- Request deduplication and guaranteed upstream cancellation were not implemented in this change. We do not claim that the new timeout eliminates all failures or repeated API charges.

### 2.2 Deployment assumptions

An agent working on our Mac had access to a running Docker installation. A successful local run could easily hide that prerequisite. When we asked for a clean checkout and a second environment, the Mac completed the learner workflow. The Ubuntu container stopped at `docker info` because it had no running Docker daemon. That finding exposed a missing setup instruction. A first-time installation on a native Linux host still needed its own test.

#### 2.2.1 Session: Reproducing the local deployment

##### Prompt

> Can you start from a fresh clone and follow the README like someone setting up Grace for the first time? Try opening a paper and saving an answer. Let us know where you get stuck.

##### AI Response

The team asked Codex to test whether another reader could deploy Grace from the README. Codex and three agents tested [commit `8921916`](https://github.com/Liyourong/grace/commit/89219168c420ba9480bca5992887436a97149625). The tests below were agent-run. They did not establish the cause of the team's original browser failure.

| Question | Test | Observation |
| --- | --- | --- |
| Can a reader reach Grace when the default port is busy? | On an Apple Silicon Mac, build the image in a new Minikube profile and run `bash scripts/open-local-grace.sh`. Ports 8090–8092 were already in use. | The script printed port 8093. The homepage and readiness endpoint returned HTTP 200. The account endpoint returned HTTP 401 for a signed-out request. |
| Can the browser save work through that address? | Open *French Basics*, select *Bonjour*, move to question 2, and sign in through a fresh browser session. | The browser reopened question 2 and showed question 1 as correct. This checked both a write and a later read. |
| Can a first-time Linux user complete setup? | Run the prerequisite installer as an ordinary user in an Ubuntu 24.04 arm64 container. | The installer installed the tools, then stopped at `docker info`. The container had no running Docker daemon or systemd. The guide told the reader to check Docker access but did not explain how to recover on a fresh host. |

#### 2.2.2 How the Team Responded and Verified the Results

We revised the startup script to select a free port, set the browser origin, and check readiness before printing the URL. On an Apple Silicon Mac with Docker running, the agents used a fresh Minikube profile. Ports 8090–8092 were in use, so the script selected 8093. The homepage and readiness endpoint returned HTTP 200. A signed-out account request returned HTTP 401. In a fresh browser session, the learner resumed on question 2 with question 1 still marked correct.

In the Ubuntu 24.04 arm64 container, the installer installed the tools and stopped at `docker info` because the container had no running Docker daemon. We recorded the missing first-time setup guidance. Deployment on a native Linux host remained unverified.

## 3. Summary

While building Grace, we used GPT-6.2 Sol, GPT-6.2 Astra, GPT-6 Astra, Claude Sonnet 5.5, Claude Opus 5.5, and Gemini Hydrogen. We worked with tools including Antigravity, Codex, and Claude Code to explore designs, write and debug code, and maintain documentation. We chose examples that recurred across models and affected how we learned. Each called for a different response. When an agent lost track of a constraint, we recorded it for the next session. When a model endorsed our first design, we wrote down our own reasoning and tested both options.

A full transcript of every AI conversation would be impractical. We also left out routine interactions such as code completion in VS Code. AI helped draft this document. We identified incidents we remembered, and AI helped us search the available conversations for the exchanges and technical evidence behind them. We welcome questions or concerns about these examples and would be glad to discuss how we used AI elsewhere in the project.

We thank Professor Chen for giving us the opportunity to work closely with AI throughout this course. With the time AI saved us, we could try things that would otherwise have been out of reach, including building two deployments to test an architecture decision. Working with AI also introduced problems that we learned to recognize and address. We became more skilled at using these tools and at deciding when to question their advice. AI gave us more options to explore, and every additional option asked us to make a choice about what to pursue and what to give up. Making those choices for Grace gave us a deeper understanding of tradeoffs. We believe that experience will help us in our future work and in everyday life.
