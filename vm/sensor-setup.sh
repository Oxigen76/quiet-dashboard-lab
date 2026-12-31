#!/bin/bash
# Runs as root inside qd-sensor.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq auditd rsyslog tcpdump python3 >/dev/null
install -m 640 /tmp/qd/quiet-dashboard.rules /etc/audit/rules.d/quiet-dashboard.rules
augenrules --load >/dev/null
systemctl enable --now auditd

cat >/etc/rsyslog.d/10-quiet-dashboard.conf <<'R'
module(load="imfile")
template(name="qdForward" type="string" string="<134>1 %timereported:::date-rfc3339% %hostname% audit - - - %msg%\n")
input(type="imfile" File="/var/log/audit/audit.log" Tag="audit" ruleset="qd")
ruleset(name="qd") {
  action(type="omfwd" target="lima-qd-collector.internal" port="5514" protocol="tcp" template="qdForward"
         action.resumeRetryCount="-1" queue.type="LinkedList")
}
R
# rsyslog drops privileges by default and could not read audit.log
sed -i -E 's/^\$(PrivDropTo(User|Group))/#$\1/' /etc/rsyslog.conf
if [ -d /etc/apparmor.d ] && [ -e /etc/apparmor.d/usr.sbin.rsyslogd ]; then
  mkdir -p /etc/apparmor.d/rsyslog.d
  echo '/var/log/audit/** r,' >/etc/apparmor.d/rsyslog.d/quiet-dashboard
  apparmor_parser -r /etc/apparmor.d/usr.sbin.rsyslogd || true
fi
rsyslogd -N1 >/dev/null
systemctl restart rsyslog

cat >/etc/systemd/system/qd-heartbeat.service <<'U'
[Unit]
Description=Quiet dashboard lab heartbeat
After=auditd.service
[Service]
ExecStart=/bin/sh -c 'while :; do auditctl -m "qd-heartbeat"; sleep 10; done'
Restart=always
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload
systemctl enable --now qd-heartbeat
