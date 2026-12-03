# AI Assistance and Verification

## Session 1: Reproducing the local deployment

### Prompt

The available deployment record describes the team's request to Codex to test whether a reader could deploy Grace from the README. This is a summary, not a verbatim prompt.

### AI Response

The team asked Codex to test whether another reader could deploy Grace from the README. Codex and three agents tested [commit `8921916`](https://github.com/Liyourong/grace/commit/89219168c420ba9480bca5992887436a97149625). The tests below were agent-run. They did not establish the cause of the team's original browser failure.

| Question | Test | Observation |
| --- | --- | --- |
| Can a reader reach Grace when the default port is busy? | On an Apple Silicon Mac, build the image in a new Minikube profile and run `bash scripts/open-local-grace.sh`. Ports 8090–8092 were already in use. | The script printed port 8093. The homepage and readiness endpoint returned HTTP 200. The account endpoint returned HTTP 401 for a signed-out request. |
| Can the browser save work through that address? | Open *French Basics*, select *Bonjour*, move to question 2, and sign in through a fresh browser session. | The browser reopened question 2 and showed question 1 as correct. This checked both a write and a later read. |
| Can a first-time Linux user complete setup? | Run the prerequisite installer as an ordinary user in an Ubuntu 24.04 arm64 container. | The installer installed the tools, then stopped at `docker info`. The container had no running Docker daemon or systemd. The guide told the reader to check Docker access but did not explain how to recover on a fresh host. |

### What Your Team Did With It

- The deployment guide was revised to choose a free port, configure the allowed origin, and check readiness through the port-forward before printing the URL.
- The agent-run Mac test verified a write and a later read in a fresh session, not only a successful rollout.
- The Mac used an existing working Docker installation and a separate Minikube profile and kubeconfig. The Ubuntu run stopped before cluster startup. Native Linux first-time deployment remained unverified; the report preserves that limitation.

## Session 2: Explain timeout and error handling

### Prompt

Excerpt from Xinyu's November 24 defense and code-review discussion with ChatGPT (other questions omitted):

> **"When Explain times out after 12 seconds, does the OpenAI call stop?"** No. The Function keeps waiting up to 24 seconds and the model call is still billed. If the learner clicks Retry, you pay twice for one explanation. This is the same timeout mismatch from before. Fixing it gives you a clean answer: "the backend waits longer than the model, so a slow answer still arrives."

### AI Response

Excerpt from ChatGPT's recommended answer in that review:

> The Rust backend currently waits 12 seconds for Explain, while the Function allows up to 24 seconds for OpenAI. A client timeout does not guarantee cancellation of the upstream request, so retrying may incur additional costs. We would align the timeout budgets and introduce request deduplication to reduce unnecessary calls.

The follow-up review identified the mismatch as a reliability issue, not a grading error. The original claim about paying twice was qualified: a retry may incur another charge, but this is not guaranteed.

### What Your Team Did With It

- Xinyu changed the backend timeout to 30 seconds without changing the 55-second generation timeout, added diagnostics, and simplified the frontend error message. The implementation is recorded in [PR #40](https://github.com/Liyourong/grace/pull/40).
- The PR records successful Docker and frontend builds, Rust compilation, database and application health checks, HTTP 200 readiness, public and anonymous access checks, and the mocked Function contract test. These verify build and contract behavior; the PR checklist did not establish a new live slow-response or authenticated end-to-end Explain test.
- Request deduplication and guaranteed upstream cancellation were not implemented in this change. We do not claim that the new timeout eliminates all failures or repeated API charges.

## Session 3: Final technical report review

### Prompt

Xinyu asked ChatGPT to check the current report against the latest pull requests:

> doc final report还有啥要改的吗？请把最新的pr也考虑进去

### AI Response

Excerpt from the report review:

> 你的代码是通过 request ID **忽略过期的 AI responses**，并没有真正取消 OpenAI 请求。

The review also identified that revision checking protects answer and position writes rather than every database write, that the higher-load Minikube experiment showed scale-out without throughput improvement, and that the latest documentation contributions should be credited. It distinguished a database Pod restart from restoration of a Spaces backup.

### What Your Team Did With It

- Xinyu requested a separate follow-up PR based on the report-polishing branch. The proposed report changes correct these descriptions and link the high-load [benchmark evidence](dashboard/evidence/practice-pressure.md).
- The review checked [practice code](frontend/src/Practice.tsx), [grading rules](backend/src/practice/rules.rs), and merged PRs #40, #45–#51 against the report. This was a source and documentation review, not a fresh production test.
- The follow-up is subject to team review before submission; author confirmations, TA credential delivery, and live verification must not be inferred from the documentation changes.
