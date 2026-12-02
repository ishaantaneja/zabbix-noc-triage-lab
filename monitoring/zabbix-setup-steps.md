# Zabbix setup steps (web UI, Zabbix 7.0)

Menu names below match the Zabbix 7.0 frontend. If a label differs slightly in your build, the Zabbix 7.0 manual (sections "Hosts", "Items", "Triggers" and "Problems") is the reference.

Replace `<VM_NAME>` with the exact value of `VM_NAME` you used when installing the agent.

## 1. Create the host

1. Go to **Data collection > Hosts** and click **Create host**.
2. **Host name**: `<VM_NAME>`. It must match `Hostname=` in `/etc/zabbix/zabbix_agent2.conf` on the VM, character for character.
3. **Host groups**: pick `Linux servers` (or create a group such as `Lab`).
4. **Interfaces**: add an **Agent** interface. IP is the VM address the Docker host can reach (the host-only adapter address). Port `10050`.
5. **Templates**: link the built-in template **Linux by Zabbix agent**.
6. Click **Add**.
7. After a minute or two the **Availability** column for the host should show the ZBX label in green. If it is red, see the troubleshooting section of RUN.md.

The template already gives you CPU, memory, disk, network interface and agent availability items. You do not need to create those by hand.

## 2. Add the web service check (item)

1. On the host row click **Items**, then **Create item**.
2. **Name**: `HTTP service on port 80`
3. **Type**: `Zabbix agent`
4. **Key**: `net.tcp.service[http,,80]`
5. **Type of information**: `Numeric (unsigned)`
6. **Update interval**: `1m`
7. Click **Add**.

What the key does: the agent on the VM tries an HTTP connection to port 80 on itself. It returns `1` when the service answers and `0` when it does not.

Check it: **Monitoring > Latest data**, filter by the host, find the item. Wait until it shows a value of `1` before you continue.

## 3. Add the threshold trigger

1. On the host row click **Triggers**, then **Create trigger**.
2. **Name**: `HTTP service down on {HOST.NAME}`
3. **Severity**: pick one from `escalation/severity-and-sla-guide.md` (for a single lab web server, `High` is a reasonable choice). Write down which one you picked and why.
4. **Expression**: `last(/<VM_NAME>/net.tcp.service[http,,80])=0`
   You can also build it with the **Add** button next to the expression box: choose the item above, function `last()`, result `= 0`.
5. Leave **OK event generation** as `Expression`, so the problem closes by itself once the check returns `1` again.
6. Click **Add**.

## 4. Where problems show up

- **Monitoring > Problems** lists open problems with severity, host, start time, duration and an **Ack** column.
- **Dashboards > Global view** also shows current problems.
- **Monitoring > Problems** with **Show: History** lists problems that have already resolved.

## 5. Acknowledge a problem

1. In **Monitoring > Problems**, find the problem and click **No** in the **Ack** column (or use **Update** from the problem menu).
2. In the **Update problem** window, write a short message in your own words (what you are doing next).
3. Tick **Acknowledge**. Optionally change the severity if your triage says it is wrong.
4. Click **Update**.
5. The Ack column now shows **Yes**, and the message appears in the problem's history with your user and time. Use that time in your ticket.
