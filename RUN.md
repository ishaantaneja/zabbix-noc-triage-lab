# RUN.md

Step by step for running the lab yourself. Each step ends with what to record. Everything you record is your own real output; nothing in this repo is pre-filled.

## Requirements

**Docker host** (the machine that runs Zabbix server and web UI)
- Linux, or Windows with WSL 2. A Linux host is the simplest because Docker and VirtualBox then share one network stack.
- Docker Engine and Docker Compose v2. The upstream zabbix-docker README asks for Compose 2.24.0 or newer (`docker compose version`).
- git.
- Plan 2 vCPU, 4 GB RAM and 20 GB free disk for Zabbix. The Zabbix sizing table starts higher, but that tier is sized for about 1000 metrics; one lab host is far below it.

**Ubuntu VM** (the monitored host)
- Ubuntu 24.04 LTS Server in VirtualBox.
- 1 vCPU, 2 GB RAM, 15 GB disk.
- Two network adapters: Adapter 1 NAT (internet for apt), Adapter 2 Host-only (so Zabbix server and the VM can reach each other).

In practice, have about 6 to 8 GB RAM free on the physical machine.

**Rules**
- Use your own VM only. Do not scan, probe or monitor anything you do not own.
- Cost is $0. Everything is local and free: Zabbix (AGPLv3), Ubuntu, nginx, VirtualBox. No cloud account.

**Versions**
- Zabbix 7.0 LTS. The upstream repo tag is pinned in one place: `ZBX_REPO_TAG=7.0.32` in `.env.example`. The setup script uses the same value for the image tag (`alpine-7.0.32`). To try another release later (for example 8.0.0), change only that line and start from a clean folder.
- The Zabbix compose files are upstream files from `zabbix/zabbix-docker`. They are cloned at run time and are not part of this repo.

**Prepare**
1. On the Docker host: `git clone` this repo, `cd` into it, `cp .env.example .env`.
2. In `.env` set `ZABBIX_WEB_PORT` (default 8080), `ZABBIX_SERVER_IP` (the Docker host address on the host-only network, usually `192.168.56.1` on a default VirtualBox setup; check with `ip addr` on Linux or `ipconfig` on Windows) and `VM_NAME` (for example `lab-web-01`).
3. Copy this repo onto the VM too (git clone or a shared folder) so the VM scripts are there.

## Steps

### 1. Snapshot the VM
In VirtualBox, take a snapshot of the freshly installed, powered-off Ubuntu VM.

Record: snapshot name.

### 2. Start Zabbix
On the Docker host:
1. `scripts/setup-zabbix.sh` clones the upstream repo at the pinned tag and stops.
2. Change the DB passwords first: put new values in `zabbix-docker/env_vars/.MYSQL_PASSWORD` and `zabbix-docker/env_vars/.MYSQL_ROOT_PASSWORD` (the upstream compose reads these as Docker secrets). Skim the upstream README in `zabbix-docker/`.
3. `scripts/setup-zabbix.sh --start` runs `docker compose -f compose.yaml up -d mysql-server server-db-init zabbix-server zabbix-web-nginx-mysql` inside `zabbix-docker/`, so only those four upstream services start (database, schema init, server and nginx web UI). The first start takes a few minutes while the database schema loads.
4. Check `docker compose ps` (run inside `zabbix-docker/`). Expect `mysql-server`, `zabbix-server` and `zabbix-web-nginx-mysql` running, with `zabbix-server` publishing 10051 and `zabbix-web-nginx-mysql` publishing your `ZABBIX_WEB_PORT` and 8443. The script remaps the web UI HTTPS port to host 8443 so it does not take host port 443. `server-db-init` is a one-time job: it loads the schema and then exits, so it only shows with `docker compose ps -a`, as exited with code 0. No proxy, agent, Apache frontend or Selenium container should be listed.
5. Open `http://localhost:<ZABBIX_WEB_PORT>/` on the Docker host. Plain HTTP is all this lab needs; 8443 is only where the container's HTTPS port lands.
6. Sign in with the default frontend account given in the Zabbix documentation, then change its password immediately (**User settings > Profile > Change password**). The default login is not written anywhere in this repo.

Record: the output of `docker compose ps -a` (run inside `zabbix-docker/`) and the Zabbix version shown at the bottom of the web UI.

### 3. Install the agent
On the VM:
```
sudo ZABBIX_SERVER_IP=<docker host ip> VM_NAME=<same name as .env> scripts/install-agent-ubuntu.sh
```
It adds the official Zabbix 7.0 apt repo, installs `zabbix-agent2` and `nginx`, sets `Server`, `ServerActive` and `Hostname`, and restarts the agent. Then check `curl -sI http://localhost/` returns `200 OK`.

Record: the VM host-only IP and the agent settings the script printed.

### 4. Add the host, template, item and trigger
In the Zabbix UI, follow `monitoring/zabbix-setup-steps.md`:
1. Create the host with the Agent interface on the VM host-only IP, port 10050.
2. Link the built-in **Linux by Zabbix agent** template.
3. Add the item `net.tcp.service[http,,80]` and the trigger that fires when it returns 0. Choose the severity using `escalation/severity-and-sla-guide.md`.
4. Wait until the host availability turns green and **Monitoring > Latest data** shows `1` for the HTTP item.

Record: host name, linked template, item key, trigger expression and severity.

### 5. Trigger the test alert
On the VM:
```
scripts/trigger-test-alert.sh          # dry run, shows what it will do
sudo scripts/trigger-test-alert.sh --yes
```
Wait for the Problem to appear in **Monitoring > Problems** (about one update interval).

