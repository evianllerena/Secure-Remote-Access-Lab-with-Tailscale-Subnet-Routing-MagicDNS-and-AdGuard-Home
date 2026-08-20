#!/usr/bin/env bash
set -u

# Sanitized macOS diagnostic helper.
# Usage:
#   ./remote-access-diagnostics.sh 10.0.0.67 home-server.example.ts.net

LAN_IP="${1:-10.0.0.67}"
TAILSCALE_NAME="${2:-home-server.example.ts.net}"

echo "=== DATE ==="
date

echo
echo "=== ROUTE TO LAN TARGET ==="
route -n get "$LAN_IP" 2>&1 || true

echo
echo "=== PING LAN TARGET ==="
ping -c 3 "$LAN_IP" 2>&1 || true

echo
echo "=== TCP PORT TESTS ==="
for port in 22 80 443 3389 5900 8083; do
  echo "--- $LAN_IP:$port ---"
  nc -vz -w 5 "$LAN_IP" "$port" 2>&1 || true
done

echo
echo "=== MAGICDNS LOOKUP ==="
dscacheutil -q host -a name "$TAILSCALE_NAME" 2>&1 || true

echo
echo "=== DNS CONFIGURATION ==="
scutil --dns 2>&1 || true

echo
echo "=== COMPLETE ==="
