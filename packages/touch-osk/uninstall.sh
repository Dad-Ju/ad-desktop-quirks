#!/bin/bash
set -euo pipefail
ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-touch-osk}"
XORG_CONF=/etc/X11/xorg.conf.d/40-autodarts-touch.conf
APPLY=/usr/local/bin/autodarts-touch-osk-apply
OSK=/usr/local/bin/autodarts-osk

# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"

# Strip tint2 OSK block from the kiosk user's config (soft-apply will also reset).
if [[ -n "${KIOSK_USER:-}" ]]; then
  home="$(getent passwd "$KIOSK_USER" | cut -d: -f6 || true)"
  tint2="${home}/.config/tint2/tint2rc"
  if [[ -n "$home" && -f "$tint2" ]]; then
    tmp="$(mktemp)"
    awk '
      $0 == "# autodarts-touch-osk begin" { skip=1; next }
      $0 == "# autodarts-touch-osk end" { skip=0; next }
      skip { next }
      { print }
    ' "$tint2" >"$tmp"
    mv "$tmp" "$tint2"
    chown "$KIOSK_USER:$(id -gn "$KIOSK_USER" 2>/dev/null || echo "$KIOSK_USER")" "$tint2" 2>/dev/null || true
  fi
  pkill -u "$KIOSK_USER" -x onboard >/dev/null 2>&1 || true
fi

rm -f "$XORG_CONF" "$APPLY" "$OSK"
quirk_purge_owned "$QUIRK_ID"
echo "Touch + OSK quirk removed — reboot (or restart X) to restore unclutter / input defaults."
