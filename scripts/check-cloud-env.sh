#!/usr/bin/env bash
# Guard Cloud Agent setup against stale checkout paths and missing boot scripts.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"

fail() {
  echo "check-cloud-env: $*" >&2
  exit 1
}

[[ -d buying-planner ]] || fail "buying-planner/ is missing"
[[ -f .cursor/install.sh ]] || fail ".cursor/install.sh is missing"
[[ -f .cursor/start.sh ]] || fail ".cursor/start.sh is missing"
[[ -f .cursor/resolve-root.sh ]] || fail ".cursor/resolve-root.sh is missing"
[[ -f .cursor/environment.json ]] || fail ".cursor/environment.json is missing"

stale_path='(^|[^[:alnum:]_-])cr-buying-planner(/|$)'
if grep -R --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv \
  --exclude=check-cloud-env.sh -nE "${stale_path}" . >/dev/null 2>&1; then
  grep -R --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv \
    --exclude=check-cloud-env.sh -nE "${stale_path}" . >&2 || true
  fail "stale cr-buying-planner path is still referenced"
fi

if grep -R --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv \
  --exclude=check-cloud-env.sh -n 'python3\.12-venv' . >/dev/null 2>&1; then
  grep -R --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=.venv \
    --exclude=check-cloud-env.sh -n 'python3\.12-venv' . >&2 || true
  fail "python3.12-venv is still referenced; use the unversioned python3-venv package"
fi

python3 - <<'PY'
import json
from pathlib import Path

cfg = json.loads(Path(".cursor/environment.json").read_text())
install = cfg.get("install", "")
start = cfg.get("start", "")
if install.strip() != "bash .cursor/install.sh":
    raise SystemExit(f"unexpected install command: {install!r}")
if start.strip() != "bash .cursor/start.sh":
    raise SystemExit(f"unexpected start command: {start!r}")
stale = "cr-" + "buying-planner"
blob = json.dumps(cfg)
if f"{stale}/" in blob or f"/{stale}" in blob:
    raise SystemExit("environment.json still references a renamed planner path")
print("environment.json install/start commands are current")
PY

grep -q 'command -v docker' .cursor/start.sh || fail "start.sh must skip Docker when it is not installed"
grep -q 'resolve_playground_root' .cursor/install.sh || fail "install.sh must resolve the checkout root"
grep -q 'resolve_playground_root' .cursor/start.sh || fail "start.sh must resolve the checkout root"

bash -n .cursor/install.sh
bash -n .cursor/start.sh
bash -n .cursor/resolve-root.sh
bash -n scripts/verify-local.sh
bash -n scripts/check-cloud-env.sh

echo "✓ check-cloud-env: Cloud Agent scripts look current"
