# Lessons Learned

## 1. Reachability and Service Availability Are Different

A successful ping proves ICMP connectivity, not that RDP, SSH, HTTPS, or another application works.

Troubleshooting should progress:

```text
DNS -> route -> ICMP -> TCP port -> application -> authentication/session
```

---

## 2. Test the Port, Not Just the Host

`nc -vz` was especially useful because it quickly separated:

- unreachable network
- reachable host with closed service
- reachable and listening service

---

## 3. Packet Capture Removes Guesswork

A packet capture on `tailscale0` confirmed that subnet traffic was reaching the private network and receiving valid responses.

This prevented unnecessary changes to:

- port forwarding
- firewall policy
- subnet advertisements

---

## 4. Native Tailscale Nodes Should Use Direct Tailscale Identity

A server that already runs Tailscale does not need to be reached through its own advertised subnet.

Use:

```text
node-name.<tailnet>.ts.net
```

for direct node access.

Use subnet routing for devices that cannot run Tailscale.

---

## 5. MagicDNS and LAN DNS Solve Different Problems

MagicDNS knows Tailscale nodes.

AdGuard Home does not automatically know every DHCP/private hostname.

If private LAN hostnames should resolve remotely, explicitly design that namespace.

A recommended internal domain is:

```text
home.arpa
```

---

## 6. Do Not Expose RDP or SSH to the Internet

The remote-access requirement was satisfied without creating WAN NAT/port-forward rules.

This significantly reduces unnecessary Internet exposure.

---

## 7. Build Redundant Management Paths

A remote server can be healthy while its graphical remote-management service is not.

Future deployments should include at least one non-GUI administrative path such as Tailscale SSH.
