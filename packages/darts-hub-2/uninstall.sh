#!/bin/bash
set -euo pipefail
ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-darts-hub-2}"
LAUNCHER=/usr/local/bin/autodarts-darts-hub-2

# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"

if [[ -n "${KIOSK_USER:-}" ]]; then
  pkill -u "$KIOSK_USER" -x DartsHub >/dev/null 2>&1 || true
fi
rm -f "$LAUNCHER"
quirk_purge_owned "$QUIRK_ID"
echo "Darts-Hub 2.0 quirk removed (app tree under ~/dartshub kept)."
