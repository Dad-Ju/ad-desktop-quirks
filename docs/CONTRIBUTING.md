# Contributing a quirk

1. Fork [kiosk-quirks](https://github.com/dartflight-labs/kiosk-quirks).
2. `./scripts/new-quirk.sh <id>` and implement `packages/<id>/`.
3. Test: point a board’s `QUIRKS_URL` at your fork (Advanced channel), or `import zip` the package folder.
4. PR into `dartflight-labs/kiosk-quirks` with `catalog/<id>.env` + package.
5. After merge, fleets pick it up on **catalog-update**.

Copy an existing package under `packages/` if that is clearer than `_skeleton`.

Kiosk helper API (`quirk_write_conf_d`, desktop entries, etc.): see ad-kiosk wiki Quirks-Dev once published under `dartflight-labs/ad-kiosk`.
