#!/usr/bin/env bash
# Run on the Ubuntu 24.04 VM (your own VM only).
# Installs Zabbix agent 2 from the official Zabbix 7.0 apt repository, installs nginx
# with its default page, and points the agent at your Zabbix server.
#
# Usage:
#   sudo ZABBIX_SERVER_IP=<docker host ip> VM_NAME=<host name in Zabbix> scripts/install-agent-ubuntu.sh
set -euo pipefail

: "${ZABBIX_SERVER_IP:?Set ZABBIX_SERVER_IP to the Docker host IP the VM can reach}"
: "${VM_NAME:?Set VM_NAME to the host name you will use in the Zabbix UI}"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run with sudo." >&2
  exit 1
fi

# shellcheck disable=SC1091
. /etc/os-release
if [[ "${ID:-}" != "ubuntu" || "${VERSION_ID:-}" != "24.04" ]]; then
  echo "This script targets Ubuntu 24.04. Detected: ${PRETTY_NAME:-unknown}" >&2
  exit 1
fi

RELEASE_DEB="zabbix-release_latest_7.0+ubuntu24.04_all.deb"
RELEASE_URL="https://repo.zabbix.com/zabbix/7.0/ubuntu/pool/main/z/zabbix-release/${RELEASE_DEB}"
TMP_DIR="$(mktemp -d)"
trap 'rm -f "${TMP_DIR}/${RELEASE_DEB}"; rmdir "${TMP_DIR}"' EXIT

echo "Adding the official Zabbix 7.0 apt repository"
apt-get update
apt-get install -y wget
wget -q -O "${TMP_DIR}/${RELEASE_DEB}" "$RELEASE_URL"
dpkg -i "${TMP_DIR}/${RELEASE_DEB}"
apt-get update

echo "Installing zabbix-agent2, nginx and the troubleshooting tools used in the SOP"
apt-get install -y zabbix-agent2 nginx iputils-ping iproute2 dnsutils traceroute

CONF="/etc/zabbix/zabbix_agent2.conf"
cp "$CONF" "${CONF}.orig.$(date +%Y%m%d%H%M%S)"

set_conf() {
  local key="$1" value="$2"
  if grep -qE "^${key}=" "$CONF"; then
    sed -i "s|^${key}=.*|${key}=${value}|" "$CONF"
  else
    echo "${key}=${value}" >> "$CONF"
  fi
}

set_conf Server "$ZABBIX_SERVER_IP"
set_conf ServerActive "$ZABBIX_SERVER_IP"
set_conf Hostname "$VM_NAME"

systemctl enable --now nginx
systemctl enable zabbix-agent2
systemctl restart zabbix-agent2

echo
echo "Agent settings now in ${CONF}:"
grep -E '^(Server|ServerActive|Hostname)=' "$CONF"
echo
systemctl --no-pager --lines=0 status zabbix-agent2 nginx || true
echo
echo "VM addresses (use one of these as the host interface in Zabbix):"
ip -brief -4 addr show scope global
