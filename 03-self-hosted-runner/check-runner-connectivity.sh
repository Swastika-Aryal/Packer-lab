#!/usr/bin/env bash

set -u

TARGET_HOST="${1:-}"
TARGET_PORT="${2:-22}"

echo "=== Self-hosted runner connectivity check ==="
echo "Host: $(hostname 2>/dev/null || echo unknown)"
echo "Time: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
echo

echo "=== Addresses and routes ==="
if command -v ip >/dev/null 2>&1; then
  ip -4 -brief address || true
  echo "-- routes --"
  ip -4 route || true
else
  echo "WARN: 'ip' command not found"
fi
echo

echo "=== Default gateway ==="
if command -v ip >/dev/null 2>&1; then
  GATEWAY="$(ip -4 route show default | awk 'NR==1 {for (i=1; i<=NF; i++) if ($i=="via") {print $(i+1); exit}}')"
  if [ -n "$GATEWAY" ]; then
    echo "Gateway: $GATEWAY"
    if command -v ping >/dev/null 2>&1; then
      ping -c 3 -W 2 "$GATEWAY" && echo "Gateway ping: OK" || echo "Gateway ping: FAIL or ICMP blocked"
    else
      echo "SKIP: ping not installed"
    fi
  else
    echo "FAIL: no IPv4 default gateway found"
  fi
else
  echo "SKIP: cannot determine gateway without 'ip'"
fi
echo

echo "=== DNS ==="
if command -v getent >/dev/null 2>&1; then
  getent ahostsv4 example.com >/dev/null \
    && echo "DNS lookup example.com: OK" \
    || echo "DNS lookup example.com: FAIL"
else
  echo "SKIP: getent not installed"
fi
echo

echo "=== Internet HTTPS ==="
if command -v curl >/dev/null 2>&1; then
  curl -4 --connect-timeout 10 --max-time 15 --head --silent --show-error \
    https://example.com >/dev/null \
    && echo "HTTPS to example.com: OK" \
    || echo "HTTPS to example.com: FAIL"
else
  echo "SKIP: curl not installed"
fi
echo

echo "=== Cross-subnet/private target ==="
if [ -z "$TARGET_HOST" ]; then
  echo "SKIP: pass target private IP or hostname, for example:"
  echo "  ./check-runner-connectivity.sh 10.0.2.10 22"
  exit 0
fi

echo "Target: $TARGET_HOST:$TARGET_PORT"
if command -v ip >/dev/null 2>&1; then
  ip -4 route get "$TARGET_HOST" 2>&1 || true
fi

if command -v nc >/dev/null 2>&1; then
  nc -vz -w 5 "$TARGET_HOST" "$TARGET_PORT" \
    && echo "TCP $TARGET_HOST:$TARGET_PORT: OK" \
    || echo "TCP $TARGET_HOST:$TARGET_PORT: FAIL"
elif command -v timeout >/dev/null 2>&1; then
  timeout 5 bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$TARGET_HOST" "$TARGET_PORT" 2>/dev/null \
    && echo "TCP $TARGET_HOST:$TARGET_PORT: OK" \
    || echo "TCP $TARGET_HOST:$TARGET_PORT: FAIL"
else
  echo "SKIP: neither nc nor timeout/bash TCP support is available"
fi
