#!/usr/bin/env bash
# =============================================================================
# 01-install-alloy.sh
# Install Grafana Alloy on Ubuntu/Debian from the Grafana apt repository.
# Usage: sudo ./01-install-alloy.sh
# =============================================================================
set -Eeuo pipefail
trap 'echo "ERROR (exit $?) at line $LINENO: $BASH_COMMAND" >&2' ERR

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo $0"; exit 1; }

echo "==> Adding the Grafana apt repository"
apt-get update -qq
apt-get install -y -qq gpg curl ca-certificates
mkdir -p /etc/apt/keyrings
curl -fsSL https://apt.grafana.com/gpg-full.key -o /etc/apt/keyrings/grafana.asc
chmod 644 /etc/apt/keyrings/grafana.asc
echo "deb [signed-by=/etc/apt/keyrings/grafana.asc] https://apt.grafana.com stable main" \
  > /etc/apt/sources.list.d/grafana.list

echo "==> Installing Alloy"
apt-get update -qq
apt-get install -y alloy

# Alloy runs as the 'alloy' user; 'adm' lets it read most files in /var/log
usermod -aG adm alloy

echo
alloy --version | head -n1
echo "Next: sudo ./02-configure-loki.sh http://<loki-host>:3100"
