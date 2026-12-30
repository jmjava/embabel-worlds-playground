#!/usr/bin/env bash
# Idempotent dev / Cloud Agent Build install for embabel-worlds-playground.
# Local: bash .cursor/install.sh
# Verify: bash scripts/verify-local.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=resolve-root.sh
source "${SCRIPT_DIR}/resolve-root.sh"

ROOT="$(resolve_playground_root)"
PLANNER="${ROOT}/buying-planner"
AGENT="${PLANNER}/agent"
MOCK_API="${PLANNER}/mock-api"

if [[ ! -d "${PLANNER}" || ! -d "${AGENT}" || ! -d "${MOCK_API}" ]]; then
  echo "buying-planner layout is incomplete under ${ROOT}" >&2
  exit 1
fi

install_system_deps() {
  if [[ "${PLAYGROUND_INSTALL_SKIP_SYSTEM_DEPS:-}" == "1" ]]; then
    return 0
  fi
  if ! command -v sudo >/dev/null 2>&1; then
    return 0
  fi

  local pkgs=()
  if ! command -v python3 >/dev/null 2>&1; then
    pkgs+=(python3 python3-pip python3-venv)
  else
    python3 -c "import venv, ensurepip" >/dev/null 2>&1 || pkgs+=(python3-venv)
    python3 -m pip --version >/dev/null 2>&1 || pkgs+=(python3-pip)
  fi
  command -v java >/dev/null 2>&1 || pkgs+=(openjdk-21-jdk)
  command -v mvn >/dev/null 2>&1 || pkgs+=(maven)
  command -v node >/dev/null 2>&1 || pkgs+=(nodejs)
  command -v npm >/dev/null 2>&1 || pkgs+=(npm)

  if ((${#pkgs[@]} == 0)); then
    return 0
  fi

  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
}

echo "▸ embabel-worlds-playground install (root=${ROOT})"
install_system_deps

echo "▸ mock-api Python venv"
cd "${MOCK_API}"
if [[ ! -x .venv/bin/uvicorn ]]; then
  python3 -m venv .venv
  .venv/bin/pip install --disable-pip-version-check -r requirements.txt
fi

echo "▸ Playwright npm deps"
cd "${PLANNER}"
if [[ -f package-lock.json ]]; then
  npm ci
else
  npm install
fi
if [[ "${CI:-}" == "true" || "${PLAYGROUND_INSTALL_CHROMIUM:-}" == "1" ]]; then
  npx playwright install chromium
fi

echo "▸ Maven agent (resolve + unit tests)"
cd "${AGENT}"
mvn -B -q test

echo "✓ Install complete. Run: bash scripts/verify-local.sh"
