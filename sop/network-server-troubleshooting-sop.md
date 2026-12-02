# Network and server troubleshooting SOP

Linux commands only. Run them on the affected host unless a step says otherwise. Only check systems you own.

Record the command and the relevant part of its output for each step. `scripts/collect-diagnostics.sh` captures most of them in one file.

## 1. Confirm the alert

- [ ] Open the problem in Zabbix. Note the item, its last value and when it changed.
- [ ] From another machine you own, try the service yourself, for example `curl -sI http://<vm-ip>/`.
- [ ] Decide: is it really down, or is the monitoring wrong (agent down, wrong IP, wrong item key)?

## 2. Host reachability

- [ ] From the Docker host: `ping -c 3 <vm-ip>`.
- [ ] In Zabbix, is the agent availability icon green or red for this host?
- [ ] If ping fails, check the VM is running and its network adapter is attached in VirtualBox.

## 3. Interface and route (on the VM)

- [ ] `ip -brief addr` shows the interface UP with the expected address.
- [ ] `ip route` shows a default route and a route to the host-only network.
- [ ] `ping -c 3 <gateway>` works.
- [ ] `traceroute <docker-host-ip>` if traffic seems to go the wrong way.

## 4. DNS

- [ ] `cat /etc/resolv.conf` shows a resolver.
- [ ] `dig +short example.com` (or `nslookup example.com`) returns an address.
- [ ] If names fail but IPs work, it is a DNS problem, not a service problem.

## 5. Listening ports

- [ ] `sudo ss -tulpn` and look for:
  - `:80` owned by nginx (the monitored service)
  - `:10050` owned by zabbix_agent2 (so the server can poll the agent)
- [ ] If port 80 is missing, the web service is not listening.

## 6. Service status

- [ ] `systemctl status nginx` shows active, inactive or failed.
- [ ] `systemctl status zabbix-agent2` shows active.
- [ ] Note whether the service stopped cleanly (someone or something stopped it) or failed (it crashed).

## 7. Logs

- [ ] `journalctl -u nginx -n 50 --no-pager` for start and stop events.
- [ ] `sudo tail -n 50 /var/log/nginx/error.log` for nginx errors.
- [ ] `journalctl -u zabbix-agent2 -n 50 --no-pager` if the agent looks unhealthy.

## Before escalating, record

- What the alert said and when it started.
- Which checks passed and which failed, with the commands you ran.
- The diagnostics file name.
- What you think the cause is, and how sure you are.
- What you already tried, including any restart and its result.
- What you need from the next tier.
