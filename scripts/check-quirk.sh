#!/usr/bin/env bash
# Validate package shape; optionally require catalog.json to include the id.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
check_one() {
  local id="$1"
  local pkg="${root}/packages/${id}"
  local err=0
  [[ "$id" != _* ]] || return 0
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
  # shellcheck disable=SC1090
  source "${pkg}/quirk.env"
  [[ "${ID:-}" == "$id" ]] || {
    echo "FAIL ${id}: quirk.env ID mismatch (${ID:-})" >&2
    err=1
  }
  if [[ -f "${root}/catalog.json" ]]; then
    python3 - "$root/catalog.json" "$id" <<'PY' || err=1
import json, sys
path, qid = sys.argv[1], sys.argv[2]
data = json.load(open(path, encoding="utf-8"))
ids = {q.get("id") for q in data.get("quirks") or []}
if qid not in ids:
    print(f"FAIL {qid}: not in catalog.json (run scripts/build-catalog.sh)", file=sys.stderr)
    raise SystemExit(1)
PY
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
  for d in "${root}/packages/"*/; do
    [[ -d "$d" ]] || continue
    base="$(basename "$d")"
    [[ "$base" == _* ]] && continue
    ids+=("$base")
  done
fi
rc=0
for id in "${ids[@]}"; do
  check_one "$id" || rc=1
done
exit "$rc"
