#!/usr/bin/env bash
# Rebuild catalog.json from packages/*/quirk.env + VERSION (source of truth).
# Optionally materializes catalog/<id>.env for transitional kiosk readers.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out_json="${root}/catalog.json"
legacy_dir="${root}/catalog"
materialize_env="${MATERIALIZE_ENV:-1}"

python3 - "$root" "$out_json" "$legacy_dir" "$materialize_env" <<'PY'
import json, os, re, sys
from pathlib import Path

root = Path(sys.argv[1])
out_json = Path(sys.argv[2])
legacy_dir = Path(sys.argv[3])
materialize = sys.argv[4] != "0"
packages = root / "packages"

def parse_env(path: Path) -> dict[str, str]:
    data: dict[str, str] = {}
    if not path.is_file():
        return data
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, val = line.partition("=")
        key = key.strip()
        val = val.strip()
        if (val.startswith("'") and val.endswith("'")) or (val.startswith('"') and val.endswith('"')):
            val = val[1:-1]
        data[key] = val
    return data

def shell_quote(s: str) -> str:
    return "'" + s.replace("'", "'\"'\"'") + "'"

quirks = []
for pkg in sorted(packages.iterdir()):
    if not pkg.is_dir() or pkg.name.startswith("_"):
        continue
    env = parse_env(pkg / "quirk.env")
    qid = env.get("ID") or pkg.name
    if qid != pkg.name:
        print(f"WARN {pkg.name}: quirk.env ID={qid} (using folder name)", file=sys.stderr)
        qid = pkg.name
    ver = (pkg / "VERSION").read_text(encoding="utf-8").strip() if (pkg / "VERSION").is_file() else ""
    ver = ver or env.get("VERSION") or "0.0.0"
    arches_raw = (env.get("ARCHES") or "amd64 arm64").strip()
    arches = [a for a in arches_raw.replace(",", " ").split() if a]
    if not arches:
        arches = ["amd64", "arm64"]
    entry = {
        "id": qid,
        "source": "package",
        "version": ver,
        "name_en": env.get("NAME_EN") or qid,
        "name_de": env.get("NAME_DE") or env.get("NAME_EN") or qid,
        "summary_en": env.get("SUMMARY_EN") or "",
        "summary_de": env.get("SUMMARY_DE") or "",
        "reboot_required": env.get("REBOOT_REQUIRED", "0") in ("1", "true", "yes"),
        "eta_minutes": int(env.get("ETA_MINUTES") or "5"),
        "arches": arches,
    }
    quirks.append(entry)

catalog = {"version": 1, "quirks": quirks}
out_json.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(f"wrote {out_json} ({len(quirks)} quirks)")

if materialize:
    legacy_dir.mkdir(parents=True, exist_ok=True)
    keep = set()
    for e in quirks:
        keep.add(e["id"])
        path = legacy_dir / f"{e['id']}.env"
        arches = " ".join(e.get("arches") or ["amd64", "arm64"])
        lines = [
            f"ID={e['id']}",
            "SOURCE=package",
            f"VERSION={e['version']}",
            f"NAME_EN={shell_quote(e['name_en'])}",
            f"NAME_DE={shell_quote(e['name_de'])}",
            f"SUMMARY_EN={shell_quote(e['summary_en'])}",
            f"SUMMARY_DE={shell_quote(e['summary_de'])}",
            f"REBOOT_REQUIRED={1 if e['reboot_required'] else 0}",
            f"ETA_MINUTES={e['eta_minutes']}",
            f"ARCHES={shell_quote(arches)}",
            "",
        ]
        path.write_text("\n".join(lines), encoding="utf-8")
    for stale in legacy_dir.glob("*.env"):
        if stale.stem not in keep:
            stale.unlink()
            print(f"removed stale {stale.name}")
PY
