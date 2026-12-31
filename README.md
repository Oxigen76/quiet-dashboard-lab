<p><picture>
  <source media="(max-width: 640px)" srcset="assets/banner-mobile.svg">
  <img src="assets/banner.svg" width="100%" alt="Quiet Dashboard Lab · Linux, auditd, rsyslog, Sigma">
</picture></p>

**English** · [Română](README_RO.md) · [Telecom Security](https://dragosvictor.co.uk/telecom-security/quiet-dashboard-lab) · [Evidence](sample-evidence/README.md)

## Can you trust a quiet dashboard?

The sensor recorded **47 events**. The collector had **11**. A Sigma rule matched one event on the sensor and none on the collector. The first clue was a missing heartbeat. The sensor normally sends one every ten seconds.

I ran four tests on two disposable Linux VMs on 31 December 2026. In test 3, I paused log forwarding while the sensor continued to record events locally. No malware was used.

<p><picture>
  <source media="(max-width: 640px)" srcset="assets/timeline-mobile.svg">
  <img src="assets/timeline.svg" width="100%" alt="The sensor recorded event 552 at 02:20:36 UTC. The collector received it at 02:21:39.">
</picture></p>

The collector received **event 552** about **63 seconds** after the sensor recorded it. The longest delay was **123 seconds** for event 535. All **36 missing events** eventually arrived.

## What the rule saw

**Sigma** shows how many times the rule matched on the sensor and then on the collector. **Missing** counts all audit events that had yet to reach the collector at the time of each check.

| Test | Sigma | Missing |
| --- | ---: | ---: |
| [1 · Control](sample-evidence/test-1-control/report.md) | 0 / 0 | 0 |
| [2 · Test filter](sample-evidence/test-2-socket-filter/report.md) | 1 / 1 | 0 |
| [3a · Outage](sample-evidence/test-3-during-outage/report.md) | 1 / **0** | **36** |
| [3b · Recovery](sample-evidence/test-3-after-recovery/report.md) | 1 / 1 | 0 |
| [4 · `tcpdump`](sample-evidence/test-4-tcpdump/report.md) | 2 / 2 | 0 |

**3a and 3b are snapshots of the same run.** Both start at 02:19:35 UTC. The second includes another 13 seconds of activity. Comparing the event IDs confirms that all 36 arrived, even though the final total rose to 63.

## How I would triage it

1. **Check log delivery first.** At the [manual check](sample-evidence/test-3-during-outage/status.txt), the last heartbeat was 129 seconds old. The threshold was 30 seconds. I would flag the gap before interpreting an empty search.
2. **Check what changed.** One of the last 11 events recorded the command that stopped forwarding. I would compare the account and time with an approved maintenance window.
3. **Check the context of each match.** The same rule matched `tcpdump` twice. I would verify who ran it, why and where the output went before deciding whether to escalate.

[Read the full investigation](https://dragosvictor.co.uk/telecom-security/quiet-dashboard-lab) · [Compare the saved logs](sample-evidence/README.md)

## How the lab works

On the sensor, [auditd](vm/quiet-dashboard.rules) writes to a local log. [rsyslog](vm/sensor-setup.sh) forwards a copy to a [second VM](vm/collector-setup.sh). Zircolite evaluates the [Sigma rule](bpf_socket_filter.yml) against both saved copies. The [comparison script](analyse.py) checks event IDs, heartbeat gaps and arrival delays.

The [test program](vm/bpf_demo.py) attaches a harmless socket filter, reads no packets and exits. The rule covers one behaviour reported for [BPFDoor](https://attack.mitre.org/software/S1161/). I did not run BPFDoor or test the rule against it.

The lab scripts and Sigma rule were prepared with AI assistance. I ran the tests and reviewed the logs myself.

## Verify the result

From the repository root, run the following with Python 3. It reads saved files and requires no virtual machines.

```bash
python3 analyse.py report sample-evidence/test-3-during-outage 1798683575 1798683696
```

Compare the output with the [saved report](sample-evidence/test-3-during-outage/report.md). The script reads existing Sigma results from JSON. [All five time windows and commands](sample-evidence/README.md) are available for comparison.

<details>
<summary>Run the lab on two disposable VMs</summary>

The [lab runner](lab.sh) needs [Lima](https://lima-vm.io), Python 3, about 2 GB of available memory and internet access. I used an Apple silicon Mac. The x86-64 path is untested. Use a fresh environment with the names `qd-sensor` and `qd-collector` available.

The runner marks each VM it creates. If either name belongs to an unmarked VM or a different project folder, it stops before touching either VM. Run `./lab.sh down` from the same folder before moving or renaming it.

```bash
./lab.sh up
./lab.sh test 1
./lab.sh test 2
./lab.sh test 3
./lab.sh test 4
```

Setup checks the SHA-256 of [Zircolite](https://github.com/wagga40/Zircolite) 4.12.0 and runs it on the collector. Results are saved in `evidence/`. Run `./lab.sh down` to remove both lab VMs when finished.

</details>

## Limits and next step

I ran each test once with little background activity. The rule only sees what auditd records. The local log made recovery possible, and forwarding used an unencrypted private virtual network.

The heartbeat check is manual. Next I would automate it and test whether the collector raises an alert when a host misses the 30-second threshold.

---

**Dragoș Victor** · [GitHub](https://github.com/Oxigen76) · [LinkedIn](https://www.linkedin.com/in/dragos-n-9430b1274) · [Portfolio](https://dragosvictor.co.uk)
