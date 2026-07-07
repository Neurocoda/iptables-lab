# iptables-lab

Three-container lab for practicing iptables safely inside Docker.

## Topology

```text
client 10.10.0.10  ->  router 10.10.0.254 / 10.20.0.254  ->  server 10.20.0.10:8000
```

The `router` container has `NET_ADMIN` and IPv4 forwarding enabled. Practice most rules there.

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
