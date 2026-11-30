#!/usr/bin/env bash
# Scaffold packages/<id> from _skeleton and a catalog stub.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
id="${1:-}"
[[ -n "$id" && "$id" != *'/'* && "$id" != _* ]] || {
  echo "Usage: $0 <id>" >&2
  exit 1
}
skel="${root}/packages/_skeleton"
dest="${root}/packages/${id}"
catf="${root}/catalog/${id}.env"
[[ -d "$skel" ]] || {
  echo "missing skeleton at ${skel}" >&2
  exit 1
}
[[ ! -e "$dest" ]] || {
  echo "already exists: ${dest}" >&2
  exit 1
}
[[ ! -e "$catf" ]] || {
  echo "already exists: ${catf}" >&2
  exit 1
}
cp -a "$skel" "$dest"
# Point quirk.env ID at the new id (best-effort)
if [[ -f "${dest}/quirk.env" ]]; then
  if grep -q '^ID=' "${dest}/quirk.env"; then
    sed -i "s/^ID=.*/ID=${id}/" "${dest}/quirk.env"
  else
    printf 'ID=%s\n' "$id" | cat - "${dest}/quirk.env" >"${dest}/quirk.env.tmp"
    mv "${dest}/quirk.env.tmp" "${dest}/quirk.env"
  fi
fi
ver="$(tr -d '[:space:]' <"${dest}/VERSION" 2>/dev/null || true)"
ver="${ver:-1.0.0}"
cat >"$catf" <<EOF
ID=${id}
SOURCE=package
VERSION=${ver}
NAME_EN='${id}'
NAME_DE='${id}'
SUMMARY_EN='TODO: describe this quirk'
SUMMARY_DE='TODO: Beschreibung'
REBOOT_REQUIRED=0
ETA_MINUTES=5
EOF
echo "Created ${dest} and ${catf}"
