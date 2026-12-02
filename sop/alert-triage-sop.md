# Alert triage SOP (Tier 1)

Use this for every monitoring alert. Work the steps in order and write down what you find as you go. The ticket is built from these notes.

## 1. Acknowledge

- Acknowledge the problem in Zabbix as soon as you start on it, with a one-line message such as who is looking and what you will check first.
- Note the alert name, host, severity and the time the problem started.

## 2. Classify

- What kind of alert is it: availability (host or agent down), service (a check on a port or process), resource (CPU, memory, disk), or something else?
- What does it affect: one service, one host, or several hosts?
- Is the severity Zabbix assigned right for the impact? Compare with `escalation/severity-and-sla-guide.md`. If you change it, say why.

## 3. Check for a known issue

- Is there a planned change or maintenance on this host right now? Check `changes/change-log.csv`.
- Is there an open ticket for the same host or service? Check `tickets/incident-ticket-log.csv`.
- Is there a KB article for this alert? Check `kb/`.
- If it is already known, link to the existing ticket instead of opening a new one.

## 4. Troubleshoot

- Follow `sop/network-server-troubleshooting-sop.md` from the top.
- Run `scripts/collect-diagnostics.sh` on the affected host and keep the output file name.
- Do only read-only checks at this stage. Do not restart anything until you have recorded what you saw.

## 5. Ticket

- Open one ticket using `tickets/incident-ticket-template.md` and add one row to `tickets/incident-ticket-log.csv`.
- Use real values from your own notes. If you do not know something yet, leave it blank.

## 6. Escalate or close

Escalate (see `escalation/severity-and-sla-guide.md`) when any of these is true:
- The fix needs access or a change you are not allowed to make at Tier 1.
- The response or resolution target for the severity is about to be missed.
- More than one host or service is affected, or the cause is unclear after the SOP checks.

Write the escalation note with `escalation/escalation-note-template.md`. For High or Disaster severity, also draft a major incident update with `escalation/major-incident-update-template.md`.

Close when:
- The service is confirmed working again (Zabbix problem resolved and a manual check passes).
- The cause and the fix are written in the ticket.
- Any change you made is recorded in `changes/change-log.csv`.
- A KB article exists or has been updated if this could happen again.
