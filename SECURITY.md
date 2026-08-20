# Security Notes

## Repository Sanitization

This repository intentionally excludes:

- Real Tailnet names
- Unique Tailscale IP addresses
- Personal names
- Usernames
- Passwords
- API keys
- Authentication tokens
- Private keys
- Public WAN addresses
- Device serial numbers
- Unique device identifiers

## Secrets

Never commit:

```text
.env
*.key
*.pem
id_rsa*
tailscaled.state
credentials*
secrets*
```

## Remote Access Principles

- Do not expose RDP directly to the public Internet.
- Do not expose SSH directly unless there is a documented requirement and appropriate controls.
- Prefer authenticated overlay-network access.
- Restrict Tailnet policies to required users, devices, and services.
- Use MFA for administrative accounts.
- Maintain independent recovery paths.
- Review DNS and access-control changes before deploying globally.

## DNS

When using an internal DNS resolver through Tailscale, verify that the DNS server is reachable from remote Tailnet devices before forcing it as a global resolver.
