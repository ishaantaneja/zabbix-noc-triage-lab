# zabbix-noc-triage-lab

A small NOC practice lab: monitor one Ubuntu VM with Zabbix, raise a test alert by stopping its web service, then work it like a Tier 1 ticket from acknowledgement through triage, escalation, change record and knowledge base article.

## Stack

- Zabbix 7.0 LTS server and web UI from the official `zabbix/zabbix-docker` repo (cloned at run time, MySQL compose)
- Zabbix agent 2 on an Ubuntu 24.04 VM
- nginx on that VM as the monitored service
- Built-in Linux tools for troubleshooting (ping, ip, ss, dig, traceroute, systemctl, journalctl)
- Markdown and CSV for tickets, escalation, changes and KB

## Layout

- `scripts/` setup, agent install, test alert, restore and diagnostics scripts
- `monitoring/` Zabbix UI setup steps
- `sop/` triage and troubleshooting SOPs, networking notes
- `tickets/`, `escalation/`, `changes/`, `kb/`, `handoff/` logs and templates

See [RUN.md](RUN.md) for the full walkthrough. MIT licensed. Zabbix itself is AGPLv3 and is not included in this repo.
