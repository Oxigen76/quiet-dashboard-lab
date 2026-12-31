#!/bin/bash
# Offline regression checks. Only the fake limactl below sees these VM names.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export LIMA_HOME="$tmp/instances" PATH="$tmp:/usr/bin:/bin"
mkdir "$LIMA_HOME" "$tmp/lab" "$tmp/other"
cp lab.sh "$tmp/lab/"
cp lab.sh "$tmp/other/"
cat > "$tmp/limactl" <<'FAKE'
#!/bin/bash
set -eu
cd "$LIMA_HOME"
case $1 in
  info) pwd -P; exit ;;
  list) if [ -e "$4/stopped" ]; then echo Stopped; else echo Running; fi; exit ;;
esac
echo "$*" >> calls
case $1 in
  create) mkdir "${3#--name=}" ;;
  start|copy|shell) ;;
  stop) if [ -f fail-stop ]; then exit 1; fi ;;
  delete) [ "$#" = 2 ] && mv "$2" "removed-$2" ;;
  *) exit 1 ;;
esac
FAKE
printf '#!/bin/bash\nexit 0\n' > "$tmp/sleep"
chmod +x "$tmp/limactl" "$tmp/sleep"
cd "$LIMA_HOME"
refused() {
  : > calls
  if "$@" > output 2>&1; then echo "Unexpected success: $*" >&2; exit 1; fi
  grep -q 'Refusing to manage' output
  test ! -s calls
}

# A conflict on the second name must prevent any work on the first.
mkdir qd-sensor
refused ../lab/lab.sh up
refused ../lab/lab.sh down
rmdir qd-sensor
../lab/lab.sh up > output
../lab/lab.sh status > output
refused ../other/lab.sh down
refused ../other/lab.sh up

# Another VM has replaced the collector. No commands should reach either VM.
mv qd-collector original
mkdir qd-collector
for action in up status down; do refused ../lab/lab.sh "$action"; done
refused ../lab/lab.sh test 3
ln -s ../original/.quiet-dashboard-owner qd-collector/.quiet-dashboard-owner
refused ../lab/lab.sh down
unlink qd-collector/.quiet-dashboard-owner
rmdir qd-collector
mv original qd-collector

# Never fall back to forced deletion if a graceful stop fails.
touch fail-stop
if ../lab/lab.sh down; then exit 1; fi
test "$(cat calls)" = "stop qd-sensor"
rm fail-stop
touch qd-collector/stopped
: > calls
../lab/lab.sh down
test -d removed-qd-sensor
test -d removed-qd-collector
test "$(cat calls)" = "stop qd-sensor
delete qd-sensor
delete qd-collector"
: > calls
../lab/lab.sh down
test ! -s calls
echo "VM ownership checks passed"
