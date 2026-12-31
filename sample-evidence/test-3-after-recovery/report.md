# Log delivery report

02:19:35–02:21:49 UTC · 134 s

| Delivery | Result |
| --- | ---: |
| Missing audit events | **0** |
| Longest delay | **123 s** |

Only recorded arrivals count towards the delay. Times are rounded to whole seconds.

| Metric | Sensor | Collector |
| --- | ---: | ---: |
| Audit events | 63 | 63 |
| Heartbeats | 14 | 14 |
| Sigma matches | 1 | 1 |

## Longest heartbeat gaps

- **Sensor** · 10 s (02:20:47–02:20:57 UTC)
- **Collector** · 10 s (02:20:47–02:20:57 UTC)

Gaps use the event timestamps in each copy and include the edges of the test window.

## Programs matched by Sigma

- **Sensor** · `/usr/bin/python3.12`
- **Collector** · `/usr/bin/python3.12`
