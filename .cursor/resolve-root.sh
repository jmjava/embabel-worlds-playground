#!/usr/bin/env bash
# Resolve the playground repository root from the script location or common
# Cloud Agent checkout paths. Never depends on a hardcoded project folder name
# such as a previously renamed directory.

resolve_playground_root() {
  local candidate
  local script_root
  script_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

  for candidate in \
    "${PLAYGROUND_ROOT:-}" \
    "${script_root}" \
    /workspace \
    /agent/repos/embabel-worlds-playground \
    "$(pwd)"
  do
    [[ -n "${candidate}" ]] || continue
    if [[ -f "${candidate}/.cursor/install.sh" && -d "${candidate}/buying-planner" ]]; then
      printf '%s\n' "${candidate}"
      return 0
    fi
  done

  if command -v git >/dev/null 2>&1; then
    candidate="$(git rev-parse --show-toplevel 2>/dev/null || true)"
    if [[ -n "${candidate}" && -f "${candidate}/.cursor/install.sh" && -d "${candidate}/buying-planner" ]]; then
      printf '%s\n' "${candidate}"
      return 0
    fi
  fi

  echo "Could not find embabel-worlds-playground root." >&2
  echo "Expected .cursor/install.sh and buying-planner/ under the checkout." >&2
  return 1
}
