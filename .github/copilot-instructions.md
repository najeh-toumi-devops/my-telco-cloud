<!-- Copilot / AI agent instructions for the my-telco-cloud repository -->
# my-telco-cloud — AI agent guidance

This file gives focused, actionable knowledge to help an AI coding agent be immediately productive in this repository.

- **Big picture:** This repo contains scripts to provision a single-VM Telco Cloud lab on Ubuntu 22.04. The main entrypoint for a full install is `deploy.sh` (root). Optional, component-specific helpers live under `kubernetes/`, `microstack/`, and `osm/`.

- **Primary components & boundaries:**
  - Host OS: Ubuntu 22.04 VM (Azure).
  - Container runtime: `containerd` (primary) and optional Docker for docker-compose workloads.
  - Kubernetes: `kubeadm`-initialized single-node control-plane. CNI: Calico (pod networking) + Multus (multi-NIC for CNFs).
  - CNFs/NF: Open5GS deployed via Helm (`kubernetes/install-open5gs-helm.sh` / `deploy.sh`). Free5GC available as a Docker Compose fallback in `deploy.sh`.
  - Optional: MicroStack (snap) and OSM (snap) for NFV/MANO testing. These may conflict with Kubernetes on a single VM — be cautious.

- **Where to start / developer workflows:**
  - Full flow (lab): SSH into the Ubuntu VM and run `sudo ./deploy.sh`. This is the canonical, idempotent installer.
  - Component-only flows: run the helper scripts: `bash kubernetes/install-k8s.sh`, `bash kubernetes/install-open5gs-helm.sh`, `bash microstack/install-microstack.sh`, `bash osm/install-osm.sh`.
  - CI / remote deploy: GitHub Actions should use secrets `VM_HOST`, `VM_USER`, `SSH_PRIVATE_KEY` (and optional `SSH_KNOWN_HOSTS`) to run `deploy.sh` on a provisioned VM.

- **Important script patterns & conventions (do not remove):**
  - All installer scripts use `set -euo pipefail` and expect to run with `sudo` where needed. Preserve this for idempotence and predictable failure behavior.
  - Many commands are guarded with `if ! command -v <tool> >/dev/null 2>&1; then ... fi` and some calls append `|| true` for best-effort steps. Keep those patterns when refactoring.
  - Container runtime configuration: `deploy.sh` writes `/etc/containerd/config.toml` and sets `SystemdCgroup = true`. Any change touching containerd must preserve that setting for Kubernetes compatibility.
  - Kubernetes initialization is performed only when `/etc/kubernetes/admin.conf` is missing — scripts are written to be re-runnable.

- **Integration points & external dependencies:**
  - Helm chart repo: `https://open5gs.github.io/open5gs/` (see `kubernetes/install-open5gs-helm.sh`).
  - Calico and Multus manifests are applied directly via upstream URLs inside `deploy.sh`.
  - Free5GC uses `https://github.com/free5gc/free5gc-compose.git` as a git sub-clone inside the home directory.
  - MicroStack and OSM are installed as snaps (`snap install microstack`, `snap install osm`) — these rely on `systemd` and snap lifecycle semantics.

- **Project-specific constraints & notes for changes:**
  - This repo targets a single-VM lab: do not add production multi-node defaults unless gated behind a clearly-named option/flag.
  - MicroStack + Kubernetes on the same VM can conflict (resource / network). If you add automated tests or CI steps that run installs, make them optional and resource-checked.
  - Many steps require elevated privileges; prefer adding idempotent checks instead of forcing non-interactive destructive actions.

- **Where to look for patterns & examples:**
  - Primary installer: `deploy.sh` (root) — read first to understand ordering and optional components.
  - Kubernetes helpers: `kubernetes/install-k8s.sh`, `kubernetes/install-open5gs-helm.sh`.
  - Optional installers: `microstack/install-microstack.sh`, `osm/install-osm.sh`.
  - Architecture and setup docs: `docs/architecture.md`, `docs/azure-setup.md`, `docs/troubleshooting.md`.

- **Concrete examples the agent may need to insert or update:**
  - To add a new Helm-based CNF, follow `kubernetes/install-open5gs-helm.sh` style: add `helm repo add`, `helm repo update`, `kubectl create namespace <name> || true`, then `helm install <release> <chart> -n <namespace> || true`.
  - When adding system-level config changes, update `deploy.sh` and mirror the same checks (create `/etc/modules-load.d/k8s.conf`, write `sysctl` entries, `sysctl --system`).

- **Testing & validation guidance for the agent:**
  - When changing installers, verify idempotency locally by running the updated script twice in a row on a disposable VM or containerized environment that mimics Ubuntu 22.04.
  - For Kubernetes changes, validate `kubectl get pods -A` and the presence of `open5gs` namespace after helm installs.

- **Small checklist for PRs that touch installs or docs:**
  - Keep `set -euo pipefail` present in scripts; ensure new shell code follows that pattern.
  - Add or update `docs/*.md` describing any changed behavior or new environment variables/secrets.
  - Avoid executing heavy installs in CI; provide a lightweight smoke test or a script flag to skip long-running steps.

If any of the above sections are unclear or you'd like more examples (e.g., a PR checklist template or a minimal smoke test script), say which part to expand and I'll iterate.
