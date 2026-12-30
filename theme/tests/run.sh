#!/usr/bin/env bash
# Run every test_*.sh in this directory; exit non-zero on the first failure.
set -euo pipefail
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! python3 -c 'import tomllib' 2>/dev/null && ! python3 -c 'import tomli' 2>/dev/null; then
  echo 'Tests require Python 3.11+ or tomli. See README.md under Tests.' >&2
  exit 1
fi
for tool in node stow jq; do
  command -v "$tool" >/dev/null || { echo "Missing test dependency: $tool" >&2; exit 1; }
done
# Ignore a developer's installed mode, schedule and environment overrides.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
for t in "$dir"/test_*.sh; do
  [ -e "$t" ] || continue
  echo "== $(basename "$t")"
  mkdir "$tmp/${t##*/}"
  env -i PATH="$PATH" HOME="$tmp/${t##*/}" TMPDIR="${TMPDIR:-/tmp}" LANG=en_US.UTF-8 bash "$t" || { echo "FAIL: $(basename "$t")" >&2; exit 1; }
done
echo "All tests passed"
