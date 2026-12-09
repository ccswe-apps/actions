#!/usr/bin/env bash
# detect: outputs tested (ROOT/package.json has scripts.test), root (absolute), lockfile, and
# node-version-file (ROOT/.nvmrc) or node-version (lts/*).
# run: npm ci (npm install --no-package-lock without a lockfile), then npm test, in ROOT.
set -euo pipefail

case "${1:-}" in
  detect)
    dir="$(cd "$ROOT" && pwd)"
    if [ ! -f "$dir/package.json" ]; then
      echo "npm-test: no package.json in $dir; skipped"
      echo "tested=false" >> "$GITHUB_OUTPUT"
      exit 0
    fi
    # A package.json that doesn't parse fails the build instead of silently skipping its tests.
    if ! jq empty "$dir/package.json"; then
      echo "::error file=package.json::npm-test: $dir/package.json isn't valid JSON"
      exit 1
    fi
    if ! jq -e '.scripts.test | type == "string"' "$dir/package.json" > /dev/null; then
      echo "npm-test: no \`test\` script in $dir/package.json; skipped"
      echo "tested=false" >> "$GITHUB_OUTPUT"
      exit 0
    fi
    {
      echo "tested=true"
      echo "root=$dir"
      if [ -f "$dir/package-lock.json" ]; then echo "lockfile=true"; else echo "lockfile=false"; fi
      if [ -f "$dir/.nvmrc" ]; then
        echo "node-version-file=$dir/.nvmrc"
      else
        echo "node-version=lts/*"
      fi
    } >> "$GITHUB_OUTPUT"
    ;;
  run)
    cd "$ROOT"
    if [ "$LOCKFILE" = true ]; then npm ci; else npm install --no-package-lock; fi
    npm test
    ;;
  *)
    echo "usage: npm-test.sh detect|run" >&2
    exit 2
    ;;
esac
