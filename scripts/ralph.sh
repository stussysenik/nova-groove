#!/usr/bin/env bash
# Ralph-style goal loop for NOVA GROOVE (OpenCode):
# feed the agent the same goal prompt until the completion promise holds.
#
#   ./scripts/ralph.sh                       # default promise
#   ./scripts/ralph.sh "custom promise" 12   # custom promise + max iterations
set -uo pipefail
cd "$(dirname "$0")/.."

PROMISE="${1:-lua tests/test_game.lua passes and luac -p is clean across main/ and tests/}"
MAX="${2:-8}"

verify() {
  lua tests/test_game.lua >/dev/null 2>&1 || return 1
  find main tests -name '*.lua' -o -name '*.gui_script' -o -name '*.script' | \
    xargs luac -p >/dev/null 2>&1 || return 1
  return 0
}

for i in $(seq 1 "$MAX"); do
  echo "== ralph iteration $i/$MAX =="
  if verify; then
    echo "PROMISE MET: $PROMISE"
    exit 0
  fi
  opencode run "NOVA GROOVE (Defold rogue-lite). Goal: make the completion promise hold: ${PROMISE}.
Verify with: lua tests/test_game.lua  &&  git ls-files 'main/*.lua' 'main/*.script' 'main/*.gui_script' 'tests/*.lua' | xargs luac -p
Work minimally; Fennel sources in fnl/ are canonical (scripts/build-fnl.sh recompiles). Do not commit."
done

if verify; then
  echo "PROMISE MET (final check): $PROMISE"
  exit 0
fi
echo "PROMISE NOT MET after $MAX iterations"
exit 1
