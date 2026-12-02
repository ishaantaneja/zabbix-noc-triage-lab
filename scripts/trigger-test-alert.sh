#!/usr/bin/env bash
# Run on the Ubuntu VM. Stops nginx so the Zabbix HTTP service trigger fires.
# Touches nothing except the nginx service.
#
# Usage:
#   scripts/trigger-test-alert.sh          show what would happen, change nothing
#   sudo scripts/trigger-test-alert.sh --yes   stop nginx
set -euo pipefail

if [[ "${1:-}" != "--yes" ]]; then
  cat <<MSG
Dry run. Nothing was changed.
With --yes this script will run:
  systemctl stop nginx
That makes the HTTP check on port 80 return 0, which should raise the Problem in Zabbix.
To restore afterwards: sudo scripts/restore-service.sh
Run again as: sudo $0 --yes
MSG
  exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

systemctl stop nginx
echo "nginx stopped at $(date '+%Y-%m-%d %H:%M:%S %Z'). Note this time for your ticket."
systemctl is-active nginx || true
echo "Restore command: sudo scripts/restore-service.sh"
