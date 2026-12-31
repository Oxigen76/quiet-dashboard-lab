#!/bin/bash
# Quiet dashboard lab. Usage: ./lab.sh up | status | test 1|2|3|4 | down
set -euo pipefail
cd "$(dirname "$0")"

OUTAGE=${OUTAGE:-120}        # seconds without forwarding in test 3
SILENT_AFTER=30              # seconds without a heartbeat before we call a host silent
SETTLE=12                    # seconds to let records arrive
A=/var/log/audit/audit.log
C=/var/log/qd/audit.log

sensor()    { check_vm qd-sensor; limactl shell --workdir=/ qd-sensor sudo "$@"; }
collector() { check_vm qd-collector; limactl shell --workdir=/ qd-collector sudo "$@"; }
say()       { printf '\n== %s\n' "$*"; }
now()       { sensor date +%s; }

# Keep ownership with the instance, outside the guest and the repository.
# A replacement VM with the same name will not inherit this marker.
refuse() { printf 'Refusing to manage %s: %s\n' "$1" "$2" >&2; exit 1; }

check_vm() {
  local vm=$1 dir="$lima_home/$1" marker="$lima_home/$1/.quiet-dashboard-owner"
  if [ -L "$dir" ] || [ -L "$marker" ] || [ ! -f "$marker" ] ||
     ! printf '%s\n' "$lab_root" "$vm" | cmp -s - "$marker"; then
    refuse "$vm" "ownership by this lab cannot be verified. Check limactl list."
  fi
}

