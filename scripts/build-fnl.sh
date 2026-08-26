#!/usr/bin/env bash
# Compile canonical Fennel sources (fnl/*.fnl) into Defold-loadable Lua (main/*.lua).
set -euo pipefail
cd "$(dirname "$0")/.."
for f in fnl/*.fnl; do
  base="$(basename "$f" .fnl)"
  fennel --compile "$f" > "main/${base}.lua"
  luac -p "main/${base}.lua"
  echo "fnl/${base}.fnl -> main/${base}.lua"
done
