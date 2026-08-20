# Secure Remote Access Lab with Tailscale, Subnet Routing, MagicDNS, and AdGuard Home

## Overview

This project documents the design, validation, and troubleshooting of a secure remote-access solution for a private home-lab network.

The environment uses **Tailscale** to provide encrypted remote connectivity without exposing management services directly to the public Internet. A Linux server acts as a **Tailscale subnet router**, allowing authorized remote devices to reach systems that do not run Tailscale themselves. **MagicDNS** provides stable names for native Tailscale nodes, while **AdGuard Home** provides DNS filtering for the local network.

The project demonstrates practical experience with:

- Tailscale mesh VPN
- Subnet routing
- MagicDNS
- Split-DNS concepts
- Linux IP forwarding
- TCP/IP troubleshooting
- macOS DNS inspection
- Remote Desktop (RDP) troubleshooting
- Network service validation with `ping`, `nc`, `dig`, `tcpdump`, and `scutil`
- Secure remote-management design
- AdGuard Home DNS integration

> **Privacy note:** Hostnames, Tailnet names, public identifiers, and unique device addresses have been removed or generalized.

---

## Project Goals

1. Reach private `10.0.0.0/24` resources securely while away from the LAN.
2. Avoid opening RDP, SSH, or administrative web interfaces to the public Internet.
3. Support direct Tailscale access for systems that run the Tailscale client.
4. Support subnet-routed access for LAN-only systems.
5. Use stable DNS names instead of memorizing VPN IP addresses.
6. Identify and correct routing, DNS, and application-layer failures independently.
7. Maintain a design that can be expanded into a more resilient home-lab management plane.

---

## High-Level Architecture

```text
Remote Mac / Mobile Device
          |
          | Encrypted Tailscale tunnel
          |
          +-------------------------------+
          |                               |
          v                               v
 Direct Tailscale Node             Tailscale Subnet Router
 MagicDNS hostname                 Linux Server
 100.x.y.z                         advertises 10.0.0.0/24
          |                               |
          |                               v
          |                         Private Home LAN
          |                          10.0.0.0/24
          |                               |
          |                 +-------------+-------------+
          |                 |             |             |
          v                 v             v             v
       RDP/SSH           Gateway       Printers       LAN-only
    direct to node       / router      / IoT          systems
```

---

## Design Decisions

### Native Tailscale Nodes

Devices running Tailscale should normally be accessed using their **MagicDNS hostname**:

```text
server-name.<tailnet>.ts.net
```

or, when supported:

```text
server-name
```

This provides a direct encrypted path between Tailscale nodes.

### LAN-Only Devices

Devices that cannot run Tailscale are accessed through the advertised private subnet:

```text
10.0.0.0/24
```

Examples include:

- Network gateways
- Printers
- Appliances
- Cameras
- Embedded devices
- Other unmanaged systems

### Why Not Use the LAN Address for Everything?

The subnet router itself also runs Tailscale. Connecting to that machine using its direct Tailscale identity avoids unnecessarily routing traffic through its own advertised LAN subnet.

Preferred:

```text
remote-client -> Tailscale -> server Tailscale IP/name
```

Instead of:

```text
remote-client -> Tailscale -> subnet route -> server LAN IP
```

---

## What Was Validated

### Layer 3 Connectivity

Remote systems successfully reached private LAN addresses:

```bash
ping 10.0.0.1
ping 10.0.0.67
```

Successful ICMP proved that:

- The client received the subnet route.
- Tailscale connectivity was functioning.
- The subnet router forwarded private-network traffic.
- Return routing was functional.

### Packet-Level Validation

A packet capture on the subnet router confirmed remote traffic traversing the Tailscale interface:

```bash
sudo tcpdump -ni tailscale0 'host 10.0.0.1 or icmp'
```

The capture showed:

- TCP three-way handshake
- HTTP requests
- HTTP `200 OK` responses
- Bidirectional acknowledgements
- Normal TCP session closure

This proved the routing path independently of browser behavior.

### TCP Service Testing from macOS

`netcat` was used to distinguish routing failures from closed or unavailable services:

```bash
nc -vz 10.0.0.67 22
nc -vz 10.0.0.67 80
nc -vz 10.0.0.67 443
nc -vz 10.0.0.67 8083
nc -vz 10.0.0.67 5900
nc -vz 10.0.0.67 3389
```

