#!/usr/bin/env bash
set -euo pipefail

role="${ROLE:-shell}"

case "$role" in
  router)
    sysctl -w net.ipv4.ip_forward=1 >/dev/null
    iptables -F
    iptables -t nat -F
    iptables -P INPUT ACCEPT
    iptables -P FORWARD ACCEPT
    iptables -P OUTPUT ACCEPT
    echo "router ready: eth0=external, eth1=labnet"
    exec sleep infinity
    ;;
  client)
    ip route replace default via 10.10.0.254
    echo "client ready: try ping 10.20.0.10 or curl http://10.20.0.10:8000"
    exec sleep infinity
    ;;
  server)
    ip route replace default via 10.20.0.254
    mkdir -p /srv/www
    hostname > /srv/www/index.html
    echo "iptables lab server: $(hostname)" >> /srv/www/index.html
    echo "server ready: serving http://10.20.0.10:8000"
    cd /srv/www
    exec python3 -m http.server 8000 --bind 0.0.0.0
    ;;
  *)
    exec sleep infinity
    ;;
esac
