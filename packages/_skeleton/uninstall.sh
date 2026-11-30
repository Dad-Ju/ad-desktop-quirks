#!/bin/bash
# Optional. Runs on disable/remove before owned paths are purged by the kiosk.
set -euo pipefail

ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-example-quirk}"

# Undo anything install.sh did that was not recorded with quirk_track_path /
# quirk_write_conf_d / quirk_install_desktop_entry. The runner then calls
# quirk_purge_owned for tracked paths — do not purge here.

echo "Uninstall hooks for ${QUIRK_ID} (if any)."
