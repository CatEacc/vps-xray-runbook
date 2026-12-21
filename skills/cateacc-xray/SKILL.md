---
name: cateacc-xray
description: >-
  Automated production-grade Xray-core v26 & 3x-ui VPS deployment and auditing skill using CatEacc/vps-xray-runbook.
  Use when the user asks an AI agent (Claude Code, Codex, Antigravity, Cursor) to deploy, configure, or inspect VLESS REALITY Vision, VLESS Encryption (ML-KEM-768 / X25519), Hysteria 2 (pinSHA256 + port hopping), Cloudflare CDN XHTTP, or multi-user residential relay on a Debian/Ubuntu/Alpine Linux VPS.
---

# CatEacc Xray-core & 3x-ui Automated VPS Deployment Skill

Use this skill to deploy or audit a production-grade Xray-core node on the user's VPS using the audited open-source scripts from `https://github.com/CatEacc/vps-xray-runbook`.

## Safety & Prerequisites (Mandatory)

1. **Confirm target host before touching anything**:
   - Ask the user for: VPS IPv4/IPv6, SSH port (default `22`), SSH auth method (prefer SSH key; if using a password, advise changing it or switching to SSH keys after setup), and desired deployment mode.
   - Never run DD/reinstall scripts on LXC or OpenVZ containers.
2. **Never expose 3x-ui to the public internet**:
   - `setup.sh` locks `3x-ui` to `127.0.0.1` by default. Keep it bound to `127.0.0.1` and provide the SSH local port-forwarding command (`ssh -L <port>:127.0.0.1:<port> root@<ip>`) unless the user explicitly asks otherwise.
3. **Keep security defaults intact**:
   - Do not disable the default dual-layer outbound `TCP 25` (SMTP) block (`nftables` + Xray routing).
   - Do not hardcode Cloudflare or CloudFront SNIs; let the script probe the built-in 48-domain curated non-CF SNI pool (pure origin + enterprise CDN, zero Cloudflare/CloudFront) directly from the target VPS.
   - For Mode 2 (Cloudflare CDN), you may pass `CF_ORIGIN_GUARD=y` to lock the backhaul port (e.g., `2053`) via `nftables` to Cloudflare official origin IP ranges only (anti-scan against Censys/Shodan).
4. **If the user asks to harden SSH (change port or disable password login)**:
   - Check `/etc/ssh/sshd_config.d/` (especially `50-cloud-init.conf`) for cloud-provider drop-ins that silently override `PasswordAuthentication` or `Port`.
   - On Ubuntu 22.10–23.10 with systemd socket activation, check `ssh.socket` in addition to `ssh.service`.
   - Always verify the final effective config with `sshd -T | grep -E '^(port|permitrootlogin|passwordauthentication)'` and test a new SSH connection **before** closing the current session.
   - Optional: offer `vps-linux-tuning/scripts/ssh-alert.sh` for non-blocking PAM Telegram SSH login alerts.

## Choose the Right Script

- **Panel-free minimal JSON (`pure.sh`)** — Recommended for single-user / lightweight VPS (~25MB RAM), Debian/Ubuntu/Alpine OpenRC, LXC/NAT, or Xray-native `VLESS Encryption` (`ML-KEM-768` / `X25519`).
- **3x-ui web panel (`setup.sh`)** — Recommended for multi-user quota management, visual web UI, or Hysteria 2 + 3x-ui combined deployments on Debian/Ubuntu.

## Non-Interactive One-Line Commands (`pure.sh`)

Run as `root` over SSH:

```bash
# 1. VLESS + TCP + REALITY + Vision (auto-picks lowest-RTT non-CF SNI)
AUTO_YES=1 MODE=1 SUBMODE=2 PORT=443 bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)

# 2. VLESS + XHTTP + REALITY
AUTO_YES=1 MODE=1 SUBMODE=1 PORT=443 bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)

# 3. VLESS Encryption (post-quantum zero-TLS tunnel for relays/dedicated lines; x25519 or mlkem768)
AUTO_YES=1 MODE=1 SUBMODE=4 VLESS_ENC_AUTH=x25519 PORT=443 bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)

# 4. Read-only export of all share links, QR codes, and Clash/Mihomo YAML
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh) 4
```

## Interactive Mode (`setup.sh` / Add-on Tools)

```bash
# Full interactive 3x-ui + Xray + Hysteria 2 menu
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)

# Read-only SNI latency & 4-check probe (zero config changes)
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh) sni

# Rescue blocked IP / NAT VPS via Cloudflare Argo Tunnel
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/scripts/argo-rescue.sh)

# Add zero-disconnect Cloudflare WARP WireProxy unlock (127.0.0.1:40000)
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/scripts/warp-unlock.sh)
```

## Post-Deployment Verification Checklist

Before finishing, verify on the VPS and report cleanly to the user:

1. **Service health**: `systemctl is-active xray` (or `x-ui` / `hysteria-server` / `rc-service xray status` on Alpine).
2. **Config validity**: `xray run -test -c /usr/local/etc/xray/config.json` (for `pure.sh`).
3. **Outbound TCP 25 blocked**: confirm `nft list table inet smtp_guard` is active.
4. **Deliver clean handover**:
   - Exported `vless://` / `hysteria2://` share link(s) and Clash/Mihomo single-line YAML.
   - Selected SNI domain and measured RTT.
   - If `setup.sh` was used: local `127.0.0.1` panel URL, SSH tunnel command, username, and password.
   - Next step recommendation: guide the user to the 30-second client quickstart (`https://cateacc.github.io/start.html`), client rules (`https://github.com/CatEacc/vps-clash-runbook`), and IP/leak inspection (`https://github.com/CatEacc/vps-ip-check`).
