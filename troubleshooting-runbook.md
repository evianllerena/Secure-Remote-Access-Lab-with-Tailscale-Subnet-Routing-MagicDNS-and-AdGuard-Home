# Troubleshooting Runbook

This runbook follows a layered troubleshooting approach.

## 1. Verify Tailscale Connectivity

On the client:

```bash
tailscale status
```

Confirm the client and expected peer/subnet router are online.

---

## 2. Verify Private Route Reachability

```bash
ping 10.0.0.1
ping <TARGET_LAN_IP>
```

If ping succeeds, IP routing and return traffic are likely functional.

Do not stop here.

Ping uses ICMP and does not prove TCP application availability.

---

## 3. Verify the Actual Application Port

From macOS:

```bash
nc -vz <TARGET_IP> 22
nc -vz <TARGET_IP> 80
nc -vz <TARGET_IP> 443
nc -vz <TARGET_IP> 3389
nc -vz <TARGET_IP> 5900
```

Common ports:

| Port | Service |
|---:|---|
| 22 | SSH |
| 80 | HTTP |
| 443 | HTTPS |
| 3389 | RDP |
| 5900 | VNC |

Interpretation:

- `succeeded` — TCP connection established
- `Connection refused` — host reachable, but service is not listening or actively rejected it
- timeout — firewall, route, or filtering may be involved

---

## 4. Check Which Route macOS Uses

```bash
route -n get <TARGET_IP>
```

If a private subnet overlaps with the network currently being visited, route selection can become confusing.

For a Tailscale-delivered route, expect a Tailscale tunnel interface such as `utunX`.

---

## 5. Validate MagicDNS

On macOS:

```bash
dscacheutil -q host -a name <TAILSCALE_NODE>
dscacheutil -q host -a name <TAILSCALE_NODE>.<TAILNET>.ts.net
```

Inspect DNS configuration:

```bash
scutil --dns
```

Expected Tailscale DNS resolver:

```text
100.100.100.100
```

---

## 6. Test the Internal DNS Server Directly

```bash
dig @<INTERNAL_DNS_IP> <INTERNAL_HOSTNAME>
```

If the response is:

```text
status: NXDOMAIN
```

the DNS server does not have a record for that hostname.

That is different from a routing failure.

---

## 7. Packet Capture on the Subnet Router

When server access is available:

```bash
sudo tcpdump -ni tailscale0 'host <TARGET_IP> or icmp'
```

Look for:

- SYN
- SYN/ACK
- ACK
- application request
- application response
- FIN/ACK or normal close

For HTTP, seeing a request and `HTTP/1.1 200 OK` proves successful end-to-end TCP and HTTP flow.

---

## 8. RDP-Specific Isolation

Test direct Tailscale path:

```bash
nc -vz <TAILSCALE_IP> 3389
```

Test subnet-routed LAN path:

```bash
nc -vz <LAN_IP> 3389
```

If direct Tailscale works while the LAN-path session does not, use the direct Tailscale hostname for that node.

Preferred:

```text
server.<tailnet>.ts.net
```

---

## 9. Remote-Recovery Strategy

A single management method is a risk.

Recommended:

1. Tailscale RDP or native remote desktop
2. Tailscale SSH
3. Secondary trusted internal jump host
4. Physical/out-of-band console for emergencies

Avoid depending entirely on one graphical remote-access service.
