#!/usr/bin/env bash
set -u

status=0

check() {
  local label="$1"
  shift
  printf '\n== %s ==\n' "$label"
  if command -v "$1" >/dev/null 2>&1; then
    "$@" || status=1
  else
    echo "MISSING: $1"
    status=1
  fi
}

check "Node" node --version
check "npm" npm --version
check "npx" npx --version
check "Salesforce CLI" sf --version
check "OpenCode" opencode --version
check "Git" git --version

if command -v sf >/dev/null 2>&1; then
  printf '\n== Salesforce configuration ==\n'
  sf config get target-org || status=1
  printf '\n== Authorized orgs ==\n'
  sf org list || status=1
  printf '\n== Default org ==\n'
  sf org display || status=1
fi

exit "$status"
