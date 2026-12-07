#!/usr/bin/env bash
# =============================================================================
# 02-configure-loki.sh
# Configure Alloy to read /var/log/*.log and push the lines to Loki.
# Usage: sudo ./02-configure-loki.sh [loki-url]
#   e.g. sudo ./02-configure-loki.sh http://<loki-host>:3100
#   Default Loki URL: http://localhost:3100
# =============================================================================
set -Eeuo pipefail
trap 'echo "ERROR (exit $?) at line $LINENO: $BASH_COMMAND" >&2' ERR

LOKI_URL="${1:-http://localhost:3100}"
LOKI_URL="${LOKI_URL%/}"
CONF="/etc/alloy/config.alloy"

[[ $EUID -eq 0 ]] || { echo "Run as root: sudo $0 [loki-url]"; exit 1; }
command -v alloy >/dev/null 2>&1 || { echo "Alloy is not installed. Run 01-install-alloy.sh first."; exit 1; }

echo "==> Checking Loki at $LOKI_URL"
if curl -fsS --max-time 5 "$LOKI_URL/ready" | grep -qi ready; then
  echo "    Loki is ready."
else
  echo "    WARNING: $LOKI_URL/ready did not answer 'ready'. Continuing; fix the URL in $CONF later."
fi

[[ -f "$CONF" ]] && cp -a "$CONF" "$CONF.bak.$(date +%Y%m%d%H%M%S)"

echo "==> Writing $CONF"
cat > "$CONF" <<EOF
// 1. Find the local log files
local.file_match "varlogs" {
  path_targets = [{
    "__path__" = "/var/log/*.log",
    "job"      = "varlogs",
    "host"     = "$(hostname)",
  }]
}

// 2. Read lines from those files
loki.source.file "local_files" {
  targets    = local.file_match.varlogs.targets
  forward_to = [loki.write.loki_server.receiver]
}

// 3. Push the lines to Loki
loki.write "loki_server" {
  endpoint {
    url = "${LOKI_URL}/loki/api/v1/push"
  }
}
EOF

alloy fmt "$CONF" >/dev/null || { echo "Config syntax error in $CONF"; exit 1; }

systemctl daemon-reload
systemctl enable alloy
systemctl restart alloy
sleep 2
systemctl --no-pager status alloy | head -n 5
echo
echo "Done. Alloy UI (local only): http://localhost:12345"
