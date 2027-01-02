<div align="center">

<h1>vps-xray-runbook</h1>

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-xray-runbook?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-xray-runbook/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-xray-runbook?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-xray-runbook/stargazers)
[![Xray-core](https://img.shields.io/badge/Xray--core-v26.12.31-3b82f6?style=flat-square)](https://github.com/XTLS/Xray-core/releases)
[![3x-ui](https://img.shields.io/badge/3x--ui-v3.13.0-10b981?style=flat-square)](https://github.com/MHSanaei/3x-ui/releases)
[![CI Check](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-xray-runbook/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-xray-runbook/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](../LICENSE)

<p>
  <a href="../README.md"><b>中文文档</b></a> ·
  <b>English</b> ·
  <a href="README_RU.md"><b>Русский</b></a> ·
  <a href="../skills/cateacc-xray/SKILL.md"><b>AI Agent Skill</b></a> ·
  <a href="#quick-start"><b>Quick Start</b></a> ·
  <a href="#setupsh-vs-puresh"><b>setup.sh vs pure.sh</b></a> ·
  <a href="../SNI_STATUS.md"><b>Daily SNI Monitor</b></a> ·
  <a href="#faq"><b>FAQ</b></a> ·
  <a href="https://cateacc.github.io/"><b>Portal</b></a>
</p>

<p><strong>Panel locked to <code>127.0.0.1</code>, audited non-Cloudflare SNI, ready to run in about 15 seconds.</strong></p>

<sub><b>One-click deployment scripts for Xray-core & 3x-ui</b> — includes <code>setup.sh</code> (3x-ui web panel) and <code>pure.sh</code> (panel-free raw JSON, Debian/Ubuntu & Alpine OpenRC), with VLESS REALITY Vision, VLESS Encryption (ML-KEM-768 / X25519), XHTTP + Cloudflare CDN, Hysteria2 (<code>pinSHA256</code> + port hopping), multi-user residential relay routing, and default outbound TCP 25 blocking.</sub>

<br /><br />

<img src="xray_pure_menu.png" alt="vps-xray-runbook interactive menu" width="90%" />

</div>

---

## Quick Start

Run as `root` on a fresh Debian, Ubuntu, or Alpine Linux VPS:

### Option 1: 3x-ui Web Panel (`setup.sh`)
Best for multi-user management, traffic quotas, and visual administration. The panel binds to `127.0.0.1` by default (accessible only via SSH tunnel).

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)
```

### Option 2: Panel-Free Native Xray JSON (`pure.sh`)
Best for minimal footprint (~20-30MB RAM), zero database overhead, Alpine OpenRC / LXC containers, and Xray-native `VLESS Encryption` (post-quantum `ML-KEM-768` / `X25519`).

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)
```

### Option 3: AI Agent Skill (Claude Code / Codex / Cursor / Antigravity)
Prefer letting an AI agent handle deployment and verification? Install the bundled [`skills/cateacc-xray/SKILL.md`](../skills/cateacc-xray/SKILL.md) with one command:

```bash
npx skills add CatEacc/vps-xray-runbook
```

---

## setup.sh vs pure.sh

| Feature | `setup.sh` (3x-ui Panel) | `pure.sh` (Panel-Free JSON) |
| :--- | :--- | :--- |
| **Target OS** | Debian 11/12/13, Ubuntu 20.04/22.04/24.04 | Debian, Ubuntu, Alpine Linux (OpenRC) |
| **Core Stack** | Xray-core v26.12.31 + 3x-ui v3.13.0 | Native Xray-core v26.12.31 only |
| **Protocols** | VLESS REALITY Vision, VLESS XHTTP (TLS/CDN), Hysteria2 (`pinSHA256`) | VLESS REALITY Vision, VLESS Encryption (`ML-KEM-768`), VLESS XHTTP (REALITY / CF CDN), Shadowsocks 2022 |
| **Multi-User & Relay** | 1-50 users on the same port; per-user SOCKS5/HTTP residential relay | 1-50 users on the same port; per-user residential relay without Hijacking direct users |
| **SNI Selection** | 9-region non-Cloudflare audited pool + live TLS 1.3 / X25519 / H2 / RTT probe | Same 9-region non-Cloudflare audited pool + live probe |
| **Client Export** | `vless://`, `hysteria2://`, QR codes, Clash/Mihomo YAML, Loon | `vless://`, `ss://`, QR codes, Clash/Mihomo YAML, Loon |
| **Panel Exposure** | Locked to `127.0.0.1` (SSH tunnel only) | No panel process at all |

---

## Security Defaults

1. **Dual-Layer Outbound TCP 25 (SMTP) Block**: Automatically blocks outbound port 25 via persistent `nftables` (`smtp-guard.service`) AND Xray routing rules to prevent spam-triggered VPS suspensions, while keeping encrypted mail ports (`465`, `587`, `993`) open.
2. **Zero Unpinned Self-Signed TLS (Xray v26+ Ready)**: Xray VLESS connections never rely on `allowInsecure` (REALITY authenticates via X25519 `pbk` / optional `mldsa65` `pqv`, and Cloudflare CDN nodes terminate client TLS on Cloudflare's valid public edge certificate while using Cloudflare `Full` SSL backhaul to origin); self-signed Hysteria2 nodes compute and lock the exact certificate SHA-256 hash (`pinSHA256` / `fingerprint`).
3. **Audited Non-Cloudflare SNI Pool**: Probes candidate domains directly from the target VPS to guarantee TLS 1.3, X25519, HTTP/2, non-Cloudflare hosting, and lowest RTT. Daily automated health checks are published in [SNI_STATUS.md](../SNI_STATUS.md).
4. **Memory-Tiered Kernel Tuning**: Applies BBR + FQ congestion control and scales TCP socket buffers by physical RAM (preventing OOM on 512MB/1GB VPS and safely handling LXC/Docker read-only sysctls).
5. **100% Auditable Source**: Pure Shell + Python scripts with zero closed-source binaries or telemetry; every PR is verified by GitHub Actions CI (`shellcheck` + `xray run -test` config validation).

---

## FAQ

### How does REALITY SNI selection work?
Instead of hardcoding overused big-tech or Cloudflare-fronted domains, both `setup.sh` and `pure.sh` test an audited 9-region non-Cloudflare SNI pool directly on the VPS, verifying TLS 1.3 + X25519 + H2 + non-CF + lowest RTT before writing the config.

### Why did Xray v26+ remove `allowInsecure`?
Xray-core v26+ removed `allowInsecure` to prevent silent MITM attacks. In this repository, Xray VLESS nodes use REALITY public-key authentication (`pbk`) or Cloudflare's public CA-signed edge certificate (never unpinned self-signed client TLS), while self-signed Hysteria2 (`setup.sh`) explicitly pins the server certificate SHA-256 hash (`pinSHA256` / `fingerprint`) alongside self-signed CA bypass in exported share links and Clash YAML.

### How do I access the 3x-ui web panel after running `setup.sh`?
For security, 3x-ui listens only on `127.0.0.1`. Use the SSH local port-forwarding command printed at the end of installation (for example `ssh -L <port>:127.0.0.1:<port> root@<vps-ip>`) and open `https://127.0.0.1:<port>/<basepath>` locally.

### Which script should I choose if I want sing-box instead of Xray?
Use the sister repository [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook), which targets `sing-box v1.14+` with zero deprecation warnings and ~20MB RAM footprint.

---

## CatEacc Open-Source Suite

| Repository | Purpose |
| :--- | :--- |
| [CatEacc/vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) | Xray-core & 3x-ui one-click deployment (`setup.sh` & `pure.sh`) |
| [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) | sing-box v1.14+ zero-deprecation single-binary deployment (`singbox.sh`) |
| [CatEacc/vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) | Linux kernel BBR + FQ tuning, anti-OOM buffers, and TCP 25 guard |
| [CatEacc/vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | Clash / Mihomo / FlClash / Shadowrocket / v2rayN client setup & AI anti-leak rules |
| [CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) | Multi-database IP quality inspection, VPS leak audit, and Claude OTLP/Datadog telemetry check |
