#!/bin/bash
# Runs as root inside qd-collector.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq rsyslog unzip curl >/dev/null
install -d -o syslog -g adm /var/log/qd
cat >/etc/rsyslog.d/10-quiet-dashboard.conf <<'R'
# auditd separates enriched fields with a control character; keep it as received
global(parser.escapeControlCharactersOnReceive="off")
module(load="imtcp")
template(name="qdRaw" type="string" string="%msg%\n")
template(name="qdArrival" type="string" string="%timegenerated:::date-rfc3339% %msg%\n")
input(type="imtcp" port="5514" ruleset="qd")
ruleset(name="qd") {
  action(type="omfile" file="/var/log/qd/audit.log" template="qdRaw")
  action(type="omfile" file="/var/log/qd/arrival.log" template="qdArrival")
}
R
rsyslogd -N1 >/dev/null
systemctl restart rsyslog

# Sigma engine: pinned release, checked before use, installed only inside this VM
if [ ! -d /opt/zircolite ]; then
  cd /tmp
  curl -fsSLO "https://github.com/wagga40/Zircolite/releases/download/v4.12.0/$ZIRCOLITE_ZIP"
  echo "$ZIRCOLITE_SHA256  $ZIRCOLITE_ZIP" | sha256sum -c -
  mkdir /opt/zircolite && unzip -q "$ZIRCOLITE_ZIP" -d /opt/zircolite
fi
