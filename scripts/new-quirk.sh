#!/usr/bin/env bash
# Scaffold packages/<id> from _skeleton. Run build-catalog.sh before PR.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
id="${1:-}"
[[ -n "$id" && "$id" != *'/'* && "$id" != _* ]] || {
  echo "Usage: $0 <id>" >&2
  exit 1
}
skel="${root}/packages/_skeleton"
dest="${root}/packages/${id}"
[[ -d "$skel" ]] || {
  echo "missing skeleton at ${skel}" >&2
  exit 1
}
[[ ! -e "$dest" ]] || {
  echo "already exists: ${dest}" >&2
  exit 1
}
cp -a "$skel" "$dest"
rm -rf "${dest}/out"
if [[ -f "${dest}/quirk.env" ]]; then
  if grep -q '^ID=' "${dest}/quirk.env"; then
    sed -i "s/^ID=.*/ID=${id}/" "${dest}/quirk.env"
  else
    printf 'ID=%s\n' "$id" | cat - "${dest}/quirk.env" >"${dest}/quirk.env.tmp"
    mv "${dest}/quirk.env.tmp" "${dest}/quirk.env"
  fi
fi
echo "Created ${dest}"
echo "Next: edit the package, then: ./scripts/build-catalog.sh && ./scripts/pack-quirk.sh ${id}"
