# iptables-lab

Three-container lab for practicing iptables safely inside Docker.

## Topology

```text
client 10.10.0.10  ->  router 10.10.0.254 / 10.20.0.254  ->  server 10.20.0.10:8000
```

The `router` container has `NET_ADMIN` and IPv4 forwarding enabled. Practice most rules there.

The lab also uses deterministic MAC addresses so `iptables -m mac --mac-source` exercises are reproducible:

| Container / Interface | IP | MAC |
| --- | --- | --- |
| `ipt-client` / `eth0` | `10.10.0.10` | `02:42:0a:0a:00:0a` |
| `ipt-router` / `eth0` (`lab_left`) | `10.10.0.254` | `02:42:0a:0a:00:fe` |
| `ipt-router` / `eth1` (`lab_right`) | `10.20.0.254` | `02:42:0a:14:00:fe` |
| `ipt-server` / `eth0` | `10.20.0.10` | `02:42:0a:14:00:0a` |

## Requirements

- Docker
- Docker Compose v2

## Start

```bash
docker compose up -d --build
```

## Shells

```bash
docker exec -it ipt-router bash
docker exec -it ipt-client bash
docker exec -it ipt-server bash
```

## Useful Checks

From the host:

```bash
docker exec ipt-client ping -c 2 10.20.0.10
docker exec ipt-client curl http://10.20.0.10:8000
docker exec ipt-router iptables -nvL --line-numbers
docker exec ipt-router iptables -t nat -nvL --line-numbers
```

## MAC Source Matching

`iptables` can match the source MAC address of packets arriving from the same L2 segment. In this lab, the client has a fixed MAC address, so this rule allows only traffic from `ipt-client` entering the router on `eth0`:

```bash
iptables -P FORWARD DROP
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -i eth0 -m mac --mac-source 02:42:0a:0a:00:0a -s 10.10.0.10 -d 10.20.0.10 -p tcp --dport 8000 -j ACCEPT
```

MAC matching is only meaningful before a packet crosses a router. After routing, the L2 source MAC changes to the previous hop's interface MAC, not the original sender's MAC.

## Reset Rules

Inside `ipt-router`:

```bash
iptables -F
iptables -t nat -F
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT
```

Or recreate everything:

```bash
docker compose down
docker compose up -d
```

## Smoke Test

Run the same smoke test used by CI:

```bash
./scripts/smoke-test.sh
```

The test builds the lab, checks routed connectivity, verifies `iptables` and `vim` are available in the router container, proves a temporary `FORWARD` `DROP` rule blocks traffic, then cleans up with `docker compose down`.

## CI

GitHub Actions runs `.github/workflows/ci.yml` on pushes and pull requests to `main`. The workflow runs `scripts/smoke-test.sh` on an Ubuntu runner and prints Docker Compose diagnostics if the test fails.
