#!/usr/bin/env bash
# Per-boot Cloud Agent start: fixture demo on 8900/8901, Docker only when present.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=resolve-root.sh
source "${SCRIPT_DIR}/resolve-root.sh"

ROOT="$(resolve_playground_root)"
cd "${ROOT}"

wait_http() {
  local url="$1"
  local _
  for _ in $(seq 1 30); do
    if curl -fsS "${url}" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "Timed out waiting for ${url}" >&2
  return 1
}

start_docker_if_present() {
  command -v docker >/dev/null 2>&1 || return 0
  if sudo docker info >/dev/null 2>&1; then
    return 0
  fi
  if command -v service >/dev/null 2>&1 && [[ -x /usr/sbin/service || -x /usr/bin/service ]]; then
    sudo service docker start
  elif command -v dockerd >/dev/null 2>&1; then
    sudo dockerd >/tmp/dockerd.log 2>&1 &
  else
    echo "docker is installed but the daemon could not be started" >&2
    return 1
  fi
  local _
  for _ in $(seq 1 30); do
    if sudo docker info >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "Docker daemon did not become ready" >&2
  return 1
}

start_buying_demo() {
  if curl -fsS "http://127.0.0.1:8900/api/health" >/dev/null 2>&1 \
    && curl -fsS "http://127.0.0.1:8901/" >/dev/null 2>&1; then
    return 0
  fi

  if command -v tmux >/dev/null 2>&1; then
    if ! tmux has-session -t buying-demo 2>/dev/null; then
      tmux new-session -d -s buying-demo "cd '${ROOT}' && bash buying-planner/run-demo.sh >>/tmp/buying-demo.log 2>&1"
    fi
  else
    bash buying-planner/run-demo.sh >>/tmp/buying-demo.log 2>&1 &
  fi

  wait_http "http://127.0.0.1:8900/api/health"
  wait_http "http://127.0.0.1:8901/"
}

start_docker_if_present
start_buying_demo

echo "✓ buying-planner demo ready (API :8900, UI :8901)"
