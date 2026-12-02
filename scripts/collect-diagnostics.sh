#!/usr/bin/env bash
# Run on the Ubuntu VM. Read-only checks; writes one timestamped text file under ./out.
# Usage: sudo scripts/collect-diagnostics.sh [name-to-resolve]
# sudo is optional but lets ss show process names and journalctl show all lines.
set -euo pipefail

NAME="${1:-example.com}"
OUT_DIR="./out"
mkdir -p "$OUT_DIR"
OUT_FILE="${OUT_DIR}/diagnostics-$(hostname)-$(date +%Y%m%d-%H%M%S).txt"

run() {
  {
    echo "===== $* ====="
    "$@" 2>&1 || echo "(command exited with status $?)"
    echo
  } >> "$OUT_FILE"
}

GATEWAY="$(ip route show default 2>/dev/null | awk '/default/ {print $3; exit}')"

: > "$OUT_FILE"
run hostname
run date '+%Y-%m-%d %H:%M:%S %Z'
run ip addr
run ip route
run cat /etc/resolv.conf
if [[ -n "$GATEWAY" ]]; then
  run ping -c 3 -W 2 "$GATEWAY"
else
  echo "===== no default gateway found =====" >> "$OUT_FILE"
fi
run ping -c 3 -W 2 "$NAME"
if command -v dig >/dev/null 2>&1; then
  run dig +short "$NAME"
else
  run nslookup "$NAME"
fi
run ss -tulpn
run systemctl --no-pager status nginx
run journalctl -u nginx -n 50 --no-pager

echo "Diagnostics written to ${OUT_FILE}"
