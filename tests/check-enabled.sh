#!/usr/bin/env bash
# Render the fixtures and check that `enabled: false` removes every badge.
set -euo pipefail

cd "$(dirname "$0")"
rsync -a --delete ../_extensions/ _extensions/
quarto render . >/dev/null

fail=0
for value in 1.2.3 4.5.6; do
  if ! grep -q "quarto-badge.*${value}" _enabled-fixture.html; then
    echo "FAIL: the enabled page has no badge for ${value}." >&2
    fail=1
  fi
  if grep -q "${value}" _disabled-fixture.html; then
    echo "FAIL: the disabled page still has the value ${value}." >&2
    fail=1
  fi
done
for marker in 'quarto-badge' 'badge.css' '?badge'; do
  if grep -q -- "${marker}" _disabled-fixture.html; then
    echo "FAIL: the disabled page still has '${marker}'." >&2
    fail=1
  fi
done
if [ "${fail}" -eq 0 ]; then
  echo "OK: the enabled switch works."
fi
exit "${fail}"