Record: time you stopped nginx (the script prints it) and the problem start time in Zabbix.

### 6. Acknowledge the problem in Zabbix
Follow section 5 of `monitoring/zabbix-setup-steps.md`: click **No** in the Ack column, write a short message, tick **Acknowledge**, click **Update**.

Record: acknowledgement time and your message.

### 7. Triage
Work `sop/alert-triage-sop.md` and `sop/network-server-troubleshooting-sop.md` in order. On the VM run:
```
sudo scripts/collect-diagnostics.sh
```
It writes `out/diagnostics-<host>-<time>.txt` with read-only checks (addresses, routes, DNS, ping, listening ports, nginx status and journal).

Record: what each SOP check showed, the diagnostics file name, and your conclusion about the cause.

### 8. Log ONE ticket
Fill `tickets/incident-ticket-template.md` (save a copy, for example `tickets/<your ticket id>.md`) and add exactly one row to `tickets/incident-ticket-log.csv`, using real values from steps 5 to 7. Leave the resolution fields for step 11.

Record: the ticket ID you chose.

### 9. Write ONE escalation note
Using `escalation/severity-and-sla-guide.md`, decide which rule makes this a Tier 2 escalation and fill `escalation/escalation-note-template.md` addressed to Tier 2. This is practice: you write the note, you do not contact anyone. Fill `escalated_to` and `escalation_time` in the ticket row.

Record: the escalation note file.

### 10. Draft ONE major incident update
Fill `escalation/major-incident-update-template.md` for this incident: status, impact, actions taken, next steps, owner and next update time.

Record: the update file.

### 11. Restore and close the ticket
On the VM:
```
sudo scripts/restore-service.sh
```
Confirm the problem shows as **Resolved** in Zabbix and `curl -sI http://localhost/` returns `200 OK` again. Fill the resolution fields and set the ticket status to closed.

Record: restore time, the time Zabbix marked the problem resolved, and the closed ticket row.

### 12. Record ONE change
Fill `changes/change-record-template.md` and add exactly one row to `changes/change-log.csv`. Pick one: the service restore from step 11, or a trigger severity change you make in Zabbix (**Data collection > Hosts > Triggers**).

Record: the change ID and the change row.

### 13. Write ONE KB article and a shift-handoff note
Fill `kb/kb-article-template.md` from what you learned in this incident (symptom, how to confirm, fix, when to escalate). Then fill `handoff/shift-handoff-template.md` as if handing over at the end of the shift.

Record: the KB article and handoff files.

### 14. Shut down
On the Docker host:
```
scripts/setup-zabbix.sh --down
```
This stops the containers and removes their named volumes. Database files stay in `zabbix-docker/zbx_env`; delete that folder yourself if you want a clean slate. Then power off the VM and restore the snapshot from step 1.

Record: nothing more; keep your notes.

## Troubleshooting

**Container not healthy or keeps restarting**
- Usually RAM. Check `docker stats` and `free -h`. Close other programs or give Docker (or WSL 2) more memory.
- `docker compose logs zabbix-server` and `docker compose logs mysql-server` (inside `zabbix-docker/`) show why.
- If you changed the DB passwords after the first start, the database already has the old ones. Run `--down`, delete `zabbix-docker/zbx_env`, and start again.

**Agent not reachable (red ZBX icon)**
- Port 10050 (server polls the agent) must be reachable on the VM from the Docker host, and port 10051 (agent sends active checks) must be reachable on the Docker host from the VM. Test with `nc -vz <vm-ip> 10050` from the host and `nc -vz <host-ip> 10051` from the VM.
- `Hostname=` in `/etc/zabbix/zabbix_agent2.conf` must match the host name in the UI exactly.
- `Server=` must include the address the polls arrive from. Look in `journalctl -u zabbix-agent2` or `/var/log/zabbix/zabbix_agent2.log` for a rejected connection message showing the real source address, add it to `Server=` (comma separated), and restart the agent.
- Make sure the host interface in Zabbix uses the host-only IP, not the NAT one (10.0.2.x is not reachable from the host).

**No data yet**
- Wait one update interval (1 minute for the HTTP item; some template items are slower).
- Check **Monitoring > Latest data** and the item's **Info** icon for an error message.

**Trigger not firing**
- The item must have a value of `1` before you stop nginx, otherwise there is no change to detect.
- Check the host name inside the trigger expression is exact.
- Check the trigger is enabled and the item key is `net.tcp.service[http,,80]`.
- Check the Problems filter is not hiding the severity you chose.

## What you may say on your resume after this

Only after you have completed every step above yourself:

- Ran the official Zabbix Docker stack to monitor an Ubuntu VM, raised a test alert by stopping its web service, acknowledged it, and triaged it with Linux network checks following an SOP. (steps 2 to 7)
- Logged the incident as a ticket, escalated it per a severity and SLA guide with an escalation note, drafted a major incident update, recorded one change and wrote a knowledge base article. (steps 8 to 13)

Do not claim more than this: one host, one test alert, one ticket, one escalation note written as practice, one major incident update draft, one change and one KB article.

## About your filled files

Your filled tickets, notes, diagnostics and logs are your own real records. Do not commit them to this public repo unless you want them public. `out/` and `*.log` are already git-ignored; keep filled copies of the CSVs and templates outside the repo or on a private branch if you prefer. The repo tests expect the CSVs to be header-only, so they will fail on a working copy that holds your filled rows; that is expected.
