# Sovereign Silverblue

A hardened, privacy-first Fedora Silverblue image. Pull once, reboot, done.

## What You Get

- **Zero-trust network**: No autoconnect, MAC randomization, DNS-over-TLS only
- **Kernel hardening**: Security sysctls, audit enabled, IPv6 privacy
- **Boot optimizations**: Tuned for modern laptops
- **Drift detection**: myconmon pre-installed

## Quick Start

```bash
# Switch to Sovereign Silverblue
sudo bootc switch quay.io/jbold/sovereign-silverblue

# Reboot into your hardened system
sudo reboot
```

## Build Locally

```bash
podman build -t sovereign-silverblue .
```

## What's Inside

| Layer | Purpose |
|-------|---------|
| Kernel hardening | sysctls, cmdline args |
| Network zero-trust | NM config, resolved hardening |
| myconmon | Drift detection + RPN alerting |

## Philosophy

Your laptop should be secure by default, not after hours of configuration.

## License

MIT
