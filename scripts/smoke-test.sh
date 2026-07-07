#!/usr/bin/env bash
set -euo pipefail

compose=${COMPOSE:-docker compose}

cleanup() {
  $compose down --remove-orphans >/dev/null 2>&1 || true
}
trap cleanup EXIT

$compose up -d --build

for name in ipt-router ipt-client ipt-server; do
  for _ in $(seq 1 30); do
    if docker inspect -f '{{.State.Running}}' "$name" 2>/dev/null | grep -q true; then
      break
    fi
    sleep 1
  done
  running=$(docker inspect -f '{{.State.Running}}' "$name" 2>/dev/null || true)
  if [ "$running" != "true" ]; then
    echo "$name did not start" >&2
    docker ps -a >&2
    exit 1
  fi
done

# Wait for the server HTTP process to accept connections through the routed path.
for _ in $(seq 1 30); do
  if docker exec ipt-client curl -fsS --max-time 2 http://10.20.0.10:8000 | grep -q 'iptables lab server: server'; then
    break
  fi
  sleep 1
done

docker exec ipt-client ping -c 2 10.20.0.10 >/dev/null

docker exec ipt-client curl -fsS --max-time 5 http://10.20.0.10:8000 | grep -q 'iptables lab server: server'

docker exec ipt-router sh -lc 'test "$(sysctl -n net.ipv4.ip_forward)" = "1"'
docker exec ipt-router iptables -nvL >/dev/null
docker exec ipt-router iptables -t nat -nvL >/dev/null
docker exec ipt-router vim --version | head -1 | grep -q 'VIM - Vi IMproved'

# Verify the lab can actually enforce a FORWARD rule inside the router namespace.
docker exec ipt-router iptables -I FORWARD 1 -s 10.10.0.10 -d 10.20.0.10 -p tcp --dport 8000 -j DROP
if docker exec ipt-client curl -fsS --max-time 2 http://10.20.0.10:8000 >/dev/null 2>&1; then
  echo 'FORWARD DROP rule did not block client -> server:8000' >&2
  exit 1
fi

docker exec ipt-router iptables -D FORWARD 1
docker exec ipt-client curl -fsS --max-time 5 http://10.20.0.10:8000 | grep -q 'iptables lab server: server'

echo 'iptables-lab smoke test passed'
