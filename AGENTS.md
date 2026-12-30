# Agent context — embabel-worlds-playground

## Cloud Environment and local parity

Cursor Cloud Agents use **`.cursor/environment.json`**. The **`install`** command runs `.cursor/install.sh` during each Build; **`start`** runs `.cursor/start.sh` on every agent boot and brings up the fixture demo. Start skips Docker when it is not installed, so a missing `docker` service cannot fail boot.

**Replicate the Cloud setup on your machine:**

```bash
git clone git@github.com:jmjava/embabel-worlds-playground.git
cd embabel-worlds-playground
bash .cursor/install.sh
bash scripts/verify-local.sh
```

Skip `apt-get` when deps are already installed:

```bash
PLAYGROUND_INSTALL_SKIP_SYSTEM_DEPS=1 bash .cursor/install.sh
```

Force Playwright Chromium (matches GitHub Actions when Google Chrome is not installed):

```bash
PLAYGROUND_INSTALL_CHROMIUM=1 bash .cursor/install.sh
CI=true npm test   # from buying-planner/
```

### Toolchain (matches Cloud Agent / CI)

| Tool | Version / notes |
| --- | --- |
| Python | 3.10+ with `venv` (mock API on **8900**) |
| Node.js | 22+ recommended (`npm ci` in `buying-planner/`) |
| JDK | 21 (Embabel agent Maven module) |
| Maven | 3.8+ |
| Browser | Google Chrome locally; Playwright **Chromium** when `CI=true` |

Optional: **`OPENAI_API_KEY`** for `bash buying-planner/run-demo.sh --with-agent`. Worlds appliance is separate — see root [README.md](README.md).

### Proof docs

- [PLAYGROUND.md](PLAYGROUND.md) — index
- [buying-planner/TEST-AND-DEMONSTRATION.md](buying-planner/TEST-AND-DEMONSTRATION.md) — full matrix

### Dashboard sync

Cloud install and start must call the repo scripts, not a hardcoded project folder:

```bash
bash .cursor/install.sh
bash .cursor/start.sh
```

`.cursor/resolve-root.sh` finds the checkout at `/workspace` or `/agent/repos/embabel-worlds-playground`. `bash scripts/check-cloud-env.sh` fails CI if a stale `cr-buying-planner` path returns.

## Secret scanning (local)

This repo uses **GitGuardian [ggshield](https://github.com/GitGuardian/ggshield)** via **pre-commit** (same pattern as `jmjava/tekton-dag`):

```bash
pip install pre-commit ggshield
pre-commit install
pre-commit run --all-files   # optional smoke
```

Commits are blocked if ggshield finds API keys, tokens, or private keys in staged changes. On the public GitHub repo, enable **Secret scanning** and **Push protection** under Settings → Code security and analysis. Optionally install the **GitGuardian** GitHub App for PR checks (same ggshield engine).
