# CLAUDE.md

## Project Overview

Sovereign Silverblue is a hardened, privacy-first Fedora Silverblue OCI image deployed via `bootc`. It targets security-conscious laptop users who want sane defaults without hours of post-install configuration. This is an early MVP (v0.1.0).

**Philosophy:** "Your laptop should be secure by default, not after hours of configuration."

## Repository Structure

```
sovereign-silverblue/
├── Containerfile                              # OCI image definition (4 layers)
├── README.md                                  # User-facing docs
├── FOOLSCAP.md                                # Product spec / one-pager
├── test.sh                                    # Lint & test runner
├── .yamllint.yml                              # yamllint configuration
├── .hadolint.yml                              # hadolint configuration
├── etc/                                       # Config files copied into the image
│   ├── sysctl.d/
│   │   ├── 99-security-hardening.conf         # Kernel security sysctls
│   │   └── 40-ipv6-privacy.conf               # RFC 4941 IPv6 privacy
│   ├── kernel/
│   │   └── cmdline                            # Kernel boot parameters
│   ├── NetworkManager/conf.d/
│   │   └── 00-zero-trust.conf                 # MAC randomization, no autoconnect, DoT
│   ├── systemd/resolved.conf.d/
│   │   └── 00-dns-hardening.conf              # DNS-over-TLS, DNSSEC, Cloudflare+Quad9
│   └── myconmon/
│       └── goss.yaml                          # Drift detection test definitions
├── tests/                                     # Test suite
│   ├── test_myconmon.sh                       # Unit tests for myconmon functions
│   └── test_configs.sh                        # Config structure & content validation
└── usr/
    └── local/bin/
        └── myconmon                           # Bash script: drift detection + RPN alerting
```

## Build and Test

```bash
# Run all linters + tests (the primary check command)
./test.sh

# Run linters only (shellcheck, yamllint, hadolint)
./test.sh lint

# Run tests only (myconmon unit tests, config validation)
./test.sh test

# Build the container image
./test.sh build
# or: podman build -t sovereign-silverblue .

# Smoke test
podman run -it sovereign-silverblue cat /etc/os-release

# Run drift checks inside the image
podman run -it sovereign-silverblue myconmon check
```

Base image: `quay.io/fedora/fedora-silverblue:43`

Target registry: `quay.io/jbold/sovereign-silverblue`

## Linting

Three linters are configured with config files at the repo root:

| Linter | Config | Targets |
|--------|--------|---------|
| [shellcheck](https://www.shellcheck.net/) | (defaults) | `usr/local/bin/myconmon`, `tests/*.sh`, `test.sh` |
| [yamllint](https://yamllint.readthedocs.io/) | `.yamllint.yml` | `etc/myconmon/goss.yaml` |
| [hadolint](https://github.com/hadolint/hadolint) | `.hadolint.yml` | `Containerfile` |

Install linters: `pip install yamllint` and `npm install -g shellcheck`. Hadolint can be run natively or via `docker run hadolint/hadolint`.

## Test Suite

Tests live in `tests/` and are plain bash (no framework dependency):

- **`tests/test_myconmon.sh`** -- Unit tests for myconmon's pure functions (`calculate_rpn`, `phase_from_rpn`), plus RPN-to-phase integration tests (19 assertions)
- **`tests/test_configs.sh`** -- Validates that all expected config files exist, checks critical security settings are present in each config, verifies Containerfile layer structure, and confirms goss test coverage (32 assertions)

## Architecture: Four-Layer Containerfile

The Containerfile is organized into four distinct layers. When adding new hardening, place it in the correct layer:

| Layer | Purpose | Files |
|-------|---------|-------|
| 1. Kernel & Boot | Security sysctls, audit, boot params | `etc/sysctl.d/*`, `etc/kernel/cmdline` |
| 2. Network Zero Trust | NetworkManager, DNS hardening | `etc/NetworkManager/conf.d/*`, `etc/systemd/resolved.conf.d/*` |
| 3. Monitoring (myconmon) | Drift detection with RPN scoring | `usr/local/bin/myconmon`, `etc/myconmon/goss.yaml` |
| 4. Packages (optional) | Hardware-specific packages | Currently commented out (ASUS tools placeholder) |

## Key Components

### myconmon (drift detection tool)

- Location: `usr/local/bin/myconmon` (194 lines of bash)
- Subcommands: `check`, `status`, `install`, `uninstall`
- Uses [goss](https://github.com/goss-org/goss) to validate system configuration
- RPN (Risk Priority Number) scoring: `S^2 * O * D / 13` with phase thresholds (LOW/MEDIUM/HIGH/CRITICAL)
- Logs events as JSONL to `$XDG_STATE_HOME/myconmon/events.jsonl`
- Desktop notifications via `notify-send` (optional)
- Systemd user timers for on-boot and weekly checks

### Goss tests (`etc/myconmon/goss.yaml`)

- File existence checks for all hardening configs
- File mode check for myconmon (0755)
- Runtime validation: sysctl values, DNS-over-TLS status

## Conventions

### Bash scripts
- Always use `set -euo pipefail`
- Subcommand dispatch via `case "${1:-}" in ... esac`
- XDG Base Directory compliance for state files
- Color output with defined constants (`RED`, `GREEN`, `YELLOW`, `NC`)
- Provide `usage()` function with `-h`/`--help` support
- Avoid `(( var++ ))` under `set -e` (returns exit 1 when var is 0); use `var=$(( var + 1 ))` instead
- Declare and assign `local` variables separately to avoid masking return values (shellcheck SC2155)

### Configuration files
- **Numbering prefix:** `00-` (high priority/early load), `40-` (mid), `99-` (late/override)
- **Zero-trust default:** Deny everything, allowlist explicitly
- **Comment every setting** with its security rationale or RFC reference
- One concern per config file

### Containerfile
- Organize changes into the correct numbered layer
- Add `COPY` directives, not `RUN` commands for config files
- Use `rpm-ostree install` for packages (not `dnf`), and always follow with `rpm-ostree cleanup -m`
- Keep OCI labels up to date (especially `image.version`)

### Git commits
- Format: `<type>: <description>` (e.g., `fix:`, `feat:`, `docs:`)
- Keep commits focused and well-scoped

## Dependencies

Runtime (expected on Fedora Silverblue or installed in image):
- `goss` - Configuration testing framework
- `jq` - JSON parsing (used by myconmon)
- `notify-send` - Desktop notifications (optional, gracefully skipped if absent)
- `systemctl` - Systemd service management
- `resolvectl` - DNS configuration querying

No external language runtimes, package managers, or libraries. Pure config + bash.

## Non-Goals (v1)

- Desktop customization (theming, apps)
- Server use case
- Multi-machine fleet management

## Things to Watch

- No CI/CD pipeline yet -- builds and deploys are manual
- Image not yet published to quay.io
- Version is tracked in the Containerfile `LABEL` (`0.1.0`), update it when making release-worthy changes
- Always run `./test.sh` before committing to catch lint errors and test regressions
- When adding a new config file: add a goss test in `etc/myconmon/goss.yaml` and an assertion in `tests/test_configs.sh`
- When modifying myconmon: ensure `shellcheck usr/local/bin/myconmon` stays clean; add unit tests for new pure functions in `tests/test_myconmon.sh`
