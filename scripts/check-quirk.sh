#!/usr/bin/env bash
# Validate package + catalog shape for one id (or all catalog entries).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
check_one() {
  local id="$1"
  local pkg="${root}/packages/${id}"
  local cat="${root}/catalog/${id}.env"
  local err=0
  [[ "$id" != _* ]] || return 0
  if [[ ! -f "$cat" ]]; then
    echo "FAIL ${id}: missing catalog/${id}.env" >&2
    return 1
  fi
  # shellcheck disable=SC1090
  source "$cat"
  [[ "${ID:-}" == "$id" ]] || {
    echo "FAIL ${id}: catalog ID mismatch (${ID:-})" >&2
    err=1
  }
  [[ "${SOURCE:-}" == "package" ]] || {
    echo "FAIL ${id}: SOURCE must be package" >&2
    err=1
  }
  [[ -d "$pkg" ]] || {
    echo "FAIL ${id}: missing packages/${id}" >&2
    return 1
  }
  [[ -f "${pkg}/install.sh" && -f "${pkg}/quirk.env" && -f "${pkg}/VERSION" ]] || {
    echo "FAIL ${id}: need install.sh, quirk.env, VERSION" >&2
    err=1
  }
  if [[ -f "${pkg}/install.sh" && ! -x "${pkg}/install.sh" ]]; then
    echo "WARN ${id}: install.sh not executable" >&2
  fi
  if [[ "$err" -eq 0 ]]; then
    echo "OK ${id}"
  fi
  return "$err"
}
ids=()
if [[ $# -gt 0 ]]; then
  ids=("$@")
else
  for f in "${root}/catalog/"*.env; do
    [[ -f "$f" ]] || continue
    ids+=("$(basename "$f" .env)")
  done
fi
rc=0
for id in "${ids[@]}"; do
  check_one "$id" || rc=1
done
exit "$rc"