preflight() {
  local vm
  lab_root=$(pwd -P)
  lima_home=$(limactl info --yq '.limaHome')
  [[ "$lima_home" = /* && "$lima_home" != / ]] || refuse "VMs" "unknown Lima home"
  # Check both names before starting, configuring or removing either VM.
  for vm in qd-collector qd-sensor; do
    if [ -e "$lima_home/$vm" ] || [ -L "$lima_home/$vm" ]; then
      check_vm "$vm"
    elif [ "$1" != up ] && [ "$1" != down ]; then
      refuse "$vm" "instance missing. Run ./lab.sh up first."
    fi
  done
}

create_vm() {
  local dir="$lima_home/$1"
  if [ ! -e "$dir" ] && [ ! -L "$dir" ]; then
    limactl create --tty=false --name="$1" --cpus=1 --memory=1 --disk=10 --mount-none \
      --containerd=none --network=lima:user-v2 --set '.user.name="analyst"' template:ubuntu-24.04
    [ -d "$dir" ] && [ ! -L "$dir" ] || refuse "$1" "unexpected instance directory"
    (umask 077; set -C; printf '%s\n' "$lab_root" "$1" > "$dir/.quiet-dashboard-owner")
  fi
  check_vm "$1"
}

up() {
  case $(uname -m) in
    arm64) zip=Zircolite-4.12.0-linux-arm64.zip
           sum=cde76d909f37746e77cfa78fef941eb255515c67347a93282b1f495c9f33d3a1 ;;
    *)     zip=Zircolite-4.12.0-linux-x64.zip
           sum=bf4b0e4c4de16e0ed854b1bbc313ea3f47d4c4a0569c5c6bd2d5d79ec502e680 ;;
  esac
  for vm in qd-collector qd-sensor; do
    say "Preparing $vm"
    create_vm "$vm"
    limactl start --tty=false "$vm"
    check_vm "$vm"
    limactl shell --workdir=/ "$vm" mkdir -p /tmp/qd
  done
  check_vm qd-collector
  limactl copy vm/collector-setup.sh bpf_socket_filter.yml qd-collector:/tmp/qd/
  check_vm qd-sensor
  limactl copy vm/sensor-setup.sh vm/quiet-dashboard.rules vm/bpf_demo.py qd-sensor:/tmp/qd/
  say "Installing the collector"
  collector env ZIRCOLITE_ZIP="$zip" ZIRCOLITE_SHA256="$sum" bash /tmp/qd/collector-setup.sh
  say "Installing the sensor"
  sensor bash /tmp/qd/sensor-setup.sh
  sleep "$SETTLE"
  status
}

# Is the host still reporting? This is the check a quiet dashboard needs.
status() {
  local last age
  last=$(collector sh -c "grep qd-heartbeat $C 2>/dev/null | tail -1" | sed -E 's/.*audit\(([0-9]+)\..*/\1/')
  if [ -z "$last" ]; then echo "SILENT: the collector has never received a heartbeat"; return; fi
  age=$(( $(collector date +%s) - last ))
  if [ "$age" -gt "$SILENT_AFTER" ]; then
    echo "SILENT: last heartbeat at the collector is ${age}s old (limit ${SILENT_AFTER}s)"
  else
    echo "REPORTING: last heartbeat at the collector is ${age}s old"
  fi
}

# snapshot DIR START END: save both copies, run the Sigma rule on each, write the report
snapshot() {
  local dir=$1 start=$2 end=$3 copy
  mkdir -p "$dir"
  sensor cat "$A" | python3 analyse.py trim "$start" "$end" >"$dir/source.log"
  collector cat "$C" | python3 analyse.py trim "$start" "$end" >"$dir/collector.log"
  collector cat /var/log/qd/arrival.log | python3 analyse.py trim "$start" "$end" >"$dir/arrival.log"
  for copy in source collector; do
    if [ ! -s "$dir/$copy.log" ]; then echo '[]' >"$dir/sigma-$copy.json"; continue; fi
    check_vm qd-collector
    limactl copy "$dir/$copy.log" "qd-collector:/tmp/qd/$copy.log"
    collector sh -c "rm -f /tmp/qd/out.json; cd /opt/zircolite/*/ && ./Zircolite --events /tmp/qd/$copy.log --auditd-input \
      --ruleset /tmp/qd/bpf_socket_filter.yml --outfile /tmp/qd/out.json" >"$dir/sigma-$copy.txt" 2>&1
    collector cat /tmp/qd/out.json >"$dir/sigma-$copy.json"
  done
  python3 analyse.py report "$dir" "$start" "$end" | tee "$dir/report.md"
}

demo() { sensor python3 /tmp/qd/bpf_demo.py; }

run_test() {
  local start end dir
  dir="evidence/$(date -u +%Y%m%dT%H%M%SZ)-test-$1"
  case $1 in
    1|2|3|4) ;;
    *) echo "Choose test 1, 2, 3 or 4"; exit 1 ;;
  esac
  start=$(now)
  case $1 in
    1) say "Writing one ordinary event"
       sensor auditctl -m "qd-test-1 ordinary event" ;;
    2) say "Attaching a harmless socket filter"
       demo ;;
    3) say "Stopping log forwarding on the sensor for ${OUTAGE}s"
       trap 'sensor systemctl start syslog.socket rsyslog' EXIT
       sensor systemctl stop syslog.socket rsyslog
       sleep $((OUTAGE / 2))
       demo
       sleep $((OUTAGE - OUTAGE / 2))
       say "During the outage"
       status | tee /tmp/qd-status.$$
       snapshot "$dir/during" "$start" "$(now)"
       mv /tmp/qd-status.$$ "$dir/during/status.txt"
       say "Restoring log forwarding"
       sensor systemctl start syslog.socket rsyslog
       trap - EXIT
       dir="$dir/after" ;;
    4) say "Running tcpdump for a few seconds"
       sensor timeout 5 tcpdump -i eth0 -c 1 -w /dev/null 'tcp port 9' || true ;;
  esac
  sleep "$SETTLE"
  end=$(now)
  say "Result of test $1"
  status
  snapshot "$dir" "$start" $((end - 2))
  say "Saved in $dir"
}

down() {
  local vm state
  for vm in qd-sensor qd-collector; do
    if [ ! -e "$lima_home/$vm" ] && [ ! -L "$lima_home/$vm" ]; then continue; fi
    check_vm "$vm"
    state=$(limactl list --format '{{.Status}}' "$vm")
    case $state in
      Running) limactl stop "$vm" ;;
      Stopped) ;;
      *) refuse "$vm" "unexpected instance status: $state" ;;
    esac
    check_vm "$vm"
    limactl delete "$vm"
  done
}

case ${1:-} in
  up|status|down) preflight "$1"; "$1" ;;
  test) preflight test; run_test "${2:-}" ;;
  *) sed -n '2p' "$0"; exit 1 ;;
esac
