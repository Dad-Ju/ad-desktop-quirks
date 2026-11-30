#!/usr/bin/env bash
# Build an Advanced-import-ready zip under packages/<id>/out/ (gitignored).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
id="${1:-}"
[[ -n "$id" && "$id" != _* && "$id" != *'/'* ]] || {
  echo "Usage: $0 <id>" >&2
  exit 1
}
pkg="${root}/packages/${id}"
[[ -d "$pkg" ]] || {
  echo "missing ${pkg}" >&2
  exit 1
}
[[ -f "${pkg}/install.sh" && -f "${pkg}/quirk.env" ]] || {
  echo "${id}: need install.sh and quirk.env" >&2
  exit 1
}
ver="$(tr -d '[:space:]' <"${pkg}/VERSION" 2>/dev/null || true)"
ver="${ver:-0.0.0}"
out="${pkg}/out"
mkdir -p "$out"
zip_path="${out}/${id}-${ver}.zip"
rm -f "$zip_path"
# Zip package root contents; exclude out/ and VCS junk (python so zip(1) is optional).
python3 - "$pkg" "$zip_path" <<'PY'
import sys, zipfile
from pathlib import Path
pkg, zip_path = Path(sys.argv[1]), Path(sys.argv[2])
skip_dirs = {".git", "out", "__pycache__"}
with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for path in sorted(pkg.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(pkg)
        if any(p in skip_dirs for p in rel.parts):
            continue
        if path.name.endswith(("~", ".swp")):
            continue
        zf.write(path, rel.as_posix())
print(zip_path)
PY
echo "$zip_path"
