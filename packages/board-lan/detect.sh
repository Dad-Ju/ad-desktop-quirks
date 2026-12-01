#!/bin/bash
# Optional: suggest when board is running but 3180 is not accepted by nftables.
set -euo pipefail
command -v nft >/dev/null 2>&1 || exit 1
nft list ruleset 2>/dev/null | grep -q 'dport 3180' && exit 1
# Suggest if something is listening on 3180.
ss -lnt 2>/dev/null | grep -q ':3180 ' && exit 0
exit 1
