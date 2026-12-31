# Reproduce the five reports

[Quiet Dashboard Lab](../README.md) · [Română](README_RO.md)

These four tests ran on 31 December 2026. The two snapshots of test 3 share a start time. The second includes the recovery period.

| Test | UTC window | Events¹ | Heartbeats¹ | Sigma¹ | Missing |
| --- | --- | ---: | ---: | ---: | ---: |
| [1](test-1-control/report.md) | 02:01:27–02:01:37 | 15 / 15 | 1 / 1 | 0 / 0 | 0 |
| [2](test-2-socket-filter/report.md) | 02:07:21–02:07:31 | 16 / 16 | 1 / 1 | 1 / 1 | 0 |
| [3a](test-3-during-outage/report.md) | 02:19:35–02:21:36 | 47 / 11 | 12 / 0 | 1 / 0 | 36 |
| [3b](test-3-after-recovery/report.md) | 02:19:35–02:21:49 | 63 / 63 | 14 / 14 | 1 / 1 | 0 |
| [4](test-4-tcpdump/report.md) | 02:45:15–02:45:30 | 20 / 20 | 2 / 2 | 2 / 2 | 0 |

¹ Each pair gives the sensor count first and the collector count second. Missing events are counted by comparing audit event IDs. A single event can span several log lines.

## Run offline

Use Python 3 from the root of the repository. Each command prints a report without changing the evidence. Follow the test links above to compare the results with the saved reports.

```bash
python3 analyse.py report sample-evidence/test-1-control 1798682487 1798682497
python3 analyse.py report sample-evidence/test-2-socket-filter 1798682841 1798682851
python3 analyse.py report sample-evidence/test-3-during-outage 1798683575 1798683696
python3 analyse.py report sample-evidence/test-3-after-recovery 1798683575 1798683709
python3 analyse.py report sample-evidence/test-4-tcpdump 1798685115 1798685130
```

The final two arguments are the start and end times in Unix seconds. The input files already contain the records for each window. To change the window, first prepare matching inputs. The report command does not trim them.

## Follow event 552

Compare the [sensor](test-3-during-outage/source.log), [collector during the interruption](test-3-during-outage/collector.log) and [arrival log after recovery](test-3-after-recovery/arrival.log). Search for `:552)` in each file. The ID belongs to this lab run.

| Event | Sensor time, UTC | Collector arrival, UTC | Delay |
| --- | --- | --- | --- |
| 552 · filter attached | 02:20:36.312 | 02:21:39.525 | 63.213 s |
| 535 · longest delay | 02:19:36.069 | 02:21:39.525 | 123.456 s |

Times in this table are rounded to milliseconds. The report rounds delays to whole seconds. The [manual status check](test-3-during-outage/status.txt) measures the age of the last heartbeat when checked. It is a different measurement from the gap inside the report window.

## Reading the files

- `source.log` and `collector.log` contain the two copies of the audit records.
- `arrival.log` adds a timestamp for receipt at the collector.
- `sigma-source.json` and `sigma-collector.json` hold the saved rule results. Python reads those results without running Zircolite again.
- `report.md` contains the comparison. The internal lab address is replaced with `LAB-IP` in the shared records. The `analyst` user is a lab account.
