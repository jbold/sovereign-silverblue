# Sovereign Silverblue
# A hardened, privacy-first Fedora Silverblue image
#
# Build: podman build -t sovereign-silverblue .
# Test:  podman run -it sovereign-silverblue cat /etc/os-release

FROM quay.io/fedora/fedora-silverblue:43

# ============================================
# LAYER 1: Kernel & Boot Hardening
# ============================================

# Security sysctls
COPY etc/sysctl.d/99-security-hardening.conf /etc/sysctl.d/
COPY etc/sysctl.d/40-ipv6-privacy.conf /etc/sysctl.d/

# Kernel command line (for bootc)
# Note: Some args need to be set via bootloader, not here
COPY etc/kernel/cmdline /etc/kernel/cmdline

# ============================================
# LAYER 2: Network Zero Trust
# ============================================

COPY etc/NetworkManager/conf.d/00-zero-trust.conf /etc/NetworkManager/conf.d/
COPY etc/systemd/resolved.conf.d/00-dns-hardening.conf /etc/systemd/resolved.conf.d/

# ============================================
# LAYER 3: Monitoring (myconmon)
# ============================================

COPY usr/local/bin/myconmon /usr/local/bin/
COPY etc/myconmon/goss.yaml /etc/myconmon/goss.yaml
RUN chmod +x /usr/local/bin/myconmon

# ============================================
# LAYER 4: Packages (optional)
# ============================================

# Uncomment to layer ASUS tools (for ROG laptops)
# RUN rpm-ostree install asusctl supergfxctl && rpm-ostree cleanup -m

# ============================================
# Metadata
# ============================================

LABEL org.opencontainers.image.title="Sovereign Silverblue"
LABEL org.opencontainers.image.description="Hardened, privacy-first Fedora Silverblue"
LABEL org.opencontainers.image.source="https://github.com/jbold/sovereign-silverblue"
LABEL org.opencontainers.image.version="0.1.0"
