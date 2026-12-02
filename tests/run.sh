#!/usr/bin/env bash
# Renders the fixtures and checks the `enabled` switch of the filter.
set -euo pipefail

cd "$(dirname "$0")"

failures=0
fail() {
  echo "FAIL: $1" >&2
  failures=$((failures + 1))
}

quarto render >/dev/null 2>render.log || {
  cat render.log >&2
  exit 1
}
rm -f render.log

tag='property="og:title"'

grep -q "${tag}" _enabled-fixture.html || fail "enabled deck: expected og:title tag"
for page in _disabled-fixture _disabled-string-fixture; do
  if grep -q "${tag}" "${page}.html"; then
    fail "${page}: og:title tag present with enabled: false"
  fi
done
if grep -q "${tag}" _html-fixture.html; then
  fail "html output: og:title tag present, filter should do nothing"
fi

if [ "${failures}" -gt 0 ]; then
  exit 1
fi
echo "OK: enabled switch behaves as expected."
