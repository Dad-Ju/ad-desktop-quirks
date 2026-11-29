# Autodarts desktop — quirk template

**Use this template** to start a community or personal quirk for [autodarts-desktop](https://github.com/Dad-Ju/autodarts-desktop).

GitHub: **[Use this template](https://github.com/Dad-Ju/ad-desktop-quirks/generate)** → rename `ID` / files → publish → ask for a catalog pin in autodarts-desktop.

Full author docs: [Quirks for developers](https://github.com/Dad-Ju/autodarts-desktop/wiki/Quirks-Dev) · user guide: [Quirks](https://github.com/Dad-Ju/autodarts-desktop/wiki/Quirks).

## Package shape

```text
quirk.env            # ID, NAME_EN/DE, SUMMARY_*, REBOOT_REQUIRED, ETA_MINUTES
VERSION              # MAJOR.MINOR.PATCH
install.sh           # idempotent install/upgrade (runs as root)
uninstall.sh         # optional; clean disable/remove hooks
detect.sh            # optional; exit 0 if hardware looks present
config.schema.json   # optional; Settings → Config fields
```

Helpers available from the kiosk tree when `install.sh` runs (`source …/modules/quirks.sh`):

| Helper | Purpose |
| --- | --- |
| `quirk_write_conf_d` | `/etc/autodarts-runner.conf.d/<id>.conf` |
| `quirk_install_desktop_entry` | Desktop / Tools / autostart (`quirk-<id>-*.desktop`) |
| `quirk_track_path` | Record any other path for purge on disable/remove |
| `quirk_install_icon_file` | Shared icon under quirks-icons |

Do **not** inject into the Openbox root menu.

## Local test (developer import)

On a kiosk with **Advanced** mode on:

```bash
sudo autodarts-quirks import git https://github.com/YOU/your-quirk.git
# or: sudo autodarts-quirks import git https://github.com/YOU/your-quirk.git main
sudo autodarts-quirks enable example-quirk
```

Replace `example-quirk` with your `ID` from `quirk.env`.

## Catalog pin (reviewed installs)

Default clients only install quirks listed in autodarts-desktop `quirks/catalog/`. Open a PR or issue there with:

```bash
ID=your-id
SOURCE_URL=https://github.com/YOU/your-quirk.git
GIT_COMMIT=<full sha>
VERSION=1.0.0
NAME_EN='…'
NAME_DE='…'
SUMMARY_EN='…'
SUMMARY_DE='…'
REBOOT_REQUIRED=0
ETA_MINUTES=5
```

Pinned commit only by default; compromise of your default branch does nothing until a new pin is merged.

## Settings JSON

Optional `config.schema.json` → fields under Settings → Config. Values live in:

`/var/lib/autodarts-runner/config/quirks/<id>.json`

API contract: [share/config/README.md](https://github.com/Dad-Ju/autodarts-desktop/blob/main/share/config/README.md).

## License

MIT for this template scaffolding. Your quirk may use any license you choose — state it clearly in your fork.