Observed behavior demonstrated an important troubleshooting principle:

> **Ping success does not prove that an application service is available.**

A host can be reachable while an individual TCP port is closed, filtered, or experiencing an application-layer problem.

---

## RDP Troubleshooting Finding

The Linux server accepted TCP connections on RDP port `3389`, but an RDP session through the server's LAN address was unreliable.

A direct connection to the server's Tailscale address worked.

That isolated the issue away from:

- Internet connectivity
- Basic Tailscale connectivity
- RDP listener availability

The preferred RDP target became the server's **MagicDNS name** rather than its LAN address.

Example:

```text
home-server.<tailnet>.ts.net
```

This also avoids depending on memorized `100.x.x.x` addresses.

---

## DNS Findings

### MagicDNS

macOS successfully resolved Tailscale node names through Tailscale's resolver:

```text
100.100.100.100
```

Example test:

```bash
dscacheutil -q host -a name home-server
dscacheutil -q host -a name home-server.<tailnet>.ts.net
```

### macOS Split DNS

The active DNS configuration was inspected with:

```bash
scutil --dns
```

The system showed:

- A Tailscale search domain
- Tailscale's DNS resolver
- A Tailscale `utun` interface
- A separate local DNS resolver

This confirmed that MagicDNS was installed and active on macOS.

### AdGuard Home Local Name Resolution

A direct query to AdGuard Home for a private host name returned `NXDOMAIN`:

```bash
dig @<ADGUARD_IP> INTERNAL-HOSTNAME
```

This proved that AdGuard Home did **not** have a local DNS record for that host.

This is separate from MagicDNS. Tailscale can resolve Tailscale nodes while AdGuard Home remains unaware of ordinary private host records.

---

## Recommended DNS Model

Use two logical namespaces:

### Tailscale-managed devices

```text
device-name.<tailnet>.ts.net
```

Resolved by MagicDNS.

### LAN-only devices

Use a private namespace such as:

```text
device-name.home.arpa
```

Resolved by an internal DNS server such as AdGuard Home.

Example:

```text
nas.home.arpa        -> 10.0.0.20
printer.home.arpa    -> 10.0.0.30
gateway.home.arpa    -> 10.0.0.1
```

`home.arpa` is preferable to inventing a public-looking domain for private residential infrastructure.

---

## Security Principles Applied

- No public RDP port forwarding
- No public SSH port forwarding
- Encrypted Tailscale connectivity
- Private subnet advertisement limited to the actual LAN
- Direct Tailscale connectivity preferred where possible
- Service-level testing rather than assuming ping proves availability
- DNS namespaces separated between overlay-network nodes and LAN-only resources
- Sensitive Tailnet identifiers excluded from this repository
- No passwords, API keys, private keys, or authentication tokens stored in source control

---

## Repository Structure

```text
.
├── README.md
├── SECURITY.md
├── .gitignore
├── docs
│   ├── architecture.md
│   ├── troubleshooting-runbook.md
│   └── lessons-learned.md
└── scripts
    ├── linux
    │   └── tailscale-subnet-router-check.sh
    └── macos
        └── remote-access-diagnostics.sh
```

---

## Skills Demonstrated

This project is suitable for demonstrating hands-on experience with:

**Networking**
- IPv4 routing
- Subnetting
- Overlay networks
- TCP/UDP service validation
- DNS
- Split DNS
- Packet analysis

**Linux Administration**
- IP forwarding
- Service inspection
- Network interface analysis
- Packet capture
- Firewall-aware troubleshooting

**Security**
- Zero-trust-style remote access
- Reduction of Internet-exposed attack surface
- Least-exposure remote administration
- Separation of transport, DNS, and application-layer troubleshooting

**Troubleshooting**
- Layered fault isolation
- Evidence-based validation
- Packet-level confirmation
- macOS DNS troubleshooting
- Service-port testing

---

## Future Improvements

Planned improvements are documented in the project runbook and include:

- Tailscale SSH as a secondary management path
- Restricted access policies/grants
- Split DNS for `home.arpa`
- Local AdGuard DNS rewrites
- Remote-management health checks
- Monitoring for subnet-router availability
- Documentation of disaster-recovery access methods

---

## Disclaimer

This repository is a sanitized technical portfolio project. Example IP addresses and hostnames represent private infrastructure patterns and should be adapted before use in another environment.
