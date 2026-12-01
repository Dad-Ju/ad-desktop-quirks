#!/bin/bash
# Open TCP 3180 on the LAN firewall (nftables). Soft apply restarts nftables;
# ExecStartPost re-applies this after /etc/nftables.conf (flush ruleset).
set -euo pipefail

ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-board-lan}"
HELPER=/usr/local/sbin/autodarts-board-lan
DROPIN_DIR=/etc/systemd/system/nftables.service.d
DROPIN="${DROPIN_DIR}/autodarts-board-lan.conf"

# shellcheck source=/dev/null
source "${ROOT}/modules/common.sh"
# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"

install -m 0755 /dev/stdin "$HELPER" <<'EOF'
#!/bin/bash
# Add tcp dport 3180 accept to inet autodarts input (kiosk firewall).
set -euo pipefail
command -v nft >/dev/null 2>&1 || exit 0
nft list table inet autodarts >/dev/null 2>&1 || exit 0

# Drop prior board-lan rules (comment-tagged), then add one.
while read -r handle; do
  [[ -n "$handle" ]] || continue
  nft delete rule inet autodarts input handle "$handle" 2>/dev/null || true
done < <(nft -a list chain inet autodarts input 2>/dev/null \
  | awk '/dport[= ]*3180/ && /autodarts-board-lan/ { print $NF }')

nft add rule inet autodarts input tcp dport 3180 accept comment \"autodarts-board-lan\"
EOF

install -d "$DROPIN_DIR"
cat >"$DROPIN" <<EOF
[Service]
ExecStartPost=-${HELPER}
EOF

quirk_track_path "$QUIRK_ID" "$HELPER"
quirk_track_path "$QUIRK_ID" "$DROPIN"
quirk_write_conf_d "$QUIRK_ID" "BOARD_LAN=1"

systemctl daemon-reload
if systemctl is-active --quiet nftables.service; then
  "$HELPER" || warn "Could not apply board-lan nftables rule"
else
  systemctl start nftables.service || warn "nftables start failed"
  "$HELPER" || true
fi

log "Board LAN quirk enabled — TCP 3180 open (http://<this-host>:3180 from the LAN)"
