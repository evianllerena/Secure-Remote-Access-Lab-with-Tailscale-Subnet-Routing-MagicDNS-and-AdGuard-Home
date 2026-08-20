#!/usr/bin/env bash
set -u

echo "=== DATE ==="
date

echo
echo "=== HOST ==="
hostnamectl 2>/dev/null || hostname

echo
echo "=== IP FORWARDING ==="
sysctl net.ipv4.ip_forward 2>/dev/null || true

echo
echo "=== TAILSCALE STATUS ==="
tailscale status 2>&1 || true

echo
echo "=== TAILSCALE IP ==="
tailscale ip -4 2>&1 || true

echo
echo "=== ROUTES ==="
ip route 2>&1 || true

echo
echo "=== LISTENING MANAGEMENT PORTS ==="
ss -lntup 2>/dev/null | grep -E ':(22|53|80|443|3389|5900|8083)\b' || true

echo
echo "=== FIREWALL ==="
if command -v ufw >/dev/null 2>&1; then
  ufw status verbose 2>&1 || true
fi

echo
echo "=== COMPLETE ==="
