#!/bin/bash
set -euo pipefail
ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-board-lan}"
HELPER=/usr/local/sbin/autodarts-board-lan
DROPIN=/etc/systemd/system/nftables.service.d/autodarts-board-lan.conf

# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"

if command -v nft >/dev/null 2>&1 && nft list table inet autodarts >/dev/null 2>&1; then
  while read -r handle; do
    [[ -n "$handle" ]] || continue
    nft delete rule inet autodarts input handle "$handle" 2>/dev/null || true
  done < <(nft -a list chain inet autodarts input 2>/dev/null \
    | awk '/dport[= ]*3180/ && /autodarts-board-lan/ { print $NF }')
fi
rm -f "$HELPER" "$DROPIN"
rmdir /etc/systemd/system/nftables.service.d 2>/dev/null || true
systemctl daemon-reload 2>/dev/null || true
quirk_purge_owned "$QUIRK_ID"
echo "Board LAN quirk removed (port 3180 closed again unless something else opened it)."
