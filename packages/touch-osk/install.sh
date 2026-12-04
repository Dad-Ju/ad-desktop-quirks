#!/bin/bash
# Touchscreen-friendly desktop + Onboard OSK (tint2 menu-bar toggle).
set -euo pipefail

ROOT="${ROOT:-${INSTALL_ROOT:-/opt/autodarts-runner}}"
QUIRK_ID="${QUIRK_ID:-touch-osk}"
XORG_CONF=/etc/X11/xorg.conf.d/40-autodarts-touch.conf
APPLY=/usr/local/bin/autodarts-touch-osk-apply
OSK=/usr/local/bin/autodarts-osk

# shellcheck source=/dev/null
source "${ROOT}/modules/common.sh"
# shellcheck source=/dev/null
source "${ROOT}/modules/quirks.sh"

if declare -F apt_install >/dev/null 2>&1; then
  pkgs=()
  package_available onboard && pkgs+=(onboard)
  package_available xserver-xorg-input-libinput && pkgs+=(xserver-xorg-input-libinput)
  package_available at-spi2-core && pkgs+=(at-spi2-core)
  if ((${#pkgs[@]})); then
    apt_install "${pkgs[@]}" || warn "Some touch-osk packages failed to install"
  fi
fi
command -v onboard >/dev/null 2>&1 || warn "onboard not installed — OSK button will no-op until the package is available"

install -d /etc/X11/xorg.conf.d
cat >"$XORG_CONF" <<'EOF'
# Managed by autodarts quirk touch-osk — do not edit by hand.
Section "InputClass"
    Identifier "Autodarts touchscreens"
    MatchIsTouchscreen "on"
    Driver "libinput"
    Option "Tapping" "on"
    Option "TappingDrag" "on"
EndSection
EOF
quirk_track_path "$QUIRK_ID" "$XORG_CONF"

install -m 0755 /dev/stdin "$OSK" <<'EOF'
#!/bin/bash
# Toggle Onboard visibility (starts it if needed).
set -euo pipefail
export DISPLAY="${DISPLAY:-:0}"
if [[ -z "${XDG_RUNTIME_DIR:-}" && -d "/run/user/$(id -u)" ]]; then
  export XDG_RUNTIME_DIR="/run/user/$(id -u)"
fi
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && -n "${XDG_RUNTIME_DIR:-}" && -S "${XDG_RUNTIME_DIR}/bus" ]]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=${XDG_RUNTIME_DIR}/bus"
fi

if ! command -v onboard >/dev/null 2>&1; then
  echo "onboard is not installed" >&2
  exit 1
fi

dbus_toggle() {
  command -v dbus-send >/dev/null 2>&1 || return 1
  dbus-send --session --type=method_call \
    --dest=org.onboard.Onboard \
    /org/onboard/Onboard/Keyboard \
    org.onboard.Onboard.Keyboard.ToggleVisible >/dev/null 2>&1
}

if pgrep -u "$(id -u)" -x onboard >/dev/null 2>&1; then
  dbus_toggle && exit 0
  pkill -u "$(id -u)" -x onboard >/dev/null 2>&1 || true
  exit 0
fi

nohup onboard --not-show-in-taskbar >/dev/null 2>&1 &
# Give DBus a moment, then ensure visible.
for _ in 1 2 3 4 5; do
  sleep 0.2
  dbus_toggle && exit 0
done
exit 0
EOF
quirk_track_path "$QUIRK_ID" "$OSK"

install -m 0755 /dev/stdin "$APPLY" <<'EOF'
#!/bin/bash
# Idempotent: single-click desktop, tint2 OSK button, kill unclutter.
# Safe to run after soft-apply (which rewrites tint2rc / libfm).
set -euo pipefail

home="${HOME:-}"
if [[ -z "$home" || "$home" == / ]]; then
  if [[ -n "${KIOSK_USER:-}" ]]; then
    home="$(getent passwd "$KIOSK_USER" | cut -d: -f6)"
  fi
fi
[[ -n "$home" && -d "$home" ]] || exit 0

owner="$(stat -c '%U' "$home" 2>/dev/null || true)"
group="$(stat -c '%G' "$home" 2>/dev/null || true)"
write_as_user() {
  local path="$1"
  local content="$2"
  printf '%s\n' "$content" >"$path"
  if [[ -n "$owner" && -n "$group" ]]; then
    chown "$owner:$group" "$path" 2>/dev/null || true
  fi
}

# --- libfm / pcmanfm: one tap opens desktop icons ---
install -d "${home}/.config/libfm" "${home}/.config/pcmanfm/default"
if [[ -n "$owner" && -n "$group" ]]; then
  chown "$owner:$group" "${home}/.config/libfm" "${home}/.config/pcmanfm" "${home}/.config/pcmanfm/default" 2>/dev/null || true
fi

libfm="${home}/.config/libfm/libfm.conf"
if [[ -f "$libfm" ]] && grep -q '^\[config\]' "$libfm"; then
  if grep -q '^single_click=' "$libfm"; then
    sed -i 's/^single_click=.*/single_click=1/' "$libfm"
  else
    sed -i '/^\[config\]/a single_click=1' "$libfm"
  fi
  grep -q '^quick_exec=' "$libfm" || sed -i '/^\[config\]/a quick_exec=1' "$libfm"
else
  write_as_user "$libfm" $'[config]\nquick_exec=1\nsingle_click=1\n\n[ui]\nbig_icon_size=88'
fi

pcman="${home}/.config/pcmanfm/default/pcmanfm.conf"
if [[ -f "$pcman" ]] && grep -q '^\[config\]' "$pcman"; then
  if grep -q '^single_click=' "$pcman"; then
    sed -i 's/^single_click=.*/single_click=1/' "$pcman"
  else
    sed -i '/^\[config\]/a single_click=1' "$pcman"
  fi
  grep -q '^quick_exec=' "$pcman" || sed -i '/^\[config\]/a quick_exec=1' "$pcman"
else
  write_as_user "$pcman" $'[config]\nquick_exec=1\nsingle_click=1'
fi

# --- Onboard compact defaults ---
install -d "${home}/.config/onboard"
if [[ -n "$owner" && -n "$group" ]]; then
  chown "$owner:$group" "${home}/.config/onboard" 2>/dev/null || true
fi
onboard_conf="${home}/.config/onboard/onboard.conf"
if [[ ! -f "$onboard_conf" ]]; then
  write_as_user "$onboard_conf" $'[main]\nlayout=Compact\nxembed-onboard=False\nstart-minimized=False\nshow-status-icon=False'
fi

# --- tint2 OSK executor (soft-apply-safe markers) ---
tint2="${home}/.config/tint2/tint2rc"
if [[ -f "$tint2" ]]; then
  begin='# autodarts-touch-osk begin'
  end='# autodarts-touch-osk end'
  block=$(
    cat <<'BLOCK'
# autodarts-touch-osk begin
execp = new
execp_command = printf OSK
execp_lclick_command = /usr/local/bin/autodarts-osk
execp_interval = 0
execp_has_icon = 0
execp_continuous = 0
execp_centered = 1
execp_font = DejaVu Sans 11
execp_font_color = #f2f2f2 100
execp_padding = 8 0 4
execp_background_id = 0
# autodarts-touch-osk end
BLOCK
  )
  if grep -qF "$begin" "$tint2"; then
    tmp="$(mktemp)"
    awk -v b="$begin" -v e="$end" '
      $0 == b { skip=1; next }
      $0 == e { skip=0; next }
      skip { next }
      { print }
    ' "$tint2" >"$tmp"
    mv "$tmp" "$tint2"
  fi
  printf '\n%s\n' "$block" >>"$tint2"

  # Ensure panel_items has one E per execp (stock is TEEESC = 3 executors).
  if grep -q '^panel_items =' "$tint2"; then
    items="$(grep '^panel_items =' "$tint2" | head -1 | sed 's/^panel_items = //')"
    e_count="$(printf '%s' "$items" | tr -cd 'E' | wc -c)"
    execp_count="$(grep -c '^execp = new' "$tint2" || true)"
    while [[ "$e_count" -lt "$execp_count" ]]; do
      # Insert an E before the first S (systray) when present, else append.
      if printf '%s' "$items" | grep -q 'S'; then
        items="$(printf '%s' "$items" | sed 's/S/ES/')"
      else
        items="${items}E"
      fi
      e_count=$((e_count + 1))
    done
    sed -i "s/^panel_items = .*/panel_items = ${items}/" "$tint2"
  fi
  if [[ -n "$owner" && -n "$group" ]]; then
    chown "$owner:$group" "$tint2" 2>/dev/null || true
  fi
fi

# Unclutter steals pointer events on many touch panels.
pkill -x unclutter >/dev/null 2>&1 || true
EOF
quirk_track_path "$QUIRK_ID" "$APPLY"

quirk_write_conf_d "$QUIRK_ID" "TOUCH_OSK=1"

# Apply for the kiosk user now (and again on each login via autostart).
if [[ -n "${KIOSK_USER:-}" ]]; then
  home="$(getent passwd "$KIOSK_USER" | cut -d: -f6)"
  group="$(id -gn "$KIOSK_USER")"
  KIOSK_USER="$KIOSK_USER" HOME="$home" "$APPLY" || warn "touch-osk apply failed"
  autostart_dir="${home}/.config/autostart"
  install -d -o "$KIOSK_USER" -g "$group" "$autostart_dir"

  autostart="${autostart_dir}/quirk-${QUIRK_ID}-apply.desktop"
  cat >"$autostart" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Touch OSK apply
Name[de]=Touch OSK apply
Exec=${APPLY}
Icon=input-keyboard
Terminal=false
StartupNotify=false
NoDisplay=true
X-Autodarts-Quirk=${QUIRK_ID}
EOF
  chown "$KIOSK_USER:$group" "$autostart"
  chmod 0755 "$autostart"
  quirk_track_path "$QUIRK_ID" "$autostart"

  # Hide Debian unclutter-startup / any user copy so XDG does not relaunch it.
  for name in unclutter unclutter-xfixes; do
    hide="${autostart_dir}/${name}.desktop"
    cat >"$hide" <<'EOF'
[Desktop Entry]
Hidden=true
EOF
    chown "$KIOSK_USER:$group" "$hide"
    quirk_track_path "$QUIRK_ID" "$hide"
  done
fi

log "Touch + OSK quirk enabled — reboot (or restart the X session) so libinput / unclutter take effect"
