# Grafana Alloy Setup

Install **Grafana Alloy** on a Linux server and send `/var/log/*.log` to a Loki server. Alloy replaces Promtail, which is end-of-life.

| Script | Runs on | What it does |
| --- | --- | --- |
| `01-install-alloy.sh` | Each server whose logs you want | Adds the Grafana apt repo, installs `alloy` and lets the `alloy` user read `/var/log` |
| `02-configure-loki.sh` | Same server | Checks Loki is reachable, writes `/etc/alloy/config.alloy` (read `/var/log/*.log`, push to Loki), checks the syntax and restarts Alloy |

## Before you start

- A running **Loki** server and its URL, for example `http://<loki-host>:3100`.
- The server can reach Loki on port 3100.
- Ubuntu or Debian with internet access.

## Install

```bash
git clone <this-repo-url>
cd Grafana-Alloy-Setup
chmod +x *.sh
sudo ./01-install-alloy.sh
sudo ./02-configure-loki.sh http://<loki-host>:3100
```

With no argument, script 02 uses `http://localhost:3100`.

## Verify

```bash
systemctl status alloy
journalctl -u alloy -f
curl -s http://localhost:12345/-/ready      # Alloy's own health endpoint
```

In Grafana → Explore → Loki, query `{job="varlogs"}`. The Alloy UI at `http://localhost:12345` shows each component and whether it is healthy.

## The pipeline

```text
local.file_match "varlogs"   finds /var/log/*.log, adds labels job + host
        │
loki.source.file             tails the files
        │
loki.write "loki_server"     pushes to <loki-url>/loki/api/v1/push
```

To change it, edit `/etc/alloy/config.alloy`, then `sudo alloy fmt /etc/alloy/config.alloy` to check it and `sudo systemctl restart alloy`.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `permission denied` reading files in `/var/log` | The `alloy` user can't read them | Script 01 adds `alloy` to `adm`; restart Alloy. Root-only files need their own permission change |
| `connection refused` / `context deadline exceeded` in the logs | Wrong Loki URL or port 3100 blocked | Fix `url` in the config, open 3100 to Loki |
| Alloy won't start after editing | Syntax error | `sudo alloy fmt /etc/alloy/config.alloy` shows the line |

## Notes

- Upstream docs: https://grafana.com/docs/alloy/latest/set-up/install/linux/
