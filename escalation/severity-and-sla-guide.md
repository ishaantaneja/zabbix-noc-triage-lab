# Severity and SLA guide

Severity names match the Zabbix trigger severities so the alert and the ticket use the same words.

## Severity

| Severity | Use it when | Example in this lab |
|---|---|---|
| Disaster | A core service is down for everyone and there is no workaround | Every monitored host unreachable |
| High | A production service is down or unusable, with no workaround | The web service on a host stops answering |
| Average | A service works but is degraded, or a workaround exists | Slow responses, one of two nodes down |
| Warning | Something will become a problem if nobody acts | Disk filling up, memory staying high |
| Information | Worth knowing, no action needed now | A config change was detected |
| Not classified | Severity not yet decided | Set during triage, then change it |

If you are unsure between two levels, pick the higher one and say why in the ticket.

## Who to escalate to

| Tier | Role | Takes |
|---|---|---|
| Tier 1 | NOC analyst (you) | Acknowledge, triage with the SOPs, collect diagnostics, simple documented fixes such as starting a stopped service, ticket and handoff |
| Tier 2 | Systems or network engineer | Anything Tier 1 cannot fix with an SOP: config changes, repeated failures, unclear cause, more than one host |
| Tier 3 | Service owner or vendor | Application bugs, hardware faults, design changes |
| Incident manager | Coordinates High and Disaster incidents | Owns major incident updates and stakeholder communication |

## Sample SLA targets

These are SAMPLE targets for practice only. They are not taken from any real company or contract. Replace them with the real ones if you use this guide somewhere else.

| Severity | Sample acknowledge within | Sample escalate to Tier 2 if not fixed within | Sample resolve or workaround within | Sample major incident updates |
|---|---|---|---|---|
| Disaster | 5 min | 15 min | 4 h | Every 30 min |
| High | 15 min | 30 min | 8 h | Every 60 min |
| Average | 30 min | 4 h | 2 business days | Not needed |
| Warning | 4 h | 1 business day | 5 business days | Not needed |
| Information | Next business day | Not needed | Not needed | Not needed |

## When to escalate

- The fix is outside what the Tier 1 SOPs allow.
- The sample escalation time for the severity has passed.
- The same alert comes back after it was fixed.
- The cause is unknown after the full troubleshooting SOP.
- You are asked to by the incident manager or the next tier.

Every escalation gets a written note from `escalation/escalation-note-template.md`. Escalating means handing over clear facts, not just forwarding the alert.
