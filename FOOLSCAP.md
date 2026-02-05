# Sovereign Silverblue — Foolscap

*One page. Beginning, middle, end. Ship it.*

## What Is It?
A hardened, privacy-first Fedora Silverblue image you can boot into. Pull once, reboot, done.

## Who Is It For?
- Security-conscious laptop users
- Developers who want sane defaults
- People tired of configuring the same hardening on every install

## Beginning (The Problem)
Every Silverblue install starts naked:
- Network trusts everything
- DNS leaks to whoever
- No drift detection
- No monitoring
- You spend hours hardening, every time

## Middle (The Solution)
A bootc container image with:
- [ ] Zero-trust network (no autoconnect, MAC randomization, DoT DNS)
- [ ] Kernel hardening (sysctls, audit enabled)
- [ ] Boot optimizations (ACPI fixes, NVMe tuning)
- [ ] myconmon pre-installed (drift detection + RPN alerting)
- [ ] NVIDIA/AMD hybrid GPU support (optional layer)

## End (The Result)
```bash
bootc switch quay.io/jbold/sovereign-silverblue
reboot
# You're hardened.
```

## First Milestone
- [ ] Containerfile that builds
- [ ] Push to quay.io
- [ ] Boot it on one machine (yours)

## Non-Goals (v1)
- Desktop customization (theming, apps)
- Server use case
- Multi-machine fleet management

---

*Created: 2026-02-05 00:41 CST*
