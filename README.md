# kiosk-quirks

Central quirks catalog for [ad-kiosk](https://github.com/dartflight-labs/ad-kiosk).

**Community project** with [ad-kiosk](https://github.com/dartflight-labs/ad-kiosk) — not affiliated with Autodarts GmbH. Official Autodarts: [autodarts.io](https://autodarts.io) · [play.autodarts.com](https://play.autodarts.com).

Boards sync this repo via `QUIRKS_URL` + pinned `QUIRKS_REF`. First-party and community quirks both live here as packages.

## Layout

```text
catalog/<id>.env       # reviewed index (metadata only)
packages/<id>/         # installable quirk packages
packages/_skeleton/    # copy-me scaffold (not in catalog)
docs/                  # authoring + API notes
scripts/new-quirk.sh   # create packages/<id> + catalog stub
scripts/check-quirk.sh
```

## Add a quirk

```bash
./scripts/new-quirk.sh my-id
# edit packages/my-id/ …
./scripts/check-quirk.sh my-id
```

Test on a board:

1. Fork this repo, push your package + catalog entry, point Advanced **Channel** / `QUIRKS_URL` at your fork, catalog-update; or
2. Zip `packages/my-id/` and `sudo autodarts-quirks import zip ./my-id.zip` (Advanced).

Open a PR into `dartflight-labs/kiosk-quirks` when ready for everyone.

## Catalog entry

```bash
ID=uvc
SOURCE=package
VERSION=1.0.0
NAME_EN='…'
NAME_DE='…'
SUMMARY_EN='…'
SUMMARY_DE='…'
REBOOT_REQUIRED=0
ETA_MINUTES=5
```

`SOURCE=package` always means `packages/<id>/` in **this** channel checkout.

## License

MIT for scaffolding and first-party packages unless a package states otherwise.
