# Architecture

## Components

### Remote Client

A macOS laptop connects from external networks using the Tailscale client.

Responsibilities:

- Establish encrypted Tailnet connectivity
- Accept advertised subnet routes
- Use MagicDNS
- Initiate RDP/HTTP/other management traffic

### Linux Home Server

The Linux server serves multiple roles:

- Tailscale node
- Tailscale subnet router
- Remote desktop endpoint
- Container host
- AdGuard Home host
- Private web-service host

The subnet router advertises:

```text
10.0.0.0/24
```

### AdGuard Home

AdGuard Home provides filtering DNS for the LAN.

A key finding was that public DNS forwarding alone does not create DNS records for private hostnames. Local DNS rewrites or conditional forwarding must be configured when local hostnames should resolve through AdGuard.

### MagicDNS

MagicDNS provides DNS names for nodes registered directly with Tailscale.

Example:

```text
home-server.<tailnet>.ts.net
```

This should be preferred for remote access to systems already running Tailscale.

---

## Traffic Paths

### Direct Tailscale

```text
Remote Mac
   |
   | Tailscale
   v
Tailscale node
```

Used for:

- RDP
- SSH
- Direct node administration

### Subnet-Routed Traffic

```text
Remote Mac
   |
   | Tailscale
   v
Subnet Router
   |
   | 10.0.0.0/24
   v
LAN-only device
```

Used for:

- Gateway/router
- Printers
- Appliances
- Other systems without Tailscale

---

## Routing Requirements

On the Linux subnet router:

```bash
sysctl net.ipv4.ip_forward
```

Expected:

```text
net.ipv4.ip_forward = 1
```

Tailscale should advertise only the necessary private subnet.

Example:

```bash
sudo tailscale set --advertise-routes=10.0.0.0/24
```

The route must also be approved according to the Tailnet's administrative configuration.

---

## DNS Architecture

Recommended target state:

```text
                       +------------------+
Tailscale names ------>| MagicDNS         |
                       | 100.100.100.100  |
                       +------------------+

                       +------------------+
home.arpa names ------>| AdGuard Home     |
                       | private resolver |
                       +------------------+
```

Do not rely on public recursive DNS to discover RFC1918 hostnames.
