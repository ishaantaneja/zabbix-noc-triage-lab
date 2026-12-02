#!/usr/bin/env bash
# Run on the Ubuntu VM. Starts nginx again and shows its status.
set -euo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

systemctl start nginx
echo "nginx start requested at $(date '+%Y-%m-%d %H:%M:%S %Z'). Note this time for your ticket and change record."
systemctl --no-pager status nginx
