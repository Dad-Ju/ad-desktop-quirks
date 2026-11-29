#!/bin/bash
# Idempotent install/upgrade. Runs as root with:
#   ROOT / INSTALL_ROOT  — kiosk tree (/opt/autodarts-runner)
#   KIOSK_USER           — desktop account
#   QUIRK_ID             — catalog id (same as ID in quirk.env)
set -euo pipefail

ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-example-quirk}"

# shellcheck source=/dev/null
source "${ROOT}/modules/common.sh"
# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"

log "Installing quirk ${QUIRK_ID}"

# Example: conf.d drop-in so disable/remove can drop it cleanly.
quirk_write_conf_d "$QUIRK_ID" "EXAMPLE_QUIRK=1"

# Example: track a file you install (hooks, binaries, icons, …).
# install -m 0755 "${ROOT}/…" /usr/local/bin/example-quirk
# quirk_track_path "$QUIRK_ID" /usr/local/bin/example-quirk

# Example: desktop / Tools / autostart launcher (owned; removable).
# quirk_install_desktop_entry "$QUIRK_ID" desktop "launcher" \
#   "Example" "Beispiel" "/usr/local/bin/example-quirk" "applications-other"

# Optional: read Settings JSON if you ship config.schema.json
# cfg="/var/lib/autodarts-runner/config/quirks/${QUIRK_ID}.json"

log "Quirk ${QUIRK_ID} install finished"
