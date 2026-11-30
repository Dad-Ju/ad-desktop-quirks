#!/bin/bash
# Optional. Exit 0 if this quirk looks relevant on the machine (e.g. USB id present).
# Exit non-zero otherwise. Used for hints / future auto-suggest — never blocks enable.
set -euo pipefail

# Example:
# lsusb | grep -qi '1234:5678' && exit 0
# exit 1

exit 0
