# kiosk-quirks

Central quirks catalog for [ad-kiosk](https://github.com/dartflight-labs/ad-kiosk).

**Community project** with [ad-kiosk](https://github.com/dartflight-labs/ad-kiosk) — not affiliated with Autodarts GmbH. Official Autodarts: [autodarts.io](https://autodarts.io) · [play.autodarts.com](https://play.autodarts.com).

Boards sync this repo via `QUIRKS_URL` + pinned `QUIRKS_REF`. First-party and community quirks both live here as packages.

## Layout

```text
catalog.json             # GENERATED index (CI / build-catalog.sh)
catalog/<id>.env         # generated transitional materialization
recommended.json         # first-desktop Recommended Quirks checklist (hand-edited)
packages/<id>/           # source of truth (quirk.env + VERSION + scripts)
packages/<id>/out/       # gitignored; pack-quirk.sh output
packages/_skeleton/      # copy-me (not listed)
scripts/new-quirk.sh
scripts/pack-quirk.sh    # → packages/<id>/out/<id>-<ver>.zip
scripts/build-catalog.sh
scripts/check-quirk.sh
```

Declare supported CPU arches in each `quirk.env` as `ARCHES=amd64 arm64` (space-separated). The kiosk hides and refuses enable on mismatch. Keep `recommended.json` free of personal-only quirks (e.g. no ax900).

## Add a quirk

```bash
./scripts/new-quirk.sh my-id
# edit packages/my-id/quirk.env, install.sh, VERSION …
./scripts/build-catalog.sh
./scripts/check-quirk.sh my-id
./scripts/pack-quirk.sh my-id   # upload-ready zip in packages/my-id/out/
```

Test on a board:

1. Fork this repo, push package (CI rebuilds `catalog.json`), point Advanced **Channel** / `QUIRKS_URL` at your fork, catalog-update; or
2. `sudo autodarts-quirks import zip packages/my-id/out/my-id-1.0.0.zip` (Advanced).

Open a PR into `dartflight-labs/kiosk-quirks` when ready for everyone. Metadata lives in **`packages/<id>/quirk.env`** + **`VERSION`**; merge/CI appends to **`catalog.json`**.

## License

MIT for scaffolding and first-party packages unless a package states otherwise.
