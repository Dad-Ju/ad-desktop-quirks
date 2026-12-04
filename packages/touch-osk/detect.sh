#!/bin/bash
# Suggest when a touchscreen input device is present.
set -euo pipefail

if command -v libinput >/dev/null 2>&1; then
  libinput list-devices 2>/dev/null | grep -qi 'Capabilities:.*touch' && exit 0
fi
if [[ -r /proc/bus/input/devices ]]; then
  if grep -qiE 'Name=.*(Touch|Goodix|ELAN|eGalax|Atmel|FTS|ILITEK)' /proc/bus/input/devices 2>/dev/null; then
    exit 0
  fi
fi
if command -v udevadm >/dev/null 2>&1; then
  udevadm info --export-db 2>/dev/null | grep -q 'ID_INPUT_TOUCHSCREEN=1' && exit 0
fi
exit 1
