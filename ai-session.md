# AI session: reproducing the local deployment

The team asked Codex to test whether another reader could deploy Grace from the README. Codex and three agents tested [commit `8921916`](https://github.com/Liyourong/grace/commit/89219168c420ba9480bca5992887436a97149625). The tests below were agent-run. They did not establish the cause of the team's original browser failure.

| Question | Test | Observation |
| --- | --- | --- |
| Can a reader reach Grace when the default port is busy? | On an Apple Silicon Mac, build the image in a new Minikube profile and run `bash scripts/open-local-grace.sh`. Ports 8090–8092 were already in use. | The script printed port 8093. The homepage and readiness endpoint returned HTTP 200. The account endpoint returned HTTP 401 for a signed-out request. |
| Can the browser save work through that address? | Open *French Basics*, select *Bonjour*, move to question 2, and sign in through a fresh browser session. | The browser reopened question 2 and showed question 1 as correct. This checked both a write and a later read. |
| Can a first-time Linux user complete setup? | Run the prerequisite installer as an ordinary user in an Ubuntu 24.04 arm64 container. | The installer installed the tools, then stopped at `docker info`. The container had no running Docker daemon or systemd. The guide told the reader to check Docker access but did not explain how to recover on a fresh host. |

The Mac run used a working Docker installation, a separate Minikube profile, and a separate Kubernetes configuration file. The Ubuntu run did not exercise the steps after Docker startup. These environment differences limit which setup claims the tests support.
