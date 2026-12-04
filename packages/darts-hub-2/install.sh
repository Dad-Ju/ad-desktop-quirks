#!/bin/bash
# Darts-Hub 2.0 beta — separate from classic darts-hub (v1) quirk.
set -euo pipefail
ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-darts-hub-2}"
INSTALL_PY_URL="https://get.darts-hub.de/install-unix.py"
LAUNCHER=/usr/local/bin/autodarts-darts-hub-2

# shellcheck source=/dev/null
source "${ROOT}/modules/common.sh"
# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"
# shellcheck source=/dev/null
source "${ROOT}/modules/desktop.sh"

home="$(kiosk_home)"
target="${home}/dartshub"
bin="${target}/DartsHub"

# Soft warning if classic hub is enabled (both would fight for autostart attention).
state_v1="$(quirk_state_file darts-hub 2>/dev/null || true)"
if [[ -n "$state_v1" && -f "$state_v1" ]]; then
  ENABLED=0
  # shellcheck disable=SC1090
  source "$state_v1" 2>/dev/null || true
  if [[ "${ENABLED:-0}" == 1 ]]; then
    warn "Classic quirk darts-hub is also enabled — disable one of them to avoid two hubs on autostart"
  fi
fi

log "Installing Darts-Hub 2.0 (beta) into ${target}"

pkill -u "$KIOSK_USER" -x DartsHub >/dev/null 2>&1 || true
pkill -u "$KIOSK_USER" -f "${target}/DartsHub" >/dev/null 2>&1 || true

installer="$(mktemp -p /tmp autodarts-dartshub2-install.XXXXXX.py)"
chmod 0644 "$installer"
if ! curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 --connect-timeout 20 --max-time 120 \
  -o "$installer" "$INSTALL_PY_URL"; then
  rm -f "$installer"
  warn "Could not download Darts-Hub 2.0 installer"
  exit 1
fi
chown "$KIOSK_USER:$(kiosk_group)" "$installer"

# --channel/--mode/--directory/--no-start set; remaining prompts: autostart, desktop,
# continue-into-existing → no / no / yes (quirk owns launchers).
hub_ok=0
attempt=1
while [[ "$attempt" -le 4 ]]; do
  if run_as "$KIOSK_USER" bash -c "
    set -euo pipefail
    export HOME='${home}'
    printf '%s\n' no no yes | python3 '${installer}' \
      --channel beta \
      --mode gui \
      --directory '${target}' \
      --no-start
  "; then
    hub_ok=1
    break
  fi
  log "Darts-Hub 2.0 install failed (attempt ${attempt}). Retrying…"
  sleep $((attempt * 8))
  attempt=$((attempt + 1))
done
rm -f "$installer"

if [[ "$hub_ok" -ne 1 || ! -x "$bin" ]]; then
  warn "Darts-Hub 2.0 install failed (expected ${bin})"
  exit 1
fi

install -m 0755 /dev/stdin "$LAUNCHER" <<'EOF'
#!/bin/bash
# Launch Darts-Hub 2.0 from ~/dartshub/DartsHub.
set -u
home="${HOME:-}"
if [[ -z "$home" || ! -x "${home}/dartshub/DartsHub" ]]; then
  home="$(getent passwd "${USER:-dartsuser}" | cut -d: -f6)"
fi
hub="${home}/dartshub"
bin="${hub}/DartsHub"
[[ -x "$bin" ]] || exit 1
extract="${home}/.cache/dartshub-extract"
mkdir -p "$extract"
export DOTNET_BUNDLE_EXTRACT_BASE_DIR="$extract"
cd "$hub"
exec "$bin"
EOF
quirk_track_path "$QUIRK_ID" "$LAUNCHER"

icon="applications-games"
shared_icon=""
for candidate in \
  "${target}/dartshub-logo.png" \
  "${ROOT}/share/icons/darts-hub.png"; do
  if [[ -f "$candidate" ]]; then
    shared_icon="$(quirk_install_icon_file "$QUIRK_ID" "$candidate")"
    break
  fi
done
[[ -n "$shared_icon" ]] && icon="$shared_icon"

# Upstream installer shortcuts only — leave classic darts-hub quirk entries alone.
rm -f "${home}/Desktop/DartsHub-gui.desktop" \
  "${home}/Desktop/DartsHub.desktop" \
  "${home}/.config/autostart/dartshub.desktop"

quirk_install_desktop_entry "$QUIRK_ID" desktop "launcher" "Darts-Hub 2.0" "Darts-Hub 2.0" \
  "$LAUNCHER" "$icon"
quirk_install_desktop_entry "$QUIRK_ID" autostart "autostart" "Darts-Hub 2.0" "Darts-Hub 2.0" \
  "$LAUNCHER" "$icon"
quirk_write_conf_d "$QUIRK_ID" "DARTS_HUB_2=1"
stamp_desktop_order "$home" "${home}/Tools"

log "Darts-Hub 2.0 beta ready — desktop icon / autostart via ${LAUNCHER}"
