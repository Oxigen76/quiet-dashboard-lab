# Quiet Dashboard Lab

[![en](https://img.shields.io/badge/lang-en-red.svg)](README.md)
[![ro](https://img.shields.io/badge/lang-ro-blue.svg)](README_RO.md)

When a dashboard shows no alerts, did nothing happen, or did the logs stop arriving? This home lab tests that question with two disposable Linux virtual machines, auditd, rsyslog and a Sigma rule. I ran it on 31 December 2026.

*🇷🇴 Disponibil și în [Română](README_RO.md)*

> **How it was made:** the scripts and the rule were prepared with AI assistance. I ran the tests and read the logs myself. No malware was used.

The full write-up is on my portfolio: [Testing a Quiet Dashboard](https://dragosvictor.co.uk/telecom-security/quiet-dashboard-lab).

## What I found

| Test | Matches on the sensor | Matches on the collector | Events missing from the collector |
| --- | --- | --- | --- |
| 1. Ordinary event | 0 | 0 | 0 |
| 2. Harmless socket filter | 1 | 1 | 0 |
| 3. Same filter, forwarding stopped | 1 | **0** | **36** |
| 3. After forwarding was restored | 1 | 1 | 0 |
| 4. `tcpdump` | 2 | 2 | 0 |

- **The collector was blind, not clean.** The missing heartbeat was the useful signal.
- **The last records it received explained why.** One contains the command that stopped log forwarding.
- **After recovery the report looked almost normal.** The remaining clue was a delay of up to 123 seconds between an event and its arrival.
- **The rule also matches `tcpdump`.** It describes a behaviour, so every match needs triage.

## How it works

```mermaid
graph LR
    D[Socket filter demo<br/>or tcpdump] --> A[auditd<br/>qd-sensor]
    H[Heartbeat<br/>every 10 s] --> A
    A -->|local audit.log| F[rsyslog]
    F -.->|stopped in test 3| C[rsyslog<br/>qd-collector]
    A --> S1[Sigma rule on the source copy]
    C --> S2[Sigma rule on the collector copy]
```

| File | What it does |
| --- | --- |
| [bpf_socket_filter.yml](bpf_socket_filter.yml) | Sigma rule for a filter being attached to a socket |
| [vm/quiet-dashboard.rules](vm/quiet-dashboard.rules) | auditd rules that record the system calls |
| [vm/bpf_demo.py](vm/bpf_demo.py) | Harmless test: attaches a filter, reads no packets and exits |
| [vm/sensor-setup.sh](vm/sensor-setup.sh), [vm/collector-setup.sh](vm/collector-setup.sh) | Set up the two machines, including the rsyslog configuration |
| [lab.sh](lab.sh) | Creates the lab and runs the tests |
| [analyse.py](analyse.py) | Compares the two copies of the log |

## Check the evidence without running the lab

[sample-evidence/](sample-evidence) holds the audit records from tests 2, 3 and 4. You only need Python 3. This recalculates the report for the outage:

```bash
python3 analyse.py report sample-evidence/test-3-during-outage 1798683575 1798683696
```

The two numbers are the start and end of the test, 02:19:35 and 02:21:36 UTC. The result should match [report.md](sample-evidence/test-3-during-outage/report.md). The Sigma counts come from the saved `sigma-*.json` files. To look for the matched event yourself:

```bash
grep -a "a1=1 a2=1a" sample-evidence/test-3-during-outage/source.log
```

The same search in `collector.log` returns nothing. To read the command that silenced the collector:

```bash
grep -ao "cmd=7379[0-9A-F]*" sample-evidence/test-3-during-outage/collector.log | cut -d= -f2 | xxd -r -p
```

**Changes to the records:** the lab's internal IP address is replaced with `LAB-IP`. Everything else is as recorded, trimmed to the test window. `analyst` is a lab account. Test 1 is not included.

## Run it yourself

You need [Lima](https://lima-vm.io), Python 3, about 2 GB of free memory and an internet connection. I tested it on an Apple silicon Mac. The x86-64 path is untested.

```bash
./lab.sh up
```

```bash
./lab.sh test 3
```

Tests 1, 2 and 4 run the same way. Results are saved in `evidence/`. Remove both machines with:

```bash
./lab.sh down
```

The setup downloads [Zircolite](https://github.com/wagga40/Zircolite) 4.12.0 to evaluate the Sigma rule, checks its SHA-256 and runs it only inside the collector.

## Limitations

- The rule covers one behaviour reported for [BPFDoor](https://attack.mitre.org/software/S1161/). I did not test it against BPFDoor.
- It sees only what auditd is configured to record.
- I ran each test once, on two machines with little other activity.
- The missing records came back because the sensor kept its local log. Deleted records would not have returned.
- Logs travel unencrypted over a private virtual network. A real deployment should protect them in transit.
- The silence check runs by hand. The collector does not raise that alert itself yet.

## Contact

**Dragoș Victor** · [GitHub](https://github.com/Oxigen76) · [LinkedIn](https://www.linkedin.com/in/dragos-n-9430b1274) · [Portfolio](https://dragosvictor.co.uk)
