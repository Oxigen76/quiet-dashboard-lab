# Log delivery report

02:45:15–02:45:30 UTC · 15 s

| Delivery | Result |
| --- | ---: |
| Missing audit events | **0** |
| Longest delay | **0 s** |

Only recorded arrivals count towards the delay. Times are rounded to whole seconds.

| Metric | Sensor | Collector |
| --- | ---: | ---: |
| Audit events | 20 | 20 |
| Heartbeats | 2 | 2 |
| Sigma matches | 2 | 2 |

## Longest heartbeat gaps

- **Sensor** · 10 s (02:45:19–02:45:29 UTC)
- **Collector** · 10 s (02:45:19–02:45:29 UTC)

Gaps use the event timestamps in each copy and include the edges of the test window.

## Programs matched by Sigma

- **Sensor** · `/usr/bin/tcpdump`
- **Collector** · `/usr/bin/tcpdump`
