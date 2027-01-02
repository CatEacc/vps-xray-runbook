#!/usr/bin/env bash
# ==============================================================================
# CatEacc 生产级纯原生 Xray-core 无面板手搓 JSON 一键部署脚本 (pure.sh)
# 仓库: https://github.com/CatEacc/vps-xray-runbook
# 核心: Xray-core v26.12.31 (零面板 ~25MB 内存 | 标准 /usr/local/etc/xray/config.json)
# 规范: 100% 对齐 Project X / RPRX 官方文档 (XHTTP / Vision REALITY / mldsa65 / VLESS Encryption / SS-2022)
# ==============================================================================
set -euo pipefail

emit_mihomo_base_yaml() {
    local fname="$1"
    shift
    local lines=("$@")
    [ "${#lines[@]}" -gt 0 ] || return 0
    command -v python3 >/dev/null 2>&1 || return 0
    local py_out _saved _b64 _status_tag
    py_out=$(printf '%s\n' "${lines[@]}" | python3 -c '
import sys, os, re, gzip, base64, pathlib
os.umask(0o077)
fname = sys.argv[1]
lines = [l.strip() for l in sys.stdin if l.strip()]
names = []
pat = re.compile("name:\\s*(\"(?:\\\\.|[^\"\\\\])*\")")
for l in lines:
    m = pat.search(l)
    if m: names.append(m.group(1))
proxies_block = "\n".join("  " + l for l in lines)
names_block = "\n".join(f"      - {n}" for n in names)
yaml_txt = f"""mixed-port: 7890
allow-lan: false
mode: rule
log-level: warning
ipv6: false
unified-delay: true
proxies:
{proxies_block}
proxy-groups:
  - name: "代理节点"
    type: select
    proxies:
{names_block}
      - DIRECT
rules:
  - MATCH,代理节点
"""
saved = "0"
out_p = pathlib.Path("/root") / fname
try:
    if os.path.islink(out_p):
        raise OSError("refusing to write through symlink")
    out_p.write_text(yaml_txt, encoding="utf-8")
    out_p.chmod(0o600)
    saved = "1"
except OSError as e:
    sys.stderr.write(f"  [提示] 写入 {out_p} 失败 ({e})，下方桌面一键命令仍可直接使用。\n")
b64 = base64.b64encode(gzip.compress(yaml_txt.encode("utf-8"), compresslevel=9)).decode("ascii")
print(f"{saved}\t{b64}")
' "$fname" || true)
    IFS=$'\t' read -r _saved _b64 <<< "$py_out"
    [ -n "$_b64" ] || return 0
    if [ "$_saved" = "1" ]; then
        _status_tag="（已存至 /root/${fname}）"
    else
        _status_tag="（仅输出桌面生成命令）"
    fi
    printf "\n  ${GREEN}【Mihomo / FlClash / Bettbox 完整基础可导入配置%s】：${R}\n" "$_status_tag"
    printf "  ${DIM}提示: 复制下方一行到本机终端回车，桌面 1 秒生成完整 .yaml 后选「文件」导入：${R}\n"
    printf "  ${YELLOW}[Windows PowerShell]${R}\n  ${WHITE}\$b=[Convert]::FromBase64String('%s');\$gz=New-Object IO.Compression.GzipStream((New-Object IO.MemoryStream(,\$b)),[IO.Compression.CompressionMode]::Decompress);\$d=[Environment]::GetFolderPath('Desktop');\$f=Join-Path \$d '%s';[IO.File]::WriteAllText(\$f,(New-Object IO.StreamReader(\$gz,[Text.Encoding]::UTF8)).ReadToEnd(),(New-Object Text.UTF8Encoding(\$false)));Write-Host \"Saved: \$f\"${R}\n" "$_b64" "$fname"
    printf "  ${YELLOW}[macOS / Linux]${R}\n  ${WHITE}printf '%%s' '%s' | base64 -d | gunzip > ~/Desktop/%s && echo \"Saved: ~/Desktop/%s\"${R}\n" "$_b64" "$fname" "$fname"
}
export PYTHONUTF8=1
export PYTHONIOENCODING=utf-8
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
_EARLY_MODE="${1:-${MODE:-}}"
_IS_RO_SNI=0
if [ "$_EARLY_MODE" = "sni" ] || [ "$_EARLY_MODE" = "6" ]; then
    _IS_RO_SNI=1
fi
SCRIPT_TMPDIR=""
PURE_RESULT_FILE=""
if [ "$_IS_RO_SNI" != "1" ]; then
    SCRIPT_TMPDIR=$(mktemp -d /tmp/xray-pure.XXXXXX)
    PURE_RESULT_FILE="${SCRIPT_TMPDIR}/pure_result.txt"
fi
cleanup_on_exit() {
    if [ -n "${SCRIPT_TMPDIR:-}" ]; then
        rm -rf "$SCRIPT_TMPDIR"
    fi
}
trap cleanup_on_exit EXIT

if [ "$_IS_RO_SNI" != "1" ] && [ "$(id -u)" -ne 0 ]; then
    echo "[错误] 请使用 root 权限运行本脚本 (sudo bash pure.sh)"
    exit 1
fi

XRAY_VERSION="v26.12.31"
XRAY_BIN="/usr/local/bin/xray"
XRAY_CFG="/usr/local/etc/xray/config.json"
XRAY_SHARE="/usr/local/share/xray"

ESC=$'\033'
R="${ESC}[0m"
B="${ESC}[1m"
DIM="${ESC}[2m"
WHITE="${ESC}[1;37m"
GREEN="${ESC}[1;32m"
CYAN="${ESC}[1;36m"
SKY="${ESC}[38;5;117m"
YELLOW="${ESC}[1;33m"
ORANGE="${ESC}[38;5;208m"
RED="${ESC}[1;31m"
PINK="${ESC}[38;5;205m"

OS_INFO=$(grep -m1 '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"' || echo "Linux")
KERNEL_INFO=$(uname -r | cut -d- -f1)
ARCH_INFO=$(uname -m)
MEM_SHOW=$(LC_ALL=C free -m 2>/dev/null | awk '/^Mem:/ {print $2}')
MEM_SHOW="${MEM_SHOW:-0}"
BBR_STAT=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "unknown")
MPTCP_STAT=$(sysctl -n net.mptcp.enabled 2>/dev/null || echo "n/a")
if [ "$_IS_RO_SNI" = "1" ]; then
    SERVER_IP="${SERVER_IP:-YOUR_SERVER_IP}"
    SCRIPT_VER="v1.5.2"
else
    if [ -z "${SERVER_IP:-}" ]; then
        SERVER_IP=$(curl -4fsSm 4 https://api.ipify.org 2>/dev/null || curl -4fsSm 4 https://ifconfig.me/ip 2>/dev/null || curl -6fsSm 4 https://api64.ipify.org 2>/dev/null || echo "YOUR_SERVER_IP")
    fi
    SCRIPT_VER=$(curl -fsSm 2 https://api.github.com/repos/CatEacc/vps-xray-runbook/releases/latest 2>/dev/null | grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"]+"' | head -n 1 | cut -d'"' -f4 || true)
    SCRIPT_VER="${SCRIPT_VER:-v1.5.2}"
fi
SERVER_IP=$(printf "%s" "$SERVER_IP" | tr -d '[:space:]')
[[ "$SERVER_IP" =~ ^[0-9a-fA-F.:]+$ ]] || SERVER_IP="YOUR_SERVER_IP"

print_cateacc_logo() {
    awk -v stops="0,245,212;0,187,249;155,93,229;241,91,181;255,94,91;255,159,28" -v esc="$ESC" -v rs="$R" -v bd="$B" '
    BEGIN {
        n = split(stops, arr, ";")
        for (i = 1; i <= n; i++) {
            split(arr[i], rgb, ",")
            sr[i] = rgb[1]; sg[i] = rgb[2]; sb[i] = rgb[3]
        }
    }
    {
        line = $0
        len = length(line)
        printf "  %s", bd
        for (j = 1; j <= len; j++) {
            ch = substr(line, j, 1)
            if (ch == " ") { printf " "; continue }
            t = (j - 1) / 41.0
            if (t > 1) t = 1
            pos = t * (n - 1) + 1
            idx = int(pos)
            if (idx >= n) idx = n - 1
            f = pos - idx
            r = int(sr[idx] + (sr[idx+1] - sr[idx]) * f + 0.5)
            g = int(sg[idx] + (sg[idx+1] - sg[idx]) * f + 0.5)
            b = int(sb[idx] + (sb[idx+1] - sb[idx]) * f + 0.5)
            printf "%s[38;2;%d;%d;%dm%s", esc, r, g, b, ch
        }
        printf "%s\n", rs
    }
    ' <<'BANNER'
   ______      __  ______               
  / ____/___ _/ /_/ ____/___ ___________
 / /   / __ `/ __/ __/ / __ `/ ___/ ___/
/ /___/ /_/ / /_/ /___/ /_/ / /__/ /__  
\____/\__,_/\__/_____/\__,_/\___/\___/  
BANNER
}

IS_ALPINE=0
[ -f /etc/alpine-release ] && IS_ALPINE=1
IS_SYSTEMD=0
[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && IS_SYSTEMD=1

svc_is_active() {
    if [ "$IS_SYSTEMD" = "1" ]; then
        systemctl is-active --quiet "$1" 2>/dev/null
    elif command -v rc-service >/dev/null 2>&1; then
        rc-service "$1" status >/dev/null 2>&1
    else
        return 1
    fi
}

svc_enable_now() {
    if [ "$IS_SYSTEMD" = "1" ]; then
        systemctl enable --now "$1" >/dev/null 2>&1 || true
    elif command -v rc-update >/dev/null 2>&1; then
        rc-update add "$1" default >/dev/null 2>&1 || true
        rc-service "$1" start >/dev/null 2>&1 || true
    fi
}

svc_restart() {
    if [ "$IS_SYSTEMD" = "1" ]; then
        systemctl restart "$1"
    elif command -v rc-service >/dev/null 2>&1; then
        rc-service "$1" restart
    fi
}

svc_disable_now() {
    if [ "$IS_SYSTEMD" = "1" ]; then
        systemctl disable --now "$1" >/dev/null 2>&1 || true
    elif command -v rc-service >/dev/null 2>&1; then
        rc-service "$1" stop >/dev/null 2>&1 || true
        rc-update del "$1" default >/dev/null 2>&1 || true
    fi
}

svc_badge() {
    if svc_is_active "$1"; then
        printf "${GREEN}● 运行中${R}"
    elif { [ "$IS_SYSTEMD" = "1" ] && systemctl list-unit-files "${1}.service" 2>/dev/null | grep -q "^${1}\.service"; } || [ -x "/etc/init.d/${1}" ]; then
        printf "${YELLOW}● 已停止${R}"
    else
        printf "${DIM}○ 未安装${R}"
    fi
}

check_exit_input() {
    local v
    v=$(printf "%s" "${1:-}" | tr -d '\r\n[:space:]' | tr '[:upper:]' '[:lower:]')
    case "$v" in
        0|q|quit|exit)
            printf "  ${DIM}已退出脚本。${R}\n"
            exit 0
            ;;
    esac
}

validate_port() {
    local p="$1" def="$2"
    if [[ "$p" =~ ^[0-9]+$ ]] && [ "$((10#$p))" -ge 1 ] && [ "$((10#$p))" -le 65535 ]; then
        echo "$((10#$p))"
    else
        printf "  ${ORANGE}-> [提示] 端口 '%s' 非法，已自动使用默认端口 %s${R}\n" "$p" "$def" >&2
        echo "$def"
    fi
}

get_ssh_ports() {
    local ports=""
    if command -v sshd >/dev/null 2>&1; then
        ports=$(sshd -T 2>/dev/null | awk '$1=="port"{print $2}')
    fi
    if [ -z "$ports" ] && [ -f /etc/ssh/sshd_config ]; then
        ports=$(awk '/^[[:space:]]*Port[[:space:]]+[0-9]+/{print $2}' /etc/ssh/sshd_config 2>/dev/null)
    fi
    [ -z "$ports" ] && ports="22"
    printf "%s\n" "$ports" | sort -u
}

validate_client_count() {
    local n="${1:-1}"
    if [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le 50 ]; then
        echo "$n"
    else
        echo "1"
    fi
}

clean_domain() {
    printf "%s" "$1" | tr -d '\r\n"' | tr -d "'" | sed -E 's#^https?://##; s#/.*$##; s#:[0-9]+$##' | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]'
}

strip_brackets() {
    local v
    v=$(printf "%s" "${1:-}" | tr -d '[:space:]')
    v="${v#[}"
    v="${v%]}"
    printf "%s" "$v"
}

has_ipv4_egress() {
    if [ "${HAS_IPV4_EGRESS:-}" = "0" ]; then return 1; fi
    if [ "${HAS_IPV4_EGRESS:-}" = "1" ]; then return 0; fi
    if [[ "${SERVER_IP:-}" == *:* ]]; then
        if command -v ip >/dev/null 2>&1 && ip -4 route show default 2>/dev/null | grep -q .; then
            return 0
        fi
        return 1
    fi
    if command -v ip >/dev/null 2>&1; then
        ip -4 route show default 2>/dev/null | grep -q . && return 0
        ip -6 route show default 2>/dev/null | grep -q . && return 1
    fi
    return 0
}

domain_resolves_to_ip() {
    local dom="$1" target_ip="$2"
    if command -v python3 >/dev/null 2>&1; then
        DOM_CHK="$dom" IP_CHK="$target_ip" python3 -c '
import os, socket, ipaddress, sys
dom = os.environ["DOM_CHK"]
try:
    want = ipaddress.ip_address(os.environ["IP_CHK"].strip("[]"))
    infos = socket.getaddrinfo(dom, None)
except Exception:
    sys.exit(1)
for info in infos:
    raw = info[4][0].split("%", 1)[0]
    try:
        if ipaddress.ip_address(raw) == want:
            sys.exit(0)
    except ValueError:
        pass
sys.exit(1)
' 2>/dev/null
        return $?
    fi
    { getent ahostsv4 "$dom" 2>/dev/null; getent ahostsv6 "$dom" 2>/dev/null; getent hosts "$dom" 2>/dev/null; } | awk '{print $1}' | grep -Fxq "$target_ip"
}

safe_sed_i() {
    local expr="$1" f="$2" dir tmp
    [ -f "$f" ] || return 0
    dir=$(dirname "$f")
    tmp=$(mktemp "${dir}/.sed.XXXXXX" 2>/dev/null) || return 1
    if ! sed "$expr" "$f" > "$tmp" 2>/dev/null; then
        rm -f "$tmp"
        return 1
    fi
    chmod --reference="$f" "$tmp" 2>/dev/null || true
    if ! mv -f "$tmp" "$f" 2>/dev/null; then
        rm -f "$tmp"
        return 1
    fi
}

MODE="${1:-${MODE:-}}"
SNI_QUERY_ARG="${2:-}"
AUTO_YES="${AUTO_YES:-0}"
if [ -z "$MODE" ]; then
    clear 2>/dev/null || true
    printf '\n'
    print_cateacc_logo
    printf '\n'
    printf "  ${CYAN}猫e/acc (CatEacc)${R} ${DIM}· 纯原生 Xray-core 无面板手搓 JSON 脚本 ${YELLOW}${SCRIPT_VER}${R}\n"
    printf "  ${ESC}[38;2;241;91;181m──────────────────────────────────────────────────────────────────${R}\n"
    printf "  ${SKY}OS:${R}       ${GREEN}${OS_INFO} (${ARCH_INFO})${R}\n"
    printf "  ${SKY}Kernel:${R}   ${GREEN}${KERNEL_INFO}${R}  ${DIM}|${R}  ${SKY}BBR:${R} ${GREEN}${BBR_STAT}${R}  ${DIM}|${R}  ${SKY}MPTCP:${R} ${GREEN}${MPTCP_STAT}${R}\n"
    printf "  ${SKY}Memory:${R}   ${GREEN}${MEM_SHOW} MB${R}  ${DIM}|${R}  ${SKY}IP:${R} ${CYAN}${SERVER_IP}${R}\n"
    printf "  ${SKY}Service:${R}  xray $(svc_badge xray)  ${DIM}|${R}  ${PINK}Xray ${XRAY_VERSION} (零面板 ~25MB RAM)${R}\n"
    printf "  ${SKY}Config:${R}   ${DIM}${XRAY_CFG}${R}\n"
    printf "  ${SKY}GitHub:${R}   ${CYAN}https://github.com/CatEacc/vps-xray-runbook${R}\n"
    printf "  ${ESC}[38;2;241;91;181m──────────────────────────────────────────────────────────────────${R}\n\n"
    printf "  ${WHITE}请选择部署方案（纯官方 Xray-core，无面板）：${R}\n"
    printf "  ${GREEN}[1]${R} ${WHITE}直连节点 / 家宽落地部署${R} ${CYAN}★ 推荐 · REALITY / VLESS-Enc / mldsa65 / SS-2022 中转${R}\n"
    printf "      ${DIM}100%% 原生手搓 JSON，回车默认 443，支持 9 大地区非 CF SNI 自动测速复检${R}\n"
    printf "  ${GREEN}[2]${R} ${WHITE}Cloudflare CDN 优选${R} ${YELLOW}· VLESS + XHTTP + TLS${R}\n"
    printf "      ${DIM}隐藏源站真实 IP、晚高峰兜底，回车默认 2053 可自选回源端口${R}\n"
    printf "  ${GREEN}[3]${R} ${WHITE}纯系统底层内核调优模式${R} ${ORANGE}· 零代理内核${R}\n"
    printf "      ${DIM}BBR+FQ / 按内存分档缓冲 / 1GB Swap / MPTCP 防护 / 默认封 TCP 25 / Fail2ban${R}\n"
    printf "  ${GREEN}[4]${R} ${WHITE}一键导出所有节点链接 & 二维码${R} ${CYAN}· 只读${R}\n"
    printf "  ${GREEN}[5]${R} ${WHITE}本机家宽 / 商宽 / 机房 IP 与环境快检${R} ${SKY}· 只读 · 不测流媒体${R}\n"
    printf "  ${GREEN}[6]${R} ${WHITE}REALITY 优选 SNI 测速与域名四重体检${R} ${CYAN}· 只读 · 零改动筛域名${R}\n\n"
    read -rp "$(printf "${YELLOW}  请输入方案编号 [1-6] (回车默认 1，输入 0/q/exit 退出): ${R}")" MODE || MODE="1"
    check_exit_input "$MODE"
    MODE="${MODE:-1}"
fi

LISTEN_PORT="${LISTEN_PORT:-}"
SUBMODE="${SUBMODE:-}"          # 1=XHTTP+REALITY, 2=raw+Vision+REALITY, 3=家宽SS-2022落地, 4=VLESS Encryption(后量子零TLS)
REALITY_SNI="${REALITY_SNI:-addons.mozilla.org}"
REALITY_SELF_STEAL="0"
ENABLE_MLDSA65="${ENABLE_MLDSA65:-n}"

has_caddy_service_unit() {
    [ -f /lib/systemd/system/caddy.service ] || [ -f /usr/lib/systemd/system/caddy.service ] || [ -f /etc/systemd/system/caddy.service ] || [ -x /etc/init.d/caddy ]
}

setup_reality_self_steal_caddy() {
    local domain="$1"
    local backend_port=8443
    local site_dir="/var/www/reality-site"
    local caddyfile="/etc/caddy/Caddyfile"
    printf "\n  ${CYAN}-> 正在部署 REALITY 偷自己本机伪装站 (Caddy -> 127.0.0.1:%s)...${R}\n" "$backend_port"
    if ! command -v caddy >/dev/null 2>&1 || ! has_caddy_service_unit; then
        if command -v apt-get >/dev/null 2>&1; then
            export DEBIAN_FRONTEND=noninteractive
            apt-get -o DPkg::Lock::Timeout=60 update -qq >/dev/null 2>&1 || true
            apt-get -o DPkg::Lock::Timeout=60 install -y -qq debian-keyring debian-archive-keyring apt-transport-https curl gnupg >/dev/null 2>&1 || true
            curl -1sLf --connect-timeout 10 --max-time 30 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
            curl -1sLf --connect-timeout 10 --max-time 30 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
            apt-get -o DPkg::Lock::Timeout=60 update -qq >/dev/null 2>&1 || true
            apt-get -o DPkg::Lock::Timeout=60 install -y -qq caddy >/dev/null
        elif command -v apk >/dev/null 2>&1; then
            apk add --no-cache caddy >/dev/null
        else
            printf "  ${RED}[错误] 请先手动安装 Caddy 后再运行偷自己模式。${R}\n"
            exit 1
        fi
    fi
    mkdir -p "$site_dir" /etc/caddy
    cat > "${site_dir}/index.html" << EOF
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${domain}</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; background: #0f172a; color: #e2e8f0; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; }
    .card { max-width: 520px; padding: 32px; border: 1px solid #334155; border-radius: 12px; background: #1e293b; }
    h1 { margin: 0 0 12px; font-size: 22px; color: #f8fafc; }
    p { margin: 0; line-height: 1.6; color: #94a3b8; font-size: 14px; }
  </style>
</head>
<body>
  <div class="card">
    <h1>${domain}</h1>
    <p>Personal infrastructure notes and status endpoint. All public services are operational.</p>
  </div>
</body>
</html>
EOF
    local caddy_bak=""
    if [ -f "$caddyfile" ]; then
        caddy_bak="${caddyfile}.bak.$(date +%Y%m%d%H%M%S)"
        cp -a "$caddyfile" "$caddy_bak"
        printf "  ${ORANGE}-> [保护] 检测到已有 %s，已自动备份至 %s${R}\n" "$caddyfile" "$caddy_bak"
    fi
    cat > "$caddyfile" << EOF
{
    https_port ${backend_port}
    admin off
    servers {
        protocols h1 h2
    }
}

${domain}:${backend_port} {
    root * ${site_dir}
    file_server
}
EOF
    caddy fmt --overwrite "$caddyfile" >/dev/null 2>&1 || true
    svc_enable_now caddy
    svc_restart caddy >/dev/null 2>&1 || true
    local ok=0
    for _ in $(seq 1 15); do
        if curl -fsSI --max-time 4 --resolve "${domain}:${backend_port}:127.0.0.1" "https://${domain}:${backend_port}" 2>/dev/null | grep -qiE '^HTTP/(2|1\.1) 200'; then
            ok=1
            break
        fi
        sleep 3
    done
    if [ "$ok" -ne 1 ]; then
        if [ -n "$caddy_bak" ] && [ -f "$caddy_bak" ]; then
            cp -a "$caddy_bak" "$caddyfile" 2>/dev/null || true
            svc_restart caddy >/dev/null 2>&1 || true
            printf "  ${ORANGE}-> [恢复] 已还原原有 %s 配置。${R}\n" "$caddyfile"
        fi
        printf "  ${RED}[错误] Caddy 自动签发 %s 的 TLS 1.3 证书失败！请检查 80 端口是否放行及域名是否关闭 CF 小黄云。${R}\n" "$domain"
        journalctl -u caddy -n 20 --no-pager 2>/dev/null || true
        exit 1
    fi
    if command -v nft >/dev/null 2>&1; then
        mkdir -p /etc/nftables.d
        cat > /etc/nftables.d/reality-self-guard.nft << EOF
table inet reality_self_guard {
    chain input {
        type filter hook input priority 0; policy accept;
        iifname != "lo" tcp dport ${backend_port} drop
    }
}
EOF
        nft delete table inet reality_self_guard >/dev/null 2>&1 || true
        if nft -f /etc/nftables.d/reality-self-guard.nft >/dev/null 2>&1 && [ "$IS_SYSTEMD" = "1" ]; then
            cat > /etc/systemd/system/reality-self-guard.service << 'EOF'
[Unit]
Description=REALITY Self-Steal Backend Port Guard
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /etc/nftables.d/reality-self-guard.nft
ExecStop=/usr/sbin/nft delete table inet reality_self_guard

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload >/dev/null 2>&1 || true
            systemctl enable reality-self-guard.service >/dev/null 2>&1 || true
        fi
    fi
    printf "  ${GREEN}[OK] Caddy 本机伪装站与 TLS 1.3 证书就绪 (https://%s -> 127.0.0.1:%s，已封锁外网直连 %s)${R}\n" "$domain" "$backend_port" "$backend_port"
}
ENABLE_ANTISTEAL="${ENABLE_ANTISTEAL:-n}"
VLESS_ENC_AUTH="${VLESS_ENC_AUTH:-x25519}"
CF_DOMAIN="cf.example.com"
CF_OPT_HOST="www.visa.com.hk"
CF_ORIGIN_GUARD="${CF_ORIGIN_GUARD:-n}"
CF_ECH_XMUX="${CF_ECH_XMUX:-n}"
ENABLE_RELAY="n"
RES_IP=""
RES_PORT=""
RES_SS_PASS=""
RES_WHITELIST_IP="${RES_WHITELIST_IP:-${WHITELIST_IP:-}}"

verify_reality_sni() {
    local target_sni="$1"
    command -v python3 >/dev/null 2>&1 || return 0
    printf "  ${SKY}-> 正在对 ${WHITE}%s${SKY} 执行实时四重复检 (TLS 1.3+H2 / 非 CF / 无国内 CDN / 大陆可达)...${R}\n" "$target_sni"
    local chk_out
    chk_out=$(SNI_TEST="$target_sni" python3 - << 'CHKPY'
import os, ssl, socket, time, json, http.client, urllib.request
h = os.environ["SNI_TEST"].strip()
ctx = ssl.create_default_context()
ctx.set_alpn_protocols(["h2", "http/1.1"])
t0 = time.monotonic()
try:
    with socket.create_connection((h, 443), timeout=3.0) as sock:
        with ctx.wrap_socket(sock, server_hostname=h) as ss:
            rtt = (time.monotonic() - t0) * 1000
            ver, alpn = ss.version(), ss.selected_alpn_protocol()
    http_code = 0
    location = ""
    cdn = "Direct"
    try:
        conn = http.client.HTTPSConnection(h, timeout=3.0)
        conn.request("HEAD", "/", headers={"User-Agent": "Mozilla/5.0"})
        resp = conn.getresponse()
        http_code = resp.status
        hdrs = {k.lower(): v for k, v in resp.getheaders()}
        location = hdrs.get("location", "")
        conn.close()
        srv = hdrs.get("server", "").lower()
        via = hdrs.get("via", "").lower()
        served = hdrs.get("x-served-by", "").lower()
        if "cf-ray" in hdrs or "cf-cache-status" in hdrs or "cloudflare" in srv:
            cdn = "CF"
        elif "x-akamai-transformed" in hdrs or "akamai-grn" in hdrs or "akamai" in srv:
            cdn = "Akamai"
        elif "x-fastly-request-id" in hdrs or "fastly-restarts" in hdrs or "fastly" in srv or "cache-" in served:
            cdn = "Fastly"
        elif "x-amz-cf-id" in hdrs or "x-amz-cf-pop" in hdrs or "cloudfront" in via or "cloudfront" in srv:
            cdn = "CloudFront"
        elif any(k in hdrs for k in ("x-iinfo", "x-sucuri-id", "x-azure-ref", "x-vercel-id", "x-nf-request-id", "x-pantheon-styx-hostname")):
            cdn = "EntCDN"
        if cdn == "Direct":
            try:
                dreq = urllib.request.Request(f"https://dns.google/resolve?name={h}&type=A", headers={"User-Agent": "CatEacc-SNI-Check/2.0"})
                doh = json.loads(urllib.request.urlopen(dreq, timeout=2.5).read().decode("utf-8", errors="ignore"))
                cnames = " ".join(a.get("data", "").lower() for a in doh.get("Answer", []) if a.get("type") == 5)
                if "cloudflare" in cnames:
                    cdn = "CF"
                elif any(k in cnames for k in ("akamai", "edgekey", "edgesuite", "akamaiedge", "akadns")):
                    cdn = "Akamai"
                elif "fastly" in cnames:
                    cdn = "Fastly"
                elif "cloudfront" in cnames:
                    cdn = "CloudFront"
                elif any(k in cnames for k in ("incapdns", "imperva", "edgecast", "azureedge", "azurefd", "pantheonsite", "stackpath", "cdn77", "bunnycdn", "sucuri", "adobeaemcloud")):
                    cdn = "EntCDN"
            except Exception:
                pass
    except Exception:
        pass
    cn_note, cn_warn = "国内探针暂跳过", ""
    try:
        payload = json.dumps({"type": "http", "target": h, "locations": [{"country": "CN"}], "limit": 2, "measurementOptions": {"protocol": "HTTPS", "port": 443, "request": {"method": "HEAD", "path": "/"}}}).encode()
        req = urllib.request.Request("https://api.globalping.io/v1/measurements", data=payload, headers={"Content-Type": "application/json", "User-Agent": "CatEacc-SNI-Check/1.0"})
        mid = json.loads(urllib.request.urlopen(req, timeout=5).read().decode()).get("id")
        if mid:
            finished = None
            for _ in range(12):
                time.sleep(1.0)
                r = json.loads(urllib.request.urlopen(f"https://api.globalping.io/v1/measurements/{mid}", timeout=5).read().decode())
                if r.get("status") == "finished":
                    finished = r.get("results", [])
                    break
            if finished is None:
                cn_warn = "中国大陆探针超时未响应(疑似被墙)"
            elif finished:
                ok_cnt, cn_cdn_ip = 0, ""
                for item in finished:
                    res = item.get("result", {})
                    if res.get("status") == "finished" and res.get("statusCode", 0) > 0:
                        ok_cnt += 1
                    rip = res.get("resolvedAddress", "")
                    if rip and not cn_cdn_ip:
                        try:
                            cc = urllib.request.urlopen(f"https://ipinfo.io/{rip}/country", timeout=2.5).read().decode().strip()
                            if cc == "CN":
                                cn_cdn_ip = rip
                        except Exception:
                            pass
                cn_note = f"大陆实测 {ok_cnt}/{len(finished)} 通"
                if cn_cdn_ip:
                    cn_warn = f"存在中国大陆 CDN 节点({cn_cdn_ip})"
                elif ok_cnt == 0:
                    cn_warn = "中国大陆节点全部不可达(疑似被墙)"
    except Exception:
        pass
    warns = []
    if ver != "TLSv1.3": warns.append(f"TLS={ver}")
    if alpn != "h2": warns.append(f"ALPN={alpn}")
    if cdn in ("CF", "CloudFront"): warns.append(f"套了 {cdn} 免费公共 CDN")
    if cn_warn: warns.append(cn_warn)
    cdn_desc = "纯源站(Direct)" if cdn == "Direct" else f"付费企业CDN({cdn})"
    if warns:
        print(f"WARN|{ver}/{alpn} {rtt:.0f}ms | {cn_note} | 风险: {'; '.join(warns)}")
    else:
        print(f"OK|{ver}/{alpn} {rtt:.0f}ms | {cdn_desc} | 无国内 CDN | {cn_note}")
except Exception as e:
    print(f"WARN|443 握手失败 ({e})")
CHKPY
    ) || true
    case "$chk_out" in
        OK\|*)   printf "  ${GREEN}[实时复检通过]${R} %s\n" "${chk_out#OK|}"; return 0 ;;
        WARN\|*) printf "  ${YELLOW}[实时复检警告]${R} %s\n" "${chk_out#WARN|}"; return 1 ;;
    esac
    return 1
}

SNI_ARR=()
run_sni_speedtest_table() {
    SNI_ARR=()
    command -v python3 >/dev/null 2>&1 || return 1
    local vps_cc sni_list idx tag f1 f2 f3
    vps_cc=$( (curl -fsSm 2 https://ipinfo.io/country 2>/dev/null || curl -fsSm 2 https://ifconfig.co/country-iso 2>/dev/null || true) | tr -dc 'A-Za-z' | tr '[:lower:]' '[:upper:]' | head -c 2 )
    echo ""
    printf "  ${YELLOW}[说明]${R} ${DIM}REALITY 选站铁律：纯海外、TLSv1.3+H2、非 CF、无国内 CDN、国内直连可达，同地区低延迟更自然。${R}\n"
    printf "  ${SKY}-> 正在并发测速当前地区 (${CYAN}${vps_cc:-GLOBAL}${SKY}) 本土站 + 全球通用兜底池...${R}\n"
    sni_list=$(VPS_CC="$vps_cc" python3 - << 'SNIPY'
import os, ssl, socket, time
from concurrent.futures import ThreadPoolExecutor

GLOBAL_POOL = [
    ("www.kernel.org",     "Linux 内核官网"),
    ("addons.mozilla.org", "Firefox 扩展商店"),
    ("www.python.org",     "Python 官网"),
    ("www.openssl.org",    "OpenSSL 加密库官网"),
    ("www.debian.org",     "Debian Linux 官网"),
]
REGIONAL = {
    "US": ("美国", [
        ("www.ebay.com",    "eBay 国际电商"),
        ("www.airbnb.com",  "Airbnb 爱彼迎"),
        ("www.ups.com",     "UPS 国际物流"),
        ("www.amd.com",     "AMD 芯片官网"),
        ("www.harvard.edu", "哈佛大学官网"),
    ]),
    "CA": ("加拿大", [
        ("www.utoronto.ca",   "多伦多大学官网"),
        ("www.aircanada.com", "加拿大航空官网"),
        ("www.uwo.ca",        "加拿大韦仕敦大学"),
        ("www.ebay.com",      "eBay 国际电商"),
        ("www.harvard.edu",   "哈佛大学官网"),
    ]),
    "JP": ("日本", [
        ("www.sony.jp",        "索尼日本官网"),
        ("www.nintendo.co.jp", "任天堂日本官网"),
        ("www.uniqlo.com",     "优衣库官网"),
        ("www.asics.com",      "亚瑟士官网"),
        ("www.rakuten.co.jp",  "日本乐天官网"),
    ]),
    "HK": ("香港", [
        ("www.mandarinoriental.com", "香港文华东方酒店"),
        ("www.k11musea.com",         "香港 K11 MUSEA"),
        ("www.pacificplace.com.hk",  "香港太古广场"),
        ("www.cathaypacific.com",    "国泰航空官网"),
        ("www.cityu.edu.hk",         "香港城市大学"),
    ]),
    "SG": ("新加坡", [
        ("www.singaporeair.com",   "新加坡航空官网"),
        ("www.marinabaysands.com", "新加坡滨海湾金沙"),
        ("www.visitsingapore.com", "新加坡旅游局"),
        ("www.capitaland.com",     "凯德集团官网"),
        ("www.nus.edu.sg",         "新加坡国立大学"),
    ]),
    "TW": ("台湾", [
        ("www.msi.com",      "微星国际官网"),
        ("www.gigabyte.com", "技嘉国际官网"),
        ("www.evaair.com",   "台湾长荣航空"),
        ("www.acer.com",     "宏碁国际官网"),
        ("www.benq.com",     "明基国际官网"),
    ]),
    "KR": ("韩国", [
        ("www.naver.com",     "韩国 Naver 门户"),
        ("www.samsung.com",   "三星国际官网"),
        ("www.koreanair.com", "大韩航空官网"),
        ("www.coupang.com",   "韩国 Coupang 电商"),
        ("www.lg.com",        "LG 国际官网"),
    ]),
    "EU": ("欧洲", [
        ("www.bosch.com",         "德国博世官网"),
        ("www.adidas.com",        "德国阿迪达斯官网"),
        ("www.bmw.com",           "宝马国际官网"),
        ("www.mercedes-benz.com", "梅赛德斯奔驰官网"),
        ("www.sap.com",           "德国 SAP 官网"),
    ]),
    "GB": ("英国", [
        ("www.virginatlantic.com",  "英国维珍航空"),
        ("www.marksandspencer.com", "英国玛莎百货"),
        ("www.unilever.com",        "英国联合利华"),
        ("www.arm.com",             "英国 ARM 官网"),
        ("www.cam.ac.uk",           "剑桥大学官网"),
    ]),
}
cc = os.environ.get("VPS_CC", "")
if cc in ("US", "CA", "JP", "HK", "SG", "TW", "KR", "GB"):
    rk = cc
elif cc in ("DE", "NL", "FR", "CH", "AT", "SE", "FI", "PL", "IT", "ES", "LU", "IE", "NO", "DK", "BE", "CZ"):
    rk = "EU"
else:
    rk = ""

r_name, r_pool = REGIONAL.get(rk, ("", []))
all_items = [("REG", h, d) for h, d in r_pool] + [("GLB", h, d) for h, d in GLOBAL_POOL]

def probe(item):
    grp, host, desc = item
    ctx = ssl.create_default_context()
    ctx.set_alpn_protocols(["h2", "http/1.1"])
    t0 = time.monotonic()
    try:
        with socket.create_connection((host, 443), timeout=2.5) as sock:
            with ctx.wrap_socket(sock, server_hostname=host) as ss:
                if ss.version() == "TLSv1.3" and ss.selected_alpn_protocol() == "h2":
                    return (grp, (time.monotonic() - t0) * 1000, host, desc)
    except Exception:
        pass
    return None

with ThreadPoolExecutor(max_workers=12) as ex:
    res = [r for r in ex.map(probe, all_items) if r]

reg_res = sorted([r for r in res if r[0] == "REG"], key=lambda x: x[1])
glb_res = sorted([r for r in res if r[0] == "GLB"], key=lambda x: x[1])
if r_name and reg_res:
    print(f"HDR|当前地区推荐 ({r_name}) · 按实测延迟排序")
    for _, rtt, host, desc in reg_res[:5]:
        print(f"ITEM|{host}|{rtt:.1f}|{desc}")
if glb_res:
    print("HDR|全球通用兜底池 · 跨区通用 · 按实测延迟排序")
    for _, rtt, host, desc in glb_res[:5]:
        print(f"ITEM|{host}|{rtt:.1f}|{desc}")
SNIPY
) || true
    [ -n "$sni_list" ] || return 1
    idx=1
    while IFS='|' read -r tag f1 f2 f3; do
        [ -z "$tag" ] && continue
        if [ "$tag" = "HDR" ]; then
            echo ""
            printf "  ${SKY}【%s】${R}\n" "$f1"
        elif [ "$tag" = "ITEM" ]; then
            SNI_ARR+=("$f1")
            printf "    ${GREEN}%2d)${R} ${WHITE}%-23s${R} ${DIM}(${YELLOW}%6s ms${DIM} | ${CYAN}%s${DIM})${R}\n" "$idx" "$f1" "$f2" "$f3"
            idx=$((idx + 1))
        fi
    done <<< "$sni_list"
    [ "${#SNI_ARR[@]}" -gt 0 ]
}

readonly_sni_menu() {
    local arg_dom="${1:-}" pick="" check_dom=""
    echo ""
    command -v python3 >/dev/null 2>&1 || { echo "  [提示] 当前系统缺少 python3，请先执行 apt-get update && apt-get install -y python3"; exit 1; }
    echo "=================================================================="
    echo "  REALITY 优选 SNI 测速与域名四重体检（纯只读，不修改本机任何配置）"
    echo "=================================================================="
    if [ -n "$arg_dom" ]; then
        check_dom=$(clean_domain "$arg_dom")
        if [[ ! "$check_dom" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
            echo "  [错误] 域名格式非法: ${check_dom}"
            exit 1
        fi
        if verify_reality_sni "$check_dom"; then
            printf "  ${GREEN}-> [可直接填入]${R} SNI: ${WHITE}%s${R}  |  Dest: ${WHITE}%s:443${R}\n" "$check_dom" "$check_dom"
        else
            printf "  ${ORANGE}-> [不建议选用]${R} %s 存在风险项，建议改用无警告的本土非 CF 域名\n" "$check_dom"
        fi
        echo "=================================================================="
        exit 0
    fi

    if run_sni_speedtest_table; then
        if [ ! -t 0 ]; then
            echo ""
            verify_reality_sni "${SNI_ARR[0]}" || true
            printf "  ${GREEN}-> [推荐参数]${R} SNI: ${WHITE}%s${R}  |  Dest: ${WHITE}%s:443${R} ${DIM}(纯只读未改配置)${R}\n" "${SNI_ARR[0]}" "${SNI_ARR[0]}"
            echo "=================================================================="
            exit 0
        fi
        echo ""
        read -rp "$(printf "  ${YELLOW}-> 输入编号 [1-${#SNI_ARR[@]}] 或自定义域名做四重体检 (回车默认测第 1 名，q 退出): ${R}")" pick || pick="q"
        if [[ "${pick:-}" =~ ^[Qq0]$ ]]; then
            echo "=================================================================="
            exit 0
        fi
        if [ -z "${pick:-}" ]; then
            check_dom="${SNI_ARR[0]}"
            if verify_reality_sni "$check_dom"; then
                printf "  ${GREEN}-> [推荐参数]${R} SNI: ${WHITE}%s${R}  |  Dest: ${WHITE}%s:443${R} ${DIM}(纯只读未改配置)${R}\n" "$check_dom" "$check_dom"
            else
                printf "  ${ORANGE}-> [提示]${R} %s 存在告警，建议从上方列表另选其它候选站\n" "$check_dom"
            fi
            echo "=================================================================="
            exit 0
        fi
        while [ -n "${pick:-}" ] && [[ ! "$pick" =~ ^[Qq0]$ ]]; do
            if [[ "$pick" =~ ^[0-9]+$ ]] && [ "$pick" -ge 1 ] && [ "$pick" -le "${#SNI_ARR[@]}" ]; then
                check_dom="${SNI_ARR[$((pick - 1))]}"
            else
                check_dom=$(clean_domain "$pick")
            fi
            if [[ "$check_dom" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                if verify_reality_sni "$check_dom"; then
                    printf "  ${GREEN}-> [可直接填入]${R} SNI: ${WHITE}%s${R}  |  Dest: ${WHITE}%s:443${R}\n" "$check_dom" "$check_dom"
                else
                    printf "  ${ORANGE}-> [不建议选用]${R} %s 存在上述风险项，请换其它本土非 CF 域名\n" "$check_dom"
                fi
            else
                printf "  ${ORANGE}-> [提示] 域名或编号格式无效: %s${R}\n" "$pick"
            fi
            echo ""
            read -rp "$(printf "  ${YELLOW}-> 继续输入其他编号或自定义域名体检 (直接回车退出): ${R}")" pick || break
        done
    else
        printf "  ${ORANGE}-> [提示] 候选池测速未命中可用站点，可直接输入自定义域名体检：${R}\n"
        if [ -t 0 ]; then
            read -rp "$(printf "  ${YELLOW}-> 请输入要体检的域名 (直接回车退出): ${R}")" pick || pick=""
            if [ -n "${pick:-}" ]; then
                check_dom=$(clean_domain "$pick")
                if [[ "$check_dom" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                    verify_reality_sni "$check_dom" || true
                else
                    printf "  ${ORANGE}-> [提示] 域名格式无效: %s${R}\n" "$pick"
                fi
            fi
        fi
    fi
    echo "=================================================================="
    exit 0
}

NODE_PREFIX=""
CLIENT_COUNT="1"
CLIENT_REMARKS=""
RES_PROTO="ss"
RES_USER=""

prompt_multi_clients() {
    local def_prefix="$1"
    printf "\n  ${CYAN}─── 节点命名与同端口批量添加客户（直接回车默认单用户） ───${R}\n"
    read -rp "$(printf "  ${YELLOW}请输入节点前缀名（如 att-vless-reality，回车默认 %s）: ${R}" "$def_prefix")" NODE_PREFIX
    NODE_PREFIX=$(printf "%s" "${NODE_PREFIX:-$def_prefix}" | tr -d '\r\n' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
    [ -z "$NODE_PREFIX" ] && NODE_PREFIX="$def_prefix"

    read -rp "$(printf "  ${YELLOW}本次在该端口添加几个客户？[1-50] (回车默认 1): ${R}")" CLIENT_COUNT
    check_exit_input "$CLIENT_COUNT"
    CLIENT_COUNT=$(printf "%s" "${CLIENT_COUNT:-1}" | tr -d '\r\n[:space:]')
    CLIENT_COUNT="${CLIENT_COUNT:-1}"
    if [[ ! "$CLIENT_COUNT" =~ ^[0-9]+$ ]] || [ "${CLIENT_COUNT:-1}" -lt 1 ] || [ "${CLIENT_COUNT:-1}" -gt 50 ]; then
        CLIENT_COUNT="1"
    fi

    if [ "$CLIENT_COUNT" -eq 1 ]; then
        read -rp "$(printf "  ${YELLOW}请输入客户备注名（如 自用，留空回车自动生成随机 8 位英文名）: ${R}")" CLIENT_REMARKS
    else
        read -rp "$(printf "  ${YELLOW}请输入 %s 个客户备注名（英文逗号分隔，如 自用,朋友A；留空或不足自动补随机英文）: ${R}" "$CLIENT_COUNT")" CLIENT_REMARKS
    fi
    CLIENT_REMARKS=$(printf "%s" "${CLIENT_REMARKS:-}" | tr -d '\r\n')
}

prompt_relay_ss() {
    RES_PROTO="ss"
    RES_USER=""
    read -rp "是否给这批新客户绑定后端家宽 / 住宅代理落地？[y/N]: " ENABLE_RELAY
    ENABLE_RELAY="${ENABLE_RELAY:-n}"
    if [[ "$ENABLE_RELAY" =~ ^[Yy]$ ]]; then
        printf "  ${GREEN}[1]${R} 自建家宽 SS-2022（粘贴 ss:// 或 IP）  ${GREEN}[2]${R} 第三方静态住宅代理（SOCKS5 / HTTP）\n"
        read -rp "请选择对接方式 [1-2] (回车默认 1): " _rm
        if [ "${_rm:-1}" = "2" ]; then
            printf "  ${GREEN}[1]${R} SOCKS5  ${GREEN}[2]${R} HTTP\n"
            read -rp "请选择住宅代理协议 [1-2] (回车默认 1 SOCKS5): " _pt
            [ "${_pt:-1}" = "2" ] && RES_PROTO="http" || RES_PROTO="socks"
            read -rp "请输入住宅代理 IP 或域名: " RES_IP
            RES_IP=$(strip_brackets "$RES_IP")
            read -rp "请输入住宅代理端口: " RES_PORT
            RES_PORT=$(validate_port "${RES_PORT:-1080}" 1080)
            read -rp "请输入住宅代理用户名（无认证直接回车）: " RES_USER
            RES_USER=$(printf "%s" "$RES_USER" | tr -d '\r\n')
            if [ -n "$RES_USER" ]; then
                read -rp "请输入住宅代理密码: " RES_SS_PASS
                RES_SS_PASS=$(printf "%s" "$RES_SS_PASS" | tr -d '\r\n')
            else
                RES_SS_PASS=""
            fi
            echo "  [已配置] 第三方住宅出站: ${RES_PROTO}://${RES_IP}:${RES_PORT}"
            return 0
        fi
        read -rp "请粘贴家宽 ss:// 链接（或直接输入家宽 IPv4）: " RES_INPUT
        if [[ "$RES_INPUT" == ss://* ]] && command -v python3 >/dev/null 2>&1; then
            local parsed
            parsed=$(SS_URI="$RES_INPUT" python3 - << 'SSPY'
import os, base64, urllib.parse
u = os.environ.get("SS_URI", "").strip()
body = u[5:].split("#", 1)[0].split("?", 1)[0].rstrip("/")
def b64dec(s):
    s = urllib.parse.unquote(s).strip()
    pad = "=" * (-len(s) % 4)
    for fn in (base64.urlsafe_b64decode, base64.b64decode):
        try:
            return fn(s + pad).decode("utf-8")
        except Exception:
            pass
    return s
if "@" not in body:
    body = b64dec(body)
if "@" in body:
    cred, hp = body.rsplit("@", 1)
    cred_dec = urllib.parse.unquote(cred)
    if ":" not in cred_dec:
        cred_dec = b64dec(cred_dec)
    pwd = cred_dec.split(":", 1)[1] if ":" in cred_dec else cred_dec
    if ":" in hp:
        host, port = hp.rsplit(":", 1)
        port = port.strip()
        if port.isdigit() and 1 <= int(port) <= 65535:
            print(f"{host.strip('[]')}|{port}|{pwd.strip()}")
SSPY
            ) || true
            if [ -n "$parsed" ]; then
                IFS='|' read -r RES_IP RES_PORT RES_SS_PASS <<< "$parsed"
                echo "  [解析成功] 落地=${RES_IP}:${RES_PORT}"
                return 0
            else
                echo "  [提示] ss:// 链接解析失败，请改为分步输入："
                read -rp "请输入后端家宽机 IP: " RES_IP
                RES_IP=$(strip_brackets "$RES_IP")
            fi
        else
            RES_IP=$(strip_brackets "$RES_INPUT")
        fi
        read -rp "请输入后端家宽 SS-2022 端口: " RES_PORT
        RES_PORT=$(validate_port "${RES_PORT:-30001}" 30001)
        read -rp "请输入后端家宽 SS-2022 密钥: " RES_SS_PASS
        RES_SS_PASS=$(printf "%s" "$RES_SS_PASS" | tr -d '[:space:]')
    fi
}

case "$MODE" in
    1)
        if [ "$AUTO_YES" = "1" ]; then
            SUBMODE="${SUBMODE:-2}"
            if [ "$SUBMODE" = "3" ]; then
                RAND_PORT=$(shuf -i 50001-60000 -n 1 2>/dev/null || echo 54321)
                LISTEN_PORT=$(validate_port "${PORT:-$RAND_PORT}" "$RAND_PORT")
                RES_WHITELIST_IP="${WHITELIST_IP:-${RES_WHITELIST_IP:-}}"
            elif [ "$SUBMODE" = "4" ]; then
                LISTEN_PORT=$(validate_port "${PORT:-443}" 443)
                VLESS_ENC_AUTH="${VLESS_ENC_AUTH:-x25519}"
                NODE_PREFIX="${PREFIX:-VLESS-Encryption}"
                CLIENT_COUNT=$(validate_client_count "${CLIENTS:-1}")
                CLIENT_REMARKS="${REMARKS:-}"
                ENABLE_RELAY="n"
            else
                LISTEN_PORT=$(validate_port "${PORT:-443}" 443)
                if [ -n "${SNI:-}" ]; then
                    REALITY_SNI=$(clean_domain "$SNI")
                    if [[ ! "$REALITY_SNI" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                        printf "  ${ORANGE}-> [提示] SNI 域名格式非法 (%s)，自动回退 addons.mozilla.org${R}\n" "$REALITY_SNI"
                        REALITY_SNI="addons.mozilla.org"
                    fi
                elif run_sni_speedtest_table && [ "${#SNI_ARR[@]}" -gt 0 ]; then
                    REALITY_SNI="${SNI_ARR[0]}"
                else
                    REALITY_SNI="addons.mozilla.org"
                fi
                ENABLE_MLDSA65="${ENABLE_MLDSA65:-n}"
                ENABLE_ANTISTEAL="${ENABLE_ANTISTEAL:-n}"
                NODE_PREFIX="${PREFIX:-VLESS-Vision-REALITY}"
                [ "$SUBMODE" = "1" ] && NODE_PREFIX="${PREFIX:-VLESS-XHTTP-REALITY}"
                CLIENT_COUNT=$(validate_client_count "${CLIENTS:-1}")
                CLIENT_REMARKS="${REMARKS:-}"
                ENABLE_RELAY="n"
            fi
            printf "  ${GREEN}[无交互模式]${R} MODE=1 SUBMODE=%s PORT=%s SNI=%s CLIENTS=%s\n" "$SUBMODE" "$LISTEN_PORT" "$REALITY_SNI" "$CLIENT_COUNT"
        else
        echo ""
        printf "  ${CYAN}─── 方案 1：纯原生 Xray-core 子模式 ───${R}\n"
        printf "  ${GREEN}[1]${R} ${WHITE}VLESS + XHTTP + REALITY${R} ${DIM}（RPRX 主推 H2/XMUX，适合新版 v2rayN/v2rayNG）${R}\n"
        printf "  ${GREEN}[2]${R} ${WHITE}VLESS + raw + REALITY + Vision${R} ${CYAN}（全客户端通吃，极低延迟）${R}\n"
        printf "  ${GREEN}[3]${R} ${WHITE}设为【海外住宅家宽落地机】${R} ${PINK}（高位端口 SS-2022，供前置机一键中转）${R}\n"
        printf "  ${GREEN}[4]${R} ${WHITE}VLESS Encryption（后量子加密隧道）${R} ${ORANGE}（适合专线/中转落地替代 SS-2022 · 公网过墙仍首选 REALITY）${R}\n"
        read -rp "$(printf "  ${YELLOW}请选择子模式 [1-4] (回车默认 1，输入 0/q/exit 退出): ${R}")" SUBMODE
        check_exit_input "$SUBMODE"
        SUBMODE="${SUBMODE:-1}"

        if [ "$SUBMODE" = "3" ]; then
            RAND_PORT=$(shuf -i 50001-60000 -n 1 2>/dev/null || echo 54321)
            read -rp "请输入家宽落地监听高位端口 (回车随机 ${RAND_PORT}，勿用 80/443): " LISTEN_PORT
            LISTEN_PORT=$(validate_port "${LISTEN_PORT:-$RAND_PORT}" "$RAND_PORT")
            read -rp "可选：输入允许连入的前置中转机公网 IP（直接回车跳过白名单，多个用逗号分隔）: " RES_WHITELIST_IP
        elif [ "$SUBMODE" = "4" ]; then
            read -rp "请输入 VLESS Encryption 监听端口 (回车默认 443，可自定义如 8443): " LISTEN_PORT
            LISTEN_PORT=$(validate_port "${LISTEN_PORT:-443}" 443)
            printf "\n  ${CYAN}─── 请选择 VLESS Encryption 认证方式（临时握手均已支持 ML-KEM-768 后量子）───${R}\n"
            printf "  ${GREEN}[1]${R} ${WHITE}X25519 认证 + ML-KEM-768 临时握手${R} ${CYAN}★ 推荐 · 短链接易扫码，兼容性最佳${R}\n"
            printf "  ${GREEN}[2]${R} ${WHITE}ML-KEM-768 全栈后量子认证 + 握手${R} ${DIM}（极客满配，链接约 1.7KB，建议复制导入）${R}\n"
            read -rp "$(printf "  ${YELLOW}请选择认证方式 [1-2] (回车默认 1): ${R}")" _VE_CHOICE
            if [ "${_VE_CHOICE:-1}" = "2" ]; then
                VLESS_ENC_AUTH="mlkem768"
            else
                VLESS_ENC_AUTH="x25519"
            fi
            prompt_multi_clients "VLESS-Encryption"
            prompt_relay_ss
        else
            read -rp "请输入 REALITY 监听端口 (回车默认 443，可自定义如 8443): " LISTEN_PORT
            check_exit_input "$LISTEN_PORT"
            LISTEN_PORT=$(validate_port "${LISTEN_PORT:-443}" 443)
            printf "\n  ${CYAN}─── 请选择 REALITY 目标域名 (SNI) ───${R}\n"
            printf "  ${GREEN}[1]${R} ${WHITE}按机房地区自动测速优选${R} ${ORANGE}★ 推荐：本土 5 站 + 全球兜底池 + 实时四重复检${R}\n"
            printf "  ${GREEN}[2]${R} ${WHITE}addons.mozilla.org${R}     ${DIM}（免测默认：Firefox 扩展商店 · 纯海外无国内 CDN）${R}\n"
            printf "  ${GREEN}[3]${R} ${WHITE}www.python.org${R}         ${DIM}（免测默认：Python 官网 · 非 CF 国内直连可达）${R}\n"
            printf "  ${GREEN}[4]${R} ${WHITE}手动输入自定义域名${R}\n"
            printf "  ${GREEN}[5]${R} ${WHITE}偷自己域名（Caddy 自动建站）${R} ${CYAN}★ 零 ASN 差异：需自有域名灰云解析本机 + 80 端口空闲${R}\n"
            read -rp "$(printf "  ${YELLOW}请选择 SNI 方式 [1-5] (回车默认 1): ${R}")" SNI_CHOICE
            SNI_CHOICE="${SNI_CHOICE:-1}"
            case "$SNI_CHOICE" in
                1)
                    if run_sni_speedtest_table; then
                        echo ""
                        read -rp "$(printf "  ${YELLOW}-> 请选择编号 [1-${#SNI_ARR[@]}] (回车默认 1): ${R}")" PICK_IDX
                        PICK_IDX="${PICK_IDX:-1}"
                        if [[ "$PICK_IDX" =~ ^[0-9]+$ ]] && [ "$PICK_IDX" -ge 1 ] && [ "$PICK_IDX" -le "${#SNI_ARR[@]}" ]; then
                            REALITY_SNI="${SNI_ARR[$((PICK_IDX - 1))]}"
                        else
                            REALITY_SNI="${SNI_ARR[0]}"
                        fi
                        printf "  ${ORANGE}-> 已选定目标 SNI: ${WHITE}%s${R}\n" "$REALITY_SNI"
                        verify_reality_sni "$REALITY_SNI" || true
                    else
                        echo "  [提示] 测速未命中或尚未安装 python3，自动回退 addons.mozilla.org"
                        REALITY_SNI="addons.mozilla.org"
                    fi
                    ;;
                2) REALITY_SNI="addons.mozilla.org" ;;
                3) REALITY_SNI="www.python.org" ;;
                4)
                    read -rp "请输入自定义 REALITY 域名: " SNI_CUSTOM
                    REALITY_SNI=$(clean_domain "${SNI_CUSTOM:-addons.mozilla.org}")
                    if [[ ! "$REALITY_SNI" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                        echo "  [提示] 域名格式异常，自动回退 addons.mozilla.org"
                        REALITY_SNI="addons.mozilla.org"
                    fi
                    verify_reality_sni "$REALITY_SNI" || true
                    ;;
                5)
                    read -rp "$(printf "  ${YELLOW}-> 请输入已灰云解析到本机的自有域名 (如 self.example.com): ${R}")" SNI_SELF
                    REALITY_SNI=$(clean_domain "${SNI_SELF:-}")
                    if [[ ! "$REALITY_SNI" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$ ]]; then
                        printf "  ${RED}[错误] 域名格式非法: %s${R}\n" "$REALITY_SNI"
                        exit 1
                    fi
                    if ! domain_resolves_to_ip "$REALITY_SNI" "$SERVER_IP"; then
                        printf "  ${ORANGE}-> [警告] %s 当前解析 IP 与本机 (%s) 不一致（请确认已关闭 CF 小黄云）！${R}\n" "$REALITY_SNI" "$SERVER_IP"
                        read -rp "$(printf "  ${YELLOW}是否仍要继续？[y/N]: ${R}")" _FORCE_SELF || _FORCE_SELF="n"
                        [[ "${_FORCE_SELF:-n}" =~ ^[Yy]$ ]] || exit 1
                    fi
                    REALITY_SELF_STEAL="1"
                    printf "  ${GREEN}-> 已启用 REALITY 偷自己模式: %s (Caddy 自动签证书回落 127.0.0.1:8443)${R}\n" "$REALITY_SNI"
                    ;;
                *) REALITY_SNI="addons.mozilla.org" ;;
            esac
            read -rp "是否开启 RPRX 最新抗量子 REALITY 签名 (mldsa65，需新版 v2rayN/v2rayNG)? [y/N]: " ENABLE_MLDSA65
            ENABLE_MLDSA65="${ENABLE_MLDSA65:-n}"
            read -rp "是否开启官方 REALITY 防偷回落结构 (dokodemo-door + 127.0.0.1 嗅探门卫，防被扫蹭证书)? [y/N]: " ENABLE_ANTISTEAL
            ENABLE_ANTISTEAL="${ENABLE_ANTISTEAL:-n}"
            _def_pre="VLESS-Vision-REALITY"
            [ "$SUBMODE" = "1" ] && _def_pre="VLESS-XHTTP-REALITY"
            prompt_multi_clients "$_def_pre"
            prompt_relay_ss
        fi
        fi
        ;;
    2)
        if [ "$AUTO_YES" = "1" ]; then
            LISTEN_PORT=$(validate_port "${PORT:-2053}" 2053)
            CF_DOMAIN=$(clean_domain "${CF_DOMAIN:-cf.example.com}")
            if [[ ! "$CF_DOMAIN" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                echo "[错误] Cloudflare 域名格式非法: ${CF_DOMAIN}" >&2
                exit 1
            fi
            CF_OPT_HOST="${CF_OPT_HOST:-www.visa.com.hk}"
            CF_ORIGIN_GUARD="${CF_ORIGIN_GUARD:-n}"
            CF_ECH_XMUX="${CF_ECH_XMUX:-n}"
            NODE_PREFIX="${PREFIX:-CF-VLESS-XHTTP-TLS}"
            CLIENT_COUNT=$(validate_client_count "${CLIENTS:-1}")
            CLIENT_REMARKS="${REMARKS:-}"
            ENABLE_RELAY="${ENABLE_RELAY:-n}"
        else
        read -rp "请输入 Cloudflare CDN 回源端口 (回车默认 2053，支持 443/2053/2083/2087/2096/8443): " LISTEN_PORT
        LISTEN_PORT=$(validate_port "${LISTEN_PORT:-2053}" 2053)
        case "$LISTEN_PORT" in
            443|2053|2083|2087|2096|8443) ;;
            *) echo "  [警告] 端口 ${LISTEN_PORT} 不在 Cloudflare 免费版 HTTPS 列表 (443/2053/2083/2087/2096/8443) 内，开启小黄云将无法回源！" ;;
        esac
        read -rp "请输入已绑定并开启小黄云的 CF 域名 (如 cf.example.com): " CF_IN
        CF_DOMAIN=$(clean_domain "${CF_IN:-cf.example.com}")
        if [[ ! "$CF_DOMAIN" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
            echo "[错误] Cloudflare 域名格式非法: ${CF_DOMAIN}"
            exit 1
        fi
        printf "\n  ${CYAN}─── 请选择主 Cloudflare 优选入口（部署后将自动附带 3 个不同 IP 段链接供本地测速切换） ───${R}\n"
        printf "  ${GREEN}[1]${R} ${WHITE}www.visa.com.hk${R}        ${CYAN}★ 推荐 · 104.18.* 企业级段（三网通用）${R}\n"
        printf "  ${GREEN}[2]${R} ${WHITE}www.udacity.com${R}        ${DIM}（172.64.* 独立企业段 · 跨段防 QOS）${R}\n"
        printf "  ${GREEN}[3]${R} ${WHITE}time.is${R}                ${DIM}（162.159.* 独立 CF 段 · 移动/联通友好）${R}\n"
        printf "  ${GREEN}[4]${R} ${WHITE}www.shopify.com${R}        ${DIM}（104.16.* / 23.227.* 独立商业段）${R}\n"
        printf "  ${GREEN}[5]${R} ${WHITE}www.visa.co.jp${R}         ${DIM}（104.18.10.* 日韩企业段）${R}\n"
        printf "  ${GREEN}[6]${R} ${WHITE}手动输入自定义优选域名 / 优选 IP${R} ${DIM}（支持填 CloudflareST 自测优选 IP）${R}\n"
        read -rp "$(printf "  ${YELLOW}请选择优选入口 [1-6] (回车默认 1): ${R}")" CF_OPT_PICK || CF_OPT_PICK="1"
        case "${CF_OPT_PICK:-1}" in
            1) CF_OPT_HOST="www.visa.com.hk" ;;
            2) CF_OPT_HOST="www.udacity.com" ;;
            3) CF_OPT_HOST="time.is" ;;
            4) CF_OPT_HOST="www.shopify.com" ;;
            5) CF_OPT_HOST="www.visa.co.jp" ;;
            6)
                read -rp "$(printf "  ${YELLOW}-> 请输入自定义 CF 优选域名或 IP: ${R}")" CF_OPT_IN || CF_OPT_IN=""
                CF_OPT_IN=$(printf "%s" "$CF_OPT_IN" | sed -E 's#^https?://##; s#/.*$##' | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')
                _cf_raw="${CF_OPT_IN#[}"
                _cf_raw="${_cf_raw%]}"
                if [ -n "$_cf_raw" ] && [[ "$_cf_raw" =~ ^[a-z0-9.:-]+$ ]]; then
                    if [[ "$_cf_raw" == *:* ]]; then
                        CF_OPT_HOST="[${_cf_raw}]"
                    else
                        CF_OPT_HOST="$_cf_raw"
                    fi
                else
                    printf "  ${ORANGE}-> [提示] 输入格式无效，已回退默认优选入口 www.visa.com.hk${R}\n"
                    CF_OPT_HOST="www.visa.com.hk"
                fi
                ;;
            *) CF_OPT_HOST="www.visa.com.hk" ;;
        esac
        printf "  ${GREEN}-> 已选定 CF 优选入口:${R} ${WHITE}%s${R} ${DIM}(Host/SNI 保持 %s 不变)${R}\n" "$CF_OPT_HOST" "$CF_DOMAIN"
        read -rp "$(printf "  ${YELLOW}是否给回源端口 %s 开启 Cloudflare 官方 IP 白名单防扫 (nftables 拒绝非 CF 直连扫描)？[y/N]: ${R}")" CF_ORIGIN_GUARD
        CF_ORIGIN_GUARD="${CF_ORIGIN_GUARD:-n}"
        printf "  ${DIM}[提示] ECH+XMUX 单连接极限隐身需最新版 Xray v26+ 客户端(v2rayN/v2rayNG)，老版小火箭/旧客户端不支持会连不上，且单连接多线程测速略降；小白请直接回车跳过。${R}\n"
        read -rp "$(printf "  ${YELLOW}是否开启 ECH + XMUX 单连接极限隐身 (maxConnections=1)？[y/N]: ${R}")" CF_ECH_XMUX
        CF_ECH_XMUX="${CF_ECH_XMUX:-n}"
        prompt_multi_clients "CF-VLESS-XHTTP-TLS"
        prompt_relay_ss
        fi
        ;;
    3)
        echo "  -> 将仅执行系统底层高并发内核调优 + 默认封禁出站 TCP 25（不安装 Xray）"
        ;;
    4|links)
        echo ""
        command -v python3 >/dev/null 2>&1 || { echo "  [提示] 当前系统缺少 python3，请先执行 apt-get update && apt-get install -y python3"; exit 1; }
        echo "=================================================================="
        echo "  本机纯原生 Xray-core 节点链接导出（纯只读）"
        echo "=================================================================="
        if [ -z "${SERVER_IPV6:-}" ]; then
            SERVER_IPV6=$(curl -6fsSm 3 https://api6.ipify.org 2>/dev/null || curl -6fsSm 3 https://ipv6.icanhazip.com 2>/dev/null || true)
        fi
        SERVER_IPV6=$(printf "%s" "$SERVER_IPV6" | tr -d '[:space:]')
        if [[ ! "$SERVER_IPV6" =~ ^[0-9a-fA-F:]+$ ]] || [[ "$SERVER_IPV6" != *:* ]]; then
            SERVER_IPV6=""
        fi
        EXPORT_V6="${EXPORT_V6:-n}"
        if [ -n "$SERVER_IPV6" ] && [[ "$SERVER_IP" != *:* ]]; then
            if [ -t 0 ] && [ "${AUTO_YES:-0}" != "1" ]; then
                printf "  ${CYAN}检测到本机为 IPv4 + IPv6 双栈环境${R} (IPv4: ${SERVER_IP} | IPv6: ${SERVER_IPV6})\n"
                printf "  ${YELLOW}[风险提示]${R} 多数机房 IPv6 段较脏且易绕路；使用 Claude / OpenAI 等 AI 时，\n"
                printf "             若客户端未做好分流或未关本地 v6，极易暴露真实/机房 v6 触发风控封号。\n"
                printf "             （本脚本服务端出站已锁死 IPv4，v6 仅建议作为 v4 被墙或校园网时的备用入口）\n"
                printf "  ${GREEN}[1]${R} 仅导出 IPv4 节点（推荐默认 · 最稳防 AI 暴露）\n"
                printf "  ${YELLOW}[2]${R} 双栈同端口导出（同时输出 IPv4 + IPv6 备用入口链接与 Clash YAML）\n"
                read -rp "$(printf "  ${YELLOW}请选择导出方式 [1-2] (回车默认 1): ${R}")" _exp_v6_choice || _exp_v6_choice="1"
                [ "${_exp_v6_choice:-1}" = "2" ] && EXPORT_V6="y"
                echo ""
            fi
        fi
        NODE_HOST="${NODE_HOST:-}" SERVER_IP="$SERVER_IP" SERVER_IPV6="$SERVER_IPV6" EXPORT_V6="$EXPORT_V6" XRAY_CFG="$XRAY_CFG" XRAY_BIN="$XRAY_BIN" python3 - << 'EXPPY'
import os, json, base64, urllib.parse, subprocess, shutil
os.umask(0o077)

def print_qr(url):
    if shutil.which("qrencode") and url:
        if len(url) > 512:
            print("    [提示] 当前链接较长（ML-KEM-768 全栈后量子密钥），已跳过终端二维码，请直接复制上方链接或 Clash YAML。")
            return
        try:
            subprocess.run(["qrencode", "-t", "ANSIUTF8", "-m", "1", url], check=False)
        except Exception:
            pass

cfg_path = os.environ["XRAY_CFG"]
xray_bin = os.environ.get("XRAY_BIN", "/usr/local/bin/xray")
node_host = os.environ.get("NODE_HOST", "").strip()
ip = node_host if node_host else os.environ["SERVER_IP"]
server_ipv6 = os.environ.get("SERVER_IPV6", "").strip()
export_v6 = (os.environ.get("EXPORT_V6", "n").lower() in ("y", "1", "yes", "true") and bool(server_ipv6) and ":" not in ip)
uri_ip = f"[{ip}]" if ":" in ip and not ip.startswith("[") else ip
sub_links = []
if not os.path.exists(cfg_path):
    print(f"  未找到 {cfg_path}")
    raise SystemExit(0)
cfg = json.load(open(cfg_path, encoding="utf-8"))
meta_path = "/usr/local/etc/xray/.client_meta.json"
meta = json.load(open(meta_path, encoding="utf-8")) if os.path.exists(meta_path) else {}
found = 0
for inb in cfg.get("inbounds", []):
    proto = inb.get("protocol", "")
    if proto == "dokodemo-door":
        continue
    tag = inb.get("tag", f"in-{inb.get('port')}")
    m_tag = meta.get(tag, {})
    port = m_tag.get("public_port") or inb.get("port")
    s = inb.get("settings", {})
    st = inb.get("streamSettings", {})
    net = st.get("network", "tcp")
    sec = st.get("security", "none")
    if proto == "vless":
        url_net = "tcp" if net in ("raw", "tcp") else net
        dec_val = s.get("decryption", "none")
        missing_vless_enc = False
        if dec_val != "none":
            vless_enc = m_tag.get("vless_enc", "").strip()
            if vless_enc:
                enc_param = urllib.parse.quote(vless_enc, safe=".")
            else:
                enc_param = "<缺失.client_meta.json客户端加密公钥>"
                missing_vless_enc = True
        else:
            vless_enc = ""
            enc_param = "none"
        for cl in s.get("clients", []):
            uid = cl.get("id", "")
            flow = cl.get("flow", "")
            cl_label = cl.get("email") or tag
            conn_host = uri_ip
            q = [f"type={url_net}", f"encryption={enc_param}", f"security={sec}"]
            clash_line = ""
            loon_line = ""
            j_nm = json.dumps(cl_label, ensure_ascii=False)
            j_nm_v6 = json.dumps(f"{cl_label}-v6备用入口", ensure_ascii=False)
            if sec == "none" and vless_enc and url_net == "tcp":
                clash_line = f'- {{name: {j_nm}, type: vless, server: "{ip}", port: {port}, uuid: "{uid}", udp: true, tls: false, encryption: {json.dumps(vless_enc, ensure_ascii=False)}}}'
            elif sec == "reality":
                rs = st.get("realitySettings", {})
                sni = (rs.get("serverNames") or [""])[0]
                sid = (rs.get("shortIds") or [""])[0]
                m = m_tag
                pbk = m.get("pbk", "")
                if not pbk and rs.get("privateKey") and os.path.exists(xray_bin):
                    try:
                        out = subprocess.check_output([xray_bin, "x25519", "-i", rs["privateKey"]], text=True)
                        for ln in out.splitlines():
                            if "Public" in ln or "Password" in ln:
                                pbk = ln.split(":", 1)[1].strip()
                                break
                    except Exception:
                        pass
                pbk = pbk or "<请查看部署输出公钥>"
                pqv = m.get("pqv", "")
                if not pqv and rs.get("mldsa65Seed") and os.path.exists(xray_bin):
                    try:
                        out = subprocess.check_output([xray_bin, "mldsa65", "-i", rs["mldsa65Seed"]], text=True)
                        for ln in out.splitlines():
                            if "Verify" in ln:
                                pqv = ln.split(":", 1)[1].strip()
                                break
                    except Exception:
                        pass
                q += [f"pbk={pbk}", "fp=chrome", f"sni={sni}", f"sid={sid}", "spx=%2F"]
                if pqv:
                    q.append(f"pqv={urllib.parse.quote(pqv, safe='')}")
                if url_net == "tcp":
                    fl_part = f", flow: {flow}" if flow else ""
                    clash_line = f'- {{name: {j_nm}, type: vless, server: "{ip}", port: {port}, uuid: "{uid}", udp: true, tls: true{fl_part}, servername: "{sni}", reality-opts: {{public-key: "{pbk}", short-id: "{sid}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}'
                    loon_nm = cl_label.replace("=", "-").replace(",", "-")
                    fl_l = f", flow={flow}" if flow else ""
                    loon_line = f'{loon_nm} = VLESS, {ip}, {port}, "{uid}", transport=tcp{fl_l}, public-key="{pbk}", short-id={sid}, over-tls=true, sni={sni}, tls-profile=chrome147, udp=true'
                elif net == "xhttp":
                    xh_c = st.get("xhttpSettings", {})
                    xh_p = json.dumps(xh_c.get("path", "/vless-xhttp"), ensure_ascii=False)
                    xh_m = json.dumps(xh_c.get("mode", "auto"), ensure_ascii=False)
                    clash_line = f'- {{name: {j_nm}, type: vless, server: "{ip}", port: {port}, uuid: "{uid}", udp: true, tls: true, network: xhttp, xhttp-opts: {{path: {xh_p}, mode: {xh_m}}}, servername: "{sni}", reality-opts: {{public-key: "{pbk}", short-id: "{sid}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}'
            elif sec == "tls":
                host = st.get("tlsSettings", {}).get("serverName") or m_tag.get("host", "cf.example.com")
                conn_host = host
                q += [f"sni={host}", f"host={host}", "alpn=h2", "fp=chrome"]
            if net == "xhttp":
                xh = st.get("xhttpSettings", {})
                q += [f"path={urllib.parse.quote(xh.get('path', '/vless-xhttp'), safe='')}", f"mode={xh.get('mode', 'auto')}"]
            if flow:
                q.append(f"flow={flow}")
            link = f"vless://{uid}@{conn_host}:{port}?{'&'.join(q)}#{urllib.parse.quote(cl_label)}"
            if not missing_vless_enc:
                sub_links.append(link)
            print(f"  [{cl_label}] {link}")
            if missing_vless_enc:
                print("    [警告] 缺失 /usr/local/etc/xray/.client_meta.json 中的客户端加密公钥 (vless_enc)，请将占位符替换为首次部署保存的密钥。")
            if clash_line:
                print(f"    [Clash/Mihomo] {clash_line}")
            if loon_line:
                print(f"    [Loon] {loon_line}")
            if not missing_vless_enc:
                print_qr(link)
            if export_v6 and (sec == "reality" or (sec == "none" and vless_enc)):
                link_v6 = link.replace(f"@{uri_ip}:{port}?", f"@[{server_ipv6}]:{port}?", 1) + "-v6%E5%A4%87%E7%94%A8%E5%85%A5%E5%8F%A3"
                print(f"  [{cl_label}-v6备用入口] {link_v6}")
                if clash_line:
                    clash_v6 = clash_line.replace(f"name: {j_nm}", f"name: {j_nm_v6}", 1).replace(f'server: "{ip}"', f'server: "{server_ipv6}"', 1)
                    print(f"    [Clash/Mihomo] {clash_v6}")
                if loon_line:
                    loon_v6 = loon_line.replace(f"{loon_nm} = VLESS, {ip},", f"{loon_nm}-v6备用入口 = VLESS, {server_ipv6},", 1)
                    print(f"    [Loon] {loon_v6}")
            if sec == "tls" and net == "xhttp":
                opt_link = link.replace(f"@{conn_host}:{port}?", f"@www.visa.com.hk:{port}?", 1) + "-CF%E4%BC%98%E9%80%89"
                print(f"  [{cl_label}-CF优选] {opt_link}")
            found += 1
    elif proto == "shadowsocks":
        method = s.get("method", "2022-blake3-aes-256-gcm")
        pwd = s.get("password", "")
        cred = base64.urlsafe_b64encode(f"{method}:{pwd}".encode()).decode().rstrip("=")
        link = f"ss://{cred}@{uri_ip}:{port}#{urllib.parse.quote(tag)}"
        sub_links.append(link)
        print(f"  [{tag}] {link}")
        print(f'    [Clash/Mihomo] - {{name: {json.dumps(tag, ensure_ascii=False)}, type: ss, server: "{ip}", port: {port}, cipher: "{method}", password: {json.dumps(pwd, ensure_ascii=False)}, udp: true}}')
        print(f"    (家宽中转参数: IP={ip} | PORT={port} | PASS={pwd})")
        found += 1
sub_path = "/root/cateacc_sub.txt"
if not found:
    print("  (当前未检测到业务入站)")
    try:
        if os.path.exists(sub_path):
            os.remove(sub_path)
    except Exception:
        pass
elif sub_links:
    try:
        b64_sub = base64.b64encode("\n".join(sub_links).encode("utf-8")).decode("ascii")
        with open(sub_path, "w", encoding="utf-8") as sf:
            sf.write(b64_sub + "\n")
        os.chmod(sub_path, 0o600)
        print(f"\n  [本地聚合订阅已生成] {sub_path} (Base64 共 {len(sub_links)} 条；可反代托管，或传 NODE_HOST=你的域名 替换节点 IP)")
    except Exception:
        pass
print("==================================================================")
EXPPY
        exit 0
        ;;
    5)
        echo ""
        command -v python3 >/dev/null 2>&1 || { echo "  [提示] 当前系统缺少 python3，请先执行 apt-get update && apt-get install -y python3"; exit 1; }
        echo "=================================================================="
        echo "  本机家宽 / 商宽 / 机房 IP 与环境快检（纯只读，不碰流媒体）"
        echo "=================================================================="
        SERVER_IP="$SERVER_IP" python3 - << 'ISPPY'
import os, re, json, socket, subprocess, urllib.request
ip = os.environ.get("SERVER_IP", "").strip()
if not ip or ip in ("未知", "YOUR_SERVER_IP"):
    for u in ("https://api.ipify.org", "https://ifconfig.me/ip"):
        try:
            ip = urllib.request.urlopen(u, timeout=4).read().decode().strip()
            if ip: break
        except Exception:
            pass
print(f"  公网 IPv4:   {ip or '获取失败'}")
ptr = "NONE"
if ip:
    try: ptr = socket.gethostbyaddr(ip)[0]
    except Exception: ptr = "NONE"
ptr_low = ptr.lower()
ptr_is_biz = any(k in ptr_low for k in (".biz.", "business", ".corp.", "-static-", "static."))
ptr_is_res = any(k in ptr_low for k in (".res.", "home", "dyn", "dhcp", "pool", "lightspeed", "fios", "cpe.", "cpe-", "hsd1", "cable"))
ptr_tag = "无反解（需结合下方属性判断）" if ptr == "NONE" else ("预警：疑似商宽前缀" if ptr_is_biz else ("住宅宽带特征" if ptr_is_res else "常规反解"))
print(f"  rDNS / PTR:  {ptr}  [{ptr_tag}]")
asn_str = org_str = isp_str = loc = ""
is_dc = is_proxy = is_mobile = None
try:
    req = urllib.request.Request(f"http://ip-api.com/json/{ip}?fields=status,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile", headers={"User-Agent": "CatEacc-ISP-Check/1.0"})
    d = json.loads(urllib.request.urlopen(req, timeout=6).read().decode())
    if d.get("status") == "success":
        asn_str, isp_str, org_str = d.get("as") or "", d.get("isp") or "", d.get("org") or ""
        loc = f"{d.get('countryCode', '')} / {d.get('regionName', '')} / {d.get('city', '')}".strip(" /")
        is_dc, is_proxy, is_mobile = bool(d.get("hosting")), bool(d.get("proxy")), bool(d.get("mobile"))
except Exception:
    pass
if not asn_str and ip:
    try:
        d = json.loads(urllib.request.urlopen(f"https://ipinfo.io/{ip}/json", timeout=5).read().decode())
        asn_str = d.get("org", "")
        loc = loc or f"{d.get('country', '')} / {d.get('region', '')} / {d.get('city', '')}".strip(" /")
    except Exception:
        pass
print(f"  归属地区:    {loc or '未知'}")
print(f"  ASN / 组织:  {asn_str or org_str or '未知'}")
if is_dc is not None:
    print(f"  属性标记:    hosting(机房)={is_dc} | proxy(代理)={is_proxy} | mobile(蜂窝)={is_mobile}")
rdap_net = rdap_range = rdap_org = rdap_cc = rdap_type = rdap_reg = rdap_upd = rdap_rir = ""
if ip:
    try:
        req = urllib.request.Request(f"https://rdap.org/ip/{ip}", headers={"User-Agent": "CatEacc-ISP-Check/1.0", "Accept": "application/rdap+json"})
        rd = json.loads(urllib.request.urlopen(req, timeout=6).read().decode())
        rdap_net = rd.get("name") or ""
        rdap_cc = rd.get("country") or ""
        rdap_type = rd.get("type") or ""
        rdap_rir = rd.get("port43") or ""
        if rd.get("startAddress") and rd.get("endAddress"):
            rdap_range = f"{rd['startAddress']} - {rd['endAddress']}"
        for ev in (rd.get("events") or []):
            act = (ev.get("eventAction") or "").lower()
            dt = str(ev.get("eventDate") or "")[:10]
            if act == "registration" and dt and not rdap_reg: rdap_reg = dt
            elif act == "last changed" and dt and not rdap_upd: rdap_upd = dt
        for ent in (rd.get("entities") or []):
            vc = ent.get("vcardArray")
            if isinstance(vc, list) and len(vc) > 1:
                for it in vc[1]:
                    if isinstance(it, list) and len(it) >= 4 and it[0] == "fn":
                        rdap_org = str(it[3]); break
            if rdap_org: break
    except Exception:
        pass
    if rdap_rir and (not rdap_type or not rdap_org or not rdap_reg):
        try:
            with socket.create_connection((rdap_rir, 43), timeout=3.5) as ws:
                ws.sendall((f"n + {ip}\r\n" if "arin" in rdap_rir.lower() else f"{ip}\r\n").encode())
                chunks = []
                while True:
                    b = ws.recv(4096)
                    if not b: break
                    chunks.append(b)
                    if sum(len(x) for x in chunks) > 32768: break
                for wln in b"".join(chunks).decode("utf-8", errors="ignore").splitlines():
                    if ":" not in wln or wln.startswith(("#", "%")): continue
                    wk, wv = [x.strip() for x in wln.split(":", 1)]
                    wkl = wk.lower()
                    if not rdap_org and wkl in ("orgname", "org-name", "descr", "owner"): rdap_org = wv
                    elif not rdap_type and wkl in ("nettype", "status"): rdap_type = wv
                    elif not rdap_cc and wkl == "country": rdap_cc = wv
                    elif not rdap_reg and wkl in ("regdate", "created"): rdap_reg = wv[:10]
                    elif not rdap_upd and wkl in ("updated", "last-modified"): rdap_upd = wv[:10]
        except Exception:
            pass
print(f"  RDAP 归属:   NetName={rdap_net or '查询超时'} | 组织={rdap_org or '-'} | 段={rdap_range or '-'}")
print(f"  WHOIS 详情:  国家={rdap_cc or '-'} | 类型={rdap_type or '-'} | 注册={rdap_reg or '-'} | 更新={rdap_upd or '-'} | 注册局={rdap_rir or '-'}")
virt = "unknown"
try: virt = subprocess.check_output(["systemd-detect-virt"], text=True, stderr=subprocess.DEVNULL).strip() or "none"
except Exception: pass
hv_b = False
try: hv_b = "hv_balloon" in open("/proc/modules", encoding="utf-8", errors="ignore").read()
except Exception: pass
print(f"  虚拟化环境:  {virt}" + (f" (Hyper-V，hv_balloon={'已加载/建议屏蔽' if hv_b else '未加载'})" if virt == "microsoft" else ""))
smtp_stat = "已封禁/不可达（安全）"
try:
    with socket.create_connection(("gmail-smtp-in.l.google.com", 25), timeout=2.5):
        smtp_stat = "可连出（未封禁，建议封禁出站 TCP 25）"
except Exception:
    pass
print(f"  出站 TCP 25: {smtp_stat}")
print("------------------------------------------------------------------")
comb_org = f"{asn_str} {isp_str} {org_str} {rdap_net} {rdap_org}".lower()
is_gfiber = "google fiber" in comb_org or "as16591" in comb_org
dc_sub_kw = ("cogent", "psinet", "hosting", "datacenter", "data center", "digitalocean", "amazon", "google cloud", "google llc", "oracle", "hetzner", "vultr", "linode", "akamai", "choopa", "colocrossing", "multacom", "zenlayer", "dmit")
dc_word_kw = {"cloud", "server", "vps", "aws", "ovh", "gcp"}
org_words = set(re.findall(r"[a-z0-9]+", comb_org))
looks_dc = (not is_gfiber) and (any(k in comb_org for k in dc_sub_kw) or bool(org_words & dc_word_kw))
asn_toks = {w for w in re.findall(r"[a-z0-9]+", asn_str.lower()) if len(w) >= 4 and not re.match(r"^as\d+$", w)}
is_mismatch = bool(asn_toks and rdap_org and not any(t in f"{rdap_net} {rdap_org}".lower() for t in asn_toks))
if is_dc is True or looks_dc:
    v = "[机房商业 VPS / 骨干网段] 建议作为前置迎宾/中转机（443 REALITY / CF CDN）"
elif is_dc is False and ptr_is_biz:
    v = "[运营商商宽段] 注意：PTR 含商宽特征（.biz / business / static），非纯住宅池"
elif is_dc is False and not is_proxy and ptr_is_res and not is_mismatch:
    v = "[原生住宅家宽] 建议作为后端纯净落地机（方案 1 -> 子模式 3 高位 SS-2022 + 白名单）"
elif is_mismatch:
    v = "[疑似广播 IP / 非原生池] 广播 ASN 与 RDAP 原始注册商不一致且无住宅 PTR"
else:
    v = "[疑似住宅/混合类型] 请结合 RDAP 与 IPinfo 双字段复核"
print(f"  综合建议:    {v}")
print("==================================================================")
ISPPY
        exit 0
        ;;
    6|sni)
        readonly_sni_menu "$SNI_QUERY_ARG"
        ;;
    *)
        echo "[错误] 无效编号: ${MODE}，仅支持 1 / 2 / 3 / 4 / 5 / 6"
        exit 1
        ;;
esac

# ------------------------------------------------------------------------------
# 阶段一：系统底层优化、1GB Swap、日志收敛、Fail2ban、高并发内核栈与默认封出站 TCP 25
# ------------------------------------------------------------------------------
echo "[1/4] 更新依赖并配置原子钟 / 1GB Swap / 日志收敛 / 默认封禁出站 TCP 25 / Fail2ban..."
if [ "$IS_ALPINE" = "1" ] || { ! command -v apt-get >/dev/null 2>&1 && command -v apk >/dev/null 2>&1; }; then
    apk update >/dev/null 2>&1 || true
    apk add --no-cache bash curl wget unzip chrony nftables python3 openssl iproute2 coreutils libqrencode-tools fail2ban >/dev/null 2>&1 || \
      apk add --no-cache bash curl wget unzip chrony nftables python3 openssl iproute2 coreutils || true
    svc_enable_now chronyd
    chronyc makestep >/dev/null 2>&1 || true
else
    export DEBIAN_FRONTEND=noninteractive
    apt-get -o DPkg::Lock::Timeout=60 update -y && (apt-get -o DPkg::Lock::Timeout=60 install -y curl wget unzip chrony nftables fail2ban python3 python3-systemd openssl qrencode || \
      apt-get -o DPkg::Lock::Timeout=60 install -y curl wget unzip chrony nftables fail2ban python3 openssl)
    svc_enable_now chrony
    chronyc makestep >/dev/null 2>&1 || true
    timedatectl set-timezone Asia/Shanghai 2>/dev/null || true
fi

DISK_AVAIL_MB=$(df -Pm / 2>/dev/null | awk 'NR==2 {print $4}' || echo 0)
if [ ! -f /swapfile ]; then
    if [ "${DISK_AVAIL_MB:-0}" -lt 1500 ]; then
        echo "  [提示] 根目录剩余磁盘空间仅 ${DISK_AVAIL_MB:-0}MB (< 1500MB)，已自动跳过 1GB Swap 创建以防撑爆极小盘。"
    elif fallocate -l 1G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none; then
        chmod 600 /swapfile
        mkswap /swapfile >/dev/null 2>&1 || true
        if ! swapon /swapfile 2>/dev/null; then
            rm -f /swapfile
            dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none 2>/dev/null || true
            chmod 600 /swapfile
            mkswap /swapfile >/dev/null 2>&1 || true
            swapon /swapfile 2>/dev/null || rm -f /swapfile
        fi
    fi
fi
if grep -q "^/swapfile " /proc/swaps 2>/dev/null; then
    awk '!/^[[:space:]]*#/ && $1=="/swapfile"{found=1} END{exit !found}' /etc/fstab 2>/dev/null || echo "/swapfile none swap sw,nofail 0 0" >> /etc/fstab
fi

if [ "$IS_SYSTEMD" = "1" ]; then
    mkdir -p /etc/systemd/journald.conf.d
    cat << 'EOF' > /etc/systemd/journald.conf.d/99-vps-limit.conf
[Journal]
SystemMaxUse=50M
SystemMaxFileSize=10M
RuntimeMaxUse=20M
MaxRetentionSec=7day
ForwardToSyslog=no
EOF
    systemctl restart systemd-journald 2>/dev/null || true
    journalctl --rotate 2>/dev/null || true
    journalctl --vacuum-size=40M >/dev/null 2>&1 || true
    systemctl disable --now apt-daily.timer apt-daily-upgrade.timer unattended-upgrades.service 2>/dev/null || true
fi

if [ -f /etc/gai.conf ]; then
    safe_sed_i '/^precedence ::ffff:0:0\/96\s\+100/d' /etc/gai.conf
    echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf 2>/dev/null || true
fi

if command -v fail2ban-server >/dev/null 2>&1; then
    mkdir -p /run/sshd /etc/fail2ban
    SSH_PORTS=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2}' | paste -sd, - )
    SSH_PORTS="${SSH_PORTS:-22}"
    F2B_IGNOREIP="127.0.0.1/8 ::1"
    ADMIN_SSH_IP=$(printf "%s" "${SSH_CLIENT:-${SSH_CONNECTION:-}}" | awk '{print $1}')
    if printf "%s" "$ADMIN_SSH_IP" | grep -Eq '^[0-9a-fA-F:.]+$'; then
        F2B_IGNOREIP="${F2B_IGNOREIP} ${ADMIN_SSH_IP}"
    fi
    F2B_BACKEND="auto"
    F2B_LOGPATH=""
    if [ "$IS_SYSTEMD" = "1" ]; then
        F2B_BACKEND="systemd"
    elif [ -f /var/log/messages ] && [ ! -f /var/log/auth.log ]; then
        F2B_LOGPATH="logpath = /var/log/messages"
    fi
    mkdir -p /etc/fail2ban/jail.d
    cat << EOF > /etc/fail2ban/jail.d/99-vps-ssh.local
[sshd]
enabled = true
ignoreip = $F2B_IGNOREIP
bantime = 3600
bantime.increment = true
bantime.factor = 2
bantime.maxtime = 2592000
findtime = 600
maxretry = 5
backend = $F2B_BACKEND
port = $SSH_PORTS
mode = normal
$F2B_LOGPATH
EOF
    svc_enable_now fail2ban
    svc_restart fail2ban >/dev/null 2>&1 || true
    [ -n "$ADMIN_SSH_IP" ] && fail2ban-client set sshd unbanip "$ADMIN_SSH_IP" >/dev/null 2>&1 || true
fi

SMTP_GUARD_OK=0
CONFUSED_TCP_GUARD_OK=0
if command -v nft >/dev/null 2>&1; then
    mkdir -p /etc/nftables.d
    cat << 'EOF' > /etc/nftables.d/smtp-guard.nft
table inet smtp_guard
delete table inet smtp_guard
table inet smtp_guard {
    chain output {
        type filter hook output priority filter; policy accept;
        tcp dport 25 reject with tcp reset
    }
}
EOF
    NFT_BIN="$(command -v nft)"
    if "$NFT_BIN" -f /etc/nftables.d/smtp-guard.nft 2>/dev/null; then
        SMTP_GUARD_OK=1
        if [ "$IS_SYSTEMD" = "1" ]; then
            cat << EOF > /etc/systemd/system/smtp-guard.service
[Unit]
Description=Block Outbound TCP 25 (SMTP Anti-Spam)
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=${NFT_BIN} -f /etc/nftables.d/smtp-guard.nft
ExecStop=${NFT_BIN} delete table inet smtp_guard

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload && systemctl enable --now smtp-guard.service >/dev/null 2>&1 || true
        elif [ -d /etc/init.d ]; then
            cat << EOF > /etc/init.d/smtp-guard
#!/sbin/openrc-run
description="Block Outbound TCP 25 (SMTP Anti-Spam)"
depend() { need net; }
start() { ${NFT_BIN} -f /etc/nftables.d/smtp-guard.nft; }
stop() { ${NFT_BIN} delete table inet smtp_guard 2>/dev/null || true; }
EOF
            chmod +x /etc/init.d/smtp-guard
            svc_enable_now smtp-guard
        fi
    else
        echo "  [警告] nftables 加载 smtp-guard 失败，尝试回退 iptables 封禁出站 TCP 25..." >&2
    fi

    # CVE-2026-157840 (ConfusedTCP): 零重启独立 nftables 表拦截伪造 127.0.0.6 的外部 ICMPv4 报文
    _ctcp_need=$(awk -v v="$(uname -r 2>/dev/null || echo 0.0)" 'BEGIN{split(v,a,"[^0-9]+"); maj=a[1]+0; min=a[2]+0; print (maj<7 || (maj==7 && min<4)) ? 1 : 0}')
    if [ "$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null || echo 0)" = "1" ] || [ "${_ctcp_need:-1}" = "0" ]; then
        CONFUSED_TCP_GUARD_OK=2
    else
        cat << 'EOF' > /etc/nftables.d/confused-tcp-guard.nft
table ip confused_tcp_guard
delete table ip confused_tcp_guard
table ip confused_tcp_guard {
    chain input {
        type filter hook input priority -10; policy accept;
        iifname != "lo" icmp type destination-unreachable @th,160,32 0x7f000006 counter drop
    }
}
EOF
        if "$NFT_BIN" -f /etc/nftables.d/confused-tcp-guard.nft 2>/dev/null; then
            CONFUSED_TCP_GUARD_OK=1
            if [ "$IS_SYSTEMD" = "1" ]; then
                cat << EOF > /etc/systemd/system/confused-tcp-guard.service
[Unit]
Description=CVE-2026-157840 ConfusedTCP nftables Guard
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=${NFT_BIN} -f /etc/nftables.d/confused-tcp-guard.nft
ExecStop=${NFT_BIN} delete table ip confused_tcp_guard

[Install]
WantedBy=multi-user.target
EOF
                systemctl daemon-reload && systemctl enable --now confused-tcp-guard.service >/dev/null 2>&1 || true
            else
                mkdir -p /etc/local.d
                cat << EOF > /etc/local.d/confused-tcp-guard.start
#!/bin/sh
${NFT_BIN} -f /etc/nftables.d/confused-tcp-guard.nft >/dev/null 2>&1 || true
EOF
                chmod +x /etc/local.d/confused-tcp-guard.start
                command -v rc-update >/dev/null 2>&1 && rc-update add local default >/dev/null 2>&1 || true
            fi
        fi
    fi
fi
if [ "$SMTP_GUARD_OK" = "0" ] && command -v iptables >/dev/null 2>&1; then
    if (iptables -C OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || iptables -A OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null); then
        SMTP_GUARD_OK=2
    fi
    ip6tables -C OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || ip6tables -A OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || true
    if [ "$SMTP_GUARD_OK" = "2" ]; then
        if command -v netfilter-persistent >/dev/null 2>&1 && netfilter-persistent save >/dev/null 2>&1; then
            :
        elif [ "$IS_SYSTEMD" = "1" ]; then
            IPT_BIN=$(command -v iptables)
            IP6T_BIN=$(command -v ip6tables || true)
            cat << EOF > /etc/systemd/system/smtp-guard-iptables.service
[Unit]
Description=Block Outbound TCP 25 via iptables (SMTP Anti-Spam Fallback)
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c '${IPT_BIN} -C OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || ${IPT_BIN} -A OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset; [ -n "${IP6T_BIN}" ] && (${IP6T_BIN} -C OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || ${IP6T_BIN} -A OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || true) || true'

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload && systemctl enable --now smtp-guard-iptables.service >/dev/null 2>&1 || true
        else
            IPT_BIN=$(command -v iptables)
            IP6T_BIN=$(command -v ip6tables || true)
            mkdir -p /etc/local.d
            cat << EOF > /etc/local.d/smtp-guard.start
#!/bin/sh
${IPT_BIN} -C OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || ${IPT_BIN} -A OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || true
if [ -n "${IP6T_BIN}" ]; then
    ${IP6T_BIN} -C OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || ${IP6T_BIN} -A OUTPUT -p tcp --dport 25 -j REJECT --reject-with tcp-reset 2>/dev/null || true
fi
EOF
            chmod +x /etc/local.d/smtp-guard.start
            command -v rc-update >/dev/null 2>&1 && rc-update add local default >/dev/null 2>&1 || true
        fi
    fi
fi

if [ "$MODE" = "2" ] && [[ "${CF_ORIGIN_GUARD:-n}" =~ ^[Yy]$ ]]; then
    if ! command -v nft >/dev/null 2>&1; then
        echo "  [错误] 已启用 Cloudflare 回源白名单但系统未安装 nftables，已中止以防无白名单暴露回源端口！" >&2
        exit 1
    fi
    if get_ssh_ports | grep -qx "$LISTEN_PORT"; then
        echo "  [错误] Cloudflare 回源端口 ${LISTEN_PORT} 与当前 SSH 管理端口冲突，已中止加载白名单以防 SSH 失联！请更换回源端口。" >&2
        exit 1
    fi
    _cf_v4=$(curl -fsSm 8 https://www.cloudflare.com/ips-v4 2>/dev/null | grep -E '^[0-9./]+$' || true)
    _cf_v6=$(curl -fsSm 8 https://www.cloudflare.com/ips-v6 2>/dev/null | grep -E '^[0-9a-fA-F:/]+$' || true)
    _cf_v4_cnt=$(printf '%s\n' "$_cf_v4" | grep -c '/' || true)
    if [ "${_cf_v4_cnt:-0}" -ge 10 ]; then
        _cf_v4_csv=$(printf '%s\n' "$_cf_v4" | paste -sd ',' -)
        _cf_v6_csv=$(printf '%s\n' "$_cf_v6" | paste -sd ',' -)
        mkdir -p /etc/nftables.d
        CF_TBL="cf_origin_guard_${LISTEN_PORT}"
        CF_NFT="/etc/nftables.d/cf-origin-guard-${LISTEN_PORT}.nft"
        CF_SVC="cf-origin-guard-${LISTEN_PORT}.service"
        {
            echo "table inet ${CF_TBL}"
            echo "delete table inet ${CF_TBL}"
            echo "table inet ${CF_TBL} {"
            echo "    chain input {"
            echo "        type filter hook input priority filter; policy accept;"
            echo "        tcp dport ${LISTEN_PORT} iifname \"lo\" accept"
            echo "        tcp dport ${LISTEN_PORT} ip saddr { ${_cf_v4_csv} } accept"
            if [ -n "$_cf_v6_csv" ]; then
                echo "        tcp dport ${LISTEN_PORT} ip6 saddr { ${_cf_v6_csv} } accept"
            fi
            echo "        tcp dport ${LISTEN_PORT} drop"
            echo "    }"
            echo "}"
        } > "$CF_NFT"
        NFT_BIN=$(command -v nft)
        if nft -f "$CF_NFT" 2>/dev/null; then
            if [ "$IS_SYSTEMD" = "1" ]; then
                cat << EOF > "/etc/systemd/system/${CF_SVC}"
[Unit]
Description=Allow Only Cloudflare Origin IPs on CF Backhaul Port ${LISTEN_PORT}
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=${NFT_BIN} -f ${CF_NFT}
ExecStop=${NFT_BIN} delete table inet ${CF_TBL}

[Install]
WantedBy=multi-user.target
EOF
                systemctl daemon-reload && systemctl enable --now "${CF_SVC}" >/dev/null 2>&1 || true
            elif [ -d /etc/init.d ]; then
                cat << EOF > "/etc/init.d/cf-origin-guard-${LISTEN_PORT}"
#!/sbin/openrc-run
description="Allow Only Cloudflare Origin IPs on CF Backhaul Port ${LISTEN_PORT}"
depend() { need net; }
start() { ${NFT_BIN} -f ${CF_NFT}; }
stop() { ${NFT_BIN} delete table inet ${CF_TBL} 2>/dev/null || true; }
EOF
                chmod +x "/etc/init.d/cf-origin-guard-${LISTEN_PORT}"
                svc_enable_now "cf-origin-guard-${LISTEN_PORT}"
            fi
            printf "  ${GREEN}-> [防扫已生效]${R} 回源端口 ${WHITE}%s${R} 已通过 nftables 独立表锁定仅放行 Cloudflare 官方 IP 段。\n" "$LISTEN_PORT"
        else
            printf "  ${RED}-> [错误] nftables 加载 cf-origin-guard 失败，已中止以防无白名单暴露回源端口！${R}\n" >&2
            exit 1
        fi
    else
        printf "  ${RED}-> [错误] 拉取 Cloudflare 官方 IP 段失败，已中止以防误封或无白名单暴露！${R}\n" >&2
        exit 1
    fi
elif [ "$MODE" = "2" ]; then
    svc_disable_now "cf-origin-guard-${LISTEN_PORT}"
    nft delete table inet "cf_origin_guard_${LISTEN_PORT}" >/dev/null 2>&1 || true
    rm -f "/etc/nftables.d/cf-origin-guard-${LISTEN_PORT}.nft" "/etc/systemd/system/cf-origin-guard-${LISTEN_PORT}.service" "/etc/init.d/cf-origin-guard-${LISTEN_PORT}"
    [ "$IS_SYSTEMD" = "1" ] && systemctl daemon-reload >/dev/null 2>&1 || true
fi

echo "[2/4] 写入按内存分档的高并发网络内核栈 (BBR + FQ + MPTCP=0)..."
mkdir -p /etc/modules-load.d
printf "tcp_bbr\nnf_conntrack\n" > /etc/modules-load.d/99-proxy.conf
if [ "$IS_SYSTEMD" = "0" ] && [ -f /etc/modules ]; then
    grep -qx "tcp_bbr" /etc/modules || echo "tcp_bbr" >> /etc/modules
    grep -qx "nf_conntrack" /etc/modules || echo "nf_conntrack" >> /etc/modules
fi
modprobe tcp_bbr 2>/dev/null || true
modprobe nf_conntrack 2>/dev/null || true

MEM_MB=$(LC_ALL=C free -m 2>/dev/null | awk '/^Mem:/ {print $2}')
if [ "${MEM_MB:-1000}" -le 700 ]; then
    RMEM_MAX=16777216; TCP_MAX=8388608; DEF_BUF=262144; CONN_MAX=65536; XRAY_BUF=32
elif [ "${MEM_MB:-1000}" -lt 1500 ]; then
    RMEM_MAX=33554432; TCP_MAX=16777216; DEF_BUF=524288; CONN_MAX=65536; XRAY_BUF=64
else
    RMEM_MAX=67108864; TCP_MAX=33554432; DEF_BUF=1048576; CONN_MAX=131072; XRAY_BUF=64
fi

mkdir -p /etc/sysctl.d /etc/security/limits.d
{
    cat << EOF
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.core.somaxconn = 32768
net.core.netdev_max_backlog = 16384
net.ipv4.tcp_max_syn_backlog = 16384
net.ipv4.ip_local_port_range = 10000 65535
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_intvl = 30
net.ipv4.tcp_keepalive_probes = 3
net.ipv4.tcp_max_tw_buckets = 262144
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.tcp_ecn = 0
net.core.rmem_max = $RMEM_MAX
net.core.wmem_max = $RMEM_MAX
net.core.rmem_default = $DEF_BUF
net.core.wmem_default = $DEF_BUF
net.ipv4.udp_rmem_min = 16384
net.ipv4.udp_wmem_min = 16384
net.ipv4.tcp_rmem = 4096 87380 $TCP_MAX
net.ipv4.tcp_wmem = 4096 65536 $TCP_MAX
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_notsent_lowat = 16384
net.ipv4.tcp_adv_win_scale = 1
net.ipv4.ip_forward = 1
fs.file-max = 2097152
vm.swappiness = 10
EOF
    if [ "$IS_SYSTEMD" = "1" ]; then
        printf '%s\n' "-net.mptcp.enabled = 0" \
            "-net.netfilter.nf_conntrack_max = $CONN_MAX" \
            "-net.netfilter.nf_conntrack_udp_timeout = 30" \
            "-net.netfilter.nf_conntrack_udp_timeout_stream = 60"
    else
        [ -e /proc/sys/net/mptcp/enabled ] && echo "net.mptcp.enabled = 0"
        [ -e /proc/sys/net/netfilter/nf_conntrack_max ] && echo "net.netfilter.nf_conntrack_max = $CONN_MAX"
        [ -e /proc/sys/net/netfilter/nf_conntrack_udp_timeout ] && echo "net.netfilter.nf_conntrack_udp_timeout = 30"
        [ -e /proc/sys/net/netfilter/nf_conntrack_udp_timeout_stream ] && echo "net.netfilter.nf_conntrack_udp_timeout_stream = 60"
    fi
} > /etc/sysctl.d/99-zzz-proxy-tuning.conf
grep -vE '^\s*#|^\s*$' /etc/sysctl.d/99-zzz-proxy-tuning.conf | sed 's/^-//' | while IFS='=' read -r k v; do
    sysctl -w "$(echo "$k" | xargs)=$(echo "$v" | xargs)" >/dev/null 2>&1 || true
done

cat << 'EOF' > /etc/security/limits.d/99-nofile.conf
* soft nofile 1048576
* hard nofile 1048576
root soft nofile 1048576
root hard nofile 1048576
EOF

if [ "$MODE" = "3" ]; then
    echo "=================================================================="
    echo "  纯系统底层内核调优完成（未安装代理内核）！"
    if [ "${SMTP_GUARD_OK:-0}" = "1" ]; then
        echo "  出站 TCP 25: 已通过 nftables (smtp_guard) 默认封禁"
    elif [ "${SMTP_GUARD_OK:-0}" = "2" ]; then
        echo "  出站 TCP 25: 已通过 iptables 封禁并配置开机持久化"
    fi
    if [ "${CONFUSED_TCP_GUARD_OK:-0}" = "1" ]; then
        echo "  ConfusedTCP: 已通过 nftables (confused_tcp_guard) 启用零重启防护 (CVE-2026-157840)"
    fi
    echo "=================================================================="
    exit 0
fi

# ------------------------------------------------------------------------------
# 阶段二：安装官方 Xray-core v26.12.31（纯无面板 systemd 服务）
# ------------------------------------------------------------------------------
SVC_MGR_LABEL="systemd"
command -v systemctl >/dev/null 2>&1 || SVC_MGR_LABEL="OpenRC"
echo "[3/4] 安装官方 Xray-core ${XRAY_VERSION} (${ARCH_INFO}) 与 ${SVC_MGR_LABEL} 守护进程..."
case "$ARCH_INFO" in
    x86_64|amd64)   XRAY_ARCH="64" ;;
    aarch64|arm64)  XRAY_ARCH="arm64-v8a" ;;
    *) echo "[错误] 暂不支持架构: ${ARCH_INFO}"; exit 1 ;;
esac

XRAY_DL_DIR="${SCRIPT_TMPDIR}/xray-dl"
mkdir -p "$XRAY_DL_DIR" "$XRAY_SHARE"
install -d -m 700 /usr/local/etc/xray
XRAY_ZIP_URL="https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/Xray-linux-${XRAY_ARCH}.zip"
curl -fsSL --connect-timeout 15 --max-time 180 --retry 2 --retry-delay 2 -o "${XRAY_DL_DIR}/xray.zip" "$XRAY_ZIP_URL"
if ! curl -fsSL --connect-timeout 10 --max-time 30 --retry 2 -o "${XRAY_DL_DIR}/xray.zip.dgst" "${XRAY_ZIP_URL}.dgst" 2>/dev/null; then
    echo "[错误] 无法拉取 Xray-core .dgst 校验文件，已中止安装以防使用未校验二进制。" >&2
    exit 1
fi
EXPECTED_SHA=$(awk -F'= ' '/^SHA2-256=/{print $2; exit}' "${XRAY_DL_DIR}/xray.zip.dgst" | tr -d '\r\n ')
if [ -z "$EXPECTED_SHA" ]; then
    echo "[错误] Xray-core .dgst 中未解析到 SHA2-256 校验值，已中止安装。" >&2
    exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then
    ACTUAL_SHA=$(sha256sum "${XRAY_DL_DIR}/xray.zip" | awk '{print $1}')
elif command -v python3 >/dev/null 2>&1; then
    ACTUAL_SHA=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "${XRAY_DL_DIR}/xray.zip")
else
    echo "[错误] 缺少 sha256sum 与 python3，无法校验 Xray-core 二进制完整性，已中止安装。" >&2
    exit 1
fi
if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
    echo "[错误] Xray-core 安装包 SHA256 校验失败 (期望: ${EXPECTED_SHA}, 实际: ${ACTUAL_SHA})" >&2
    exit 1
fi
python3 -m zipfile -e "${XRAY_DL_DIR}/xray.zip" "${XRAY_DL_DIR}/"
install -m 755 "${XRAY_DL_DIR}/xray" "${XRAY_BIN}.new" && mv -f "${XRAY_BIN}.new" "$XRAY_BIN"
install -m 644 "${XRAY_DL_DIR}/geoip.dat" "${XRAY_SHARE}/geoip.dat"
install -m 644 "${XRAY_DL_DIR}/geosite.dat" "${XRAY_SHARE}/geosite.dat"
rm -rf "$XRAY_DL_DIR"

if [ "$IS_SYSTEMD" = "1" ]; then
    cat << 'EOF' > /etc/systemd/system/xray.service
[Unit]
Description=Xray-core Service (Pure JSON, Zero Panel)
Documentation=https://xtls.github.io/
After=network-online.target nss-lookup.target
Wants=network-online.target

[Service]
Type=simple
Environment="XRAY_LOCATION_ASSET=/usr/local/share/xray"
ExecStart=/usr/local/bin/xray run -config /usr/local/etc/xray/config.json
Restart=always
RestartSec=3s
LimitNOFILE=1048576
OOMScoreAdjust=-500

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
elif [ -d /etc/init.d ]; then
    cat << 'EOF' > /etc/init.d/xray
#!/sbin/openrc-run
name="xray"
description="Xray-core Service (Pure JSON, Zero Panel)"
command="/usr/local/bin/xray"
command_args="run -config /usr/local/etc/xray/config.json"
command_background=true
pidfile="/run/xray.pid"
rc_ulimit="-n 1048576"

depend() {
    need net
    after firewall
}

start_pre() {
    export XRAY_LOCATION_ASSET="/usr/local/share/xray"
}
EOF
    chmod +x /etc/init.d/xray
fi

# ------------------------------------------------------------------------------
# 阶段三：生成标准手搓 /usr/local/etc/xray/config.json 并执行 xray run -test 强校验
# ------------------------------------------------------------------------------
echo "[4/4] 生成标准手搓 JSON 并执行 xray run -test 强校验..."
if [ "$MODE" = "2" ]; then
    NEED_CF="0"
    if [ ! -f /usr/local/etc/xray/cf.crt ] || [ ! -f /usr/local/etc/xray/cf.key ]; then
        NEED_CF="1"
    elif ! openssl x509 -in /usr/local/etc/xray/cf.crt -noout -subject 2>/dev/null | grep -Fq "CN = ${CF_DOMAIN}" && \
         ! openssl x509 -in /usr/local/etc/xray/cf.crt -noout -subject 2>/dev/null | grep -Fq "CN=${CF_DOMAIN}"; then
        NEED_CF="1"
    fi
    if [ "$NEED_CF" = "1" ]; then
        (
            umask 077
            openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp384r1 -days 3650 -nodes \
              -keyout /usr/local/etc/xray/cf.key -out /usr/local/etc/xray/cf.crt \
              -subj "/CN=${CF_DOMAIN}" -addext "subjectAltName=DNS:${CF_DOMAIN}" 2>/dev/null
        )
    fi
    chmod 644 /usr/local/etc/xray/cf.crt && chmod 600 /usr/local/etc/xray/cf.key
fi

if [ "$MODE" = "1" ] && [ "$REALITY_SELF_STEAL" = "1" ]; then
    setup_reality_self_steal_caddy "$REALITY_SNI"
fi

# 若为家宽落地机且填写了前置白名单 IP，在写入 config.json 之前先完成校验与 nftables 加载（失败即安全中止，零脏配置）
if [ "$MODE" = "1" ] && [ "$SUBMODE" = "3" ] && [ -n "$RES_WHITELIST_IP" ]; then
    if get_ssh_ports | grep -qx "$LISTEN_PORT"; then
        echo "  [错误] 家宽监听端口 ${LISTEN_PORT} 与当前 SSH 管理端口冲突，已中止加载白名单以防 SSH 失联！请更换端口。" >&2
        exit 1
    fi
    if ! command -v nft >/dev/null 2>&1; then
        echo "  [错误] 已填写家宽白名单但系统未安装 nftables，已中止以防无白名单暴露端口！" >&2
        exit 1
    fi
    mkdir -p /etc/nftables.d
    if LISTEN_PORT="$LISTEN_PORT" RES_WHITELIST_IP="$RES_WHITELIST_IP" python3 - << 'NFTPY'
import os, re, ipaddress
port = int(os.environ["LISTEN_PORT"])
raw = os.environ.get("RES_WHITELIST_IP", "")
tokens = [t.strip() for t in re.split(r"[,，\s]+", raw) if t.strip()]
v4_nets = [ipaddress.ip_network("127.0.0.0/8")]
v6_nets = [ipaddress.ip_network("::1/128")]
user_cnt = 0
for t in tokens:
    net = ipaddress.ip_network(t, strict=False)
    user_cnt += 1
    if net.version == 4:
        v4_nets.append(net)
    else:
        v6_nets.append(net)
if user_cnt == 0:
    raise SystemExit(1)
v4 = [str(n) for n in ipaddress.collapse_addresses(v4_nets)]
v6 = [str(n) for n in ipaddress.collapse_addresses(v6_nets)]
lines = [
    f"table inet res_guard_{port}",
    f"delete table inet res_guard_{port}",
    f"table inet res_guard_{port} {{",
    f"    set trusted_relays_v4 {{ type ipv4_addr; flags interval; elements = {{ {', '.join(v4)} }}; }}",
    f"    set trusted_relays_v6 {{ type ipv6_addr; flags interval; elements = {{ {', '.join(v6)} }}; }}",
    "    chain input {",
    "        type filter hook input priority filter; policy accept;",
    '        iifname "lo" accept',
    "        ct state established,related accept",
    f"        tcp dport {port} ip saddr @trusted_relays_v4 accept",
    f"        udp dport {port} ip saddr @trusted_relays_v4 accept",
    f"        tcp dport {port} ip6 saddr @trusted_relays_v6 accept",
    f"        udp dport {port} ip6 saddr @trusted_relays_v6 accept",
    f"        tcp dport {port} drop",
    f"        udp dport {port} drop",
    "    }",
    "}",
]
open(f"/etc/nftables.d/res-whitelist-{port}.nft", "w", encoding="utf-8").write("\n".join(lines) + "\n")
NFTPY
    then
        RES_TBL="res_guard_${LISTEN_PORT}"
        RES_NFT="/etc/nftables.d/res-whitelist-${LISTEN_PORT}.nft"
        RES_SVC="res-guard-${LISTEN_PORT}.service"
        if nft -f "$RES_NFT"; then
            NFT_BIN="$(command -v nft)"
            if [ "$IS_SYSTEMD" = "1" ]; then
                cat << EOF > "/etc/systemd/system/${RES_SVC}"
[Unit]
Description=Xray Residential Landing Port ${LISTEN_PORT} Whitelist
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=${NFT_BIN} -f ${RES_NFT}
ExecStop=${NFT_BIN} delete table inet ${RES_TBL}

[Install]
WantedBy=multi-user.target
EOF
                systemctl daemon-reload && systemctl enable --now "${RES_SVC}" >/dev/null 2>&1 || true
            elif [ -d /etc/init.d ]; then
                cat << EOF > "/etc/init.d/res-guard-${LISTEN_PORT}"
#!/sbin/openrc-run
description="Xray Residential Landing Port ${LISTEN_PORT} Whitelist"
depend() { need net; }
start() { ${NFT_BIN} -f ${RES_NFT}; }
stop() { ${NFT_BIN} delete table inet ${RES_TBL} 2>/dev/null || true; }
EOF
                chmod +x "/etc/init.d/res-guard-${LISTEN_PORT}"
                svc_enable_now "res-guard-${LISTEN_PORT}"
            fi
            echo "  [OK] 家宽端口 ${LISTEN_PORT} 独立白名单已生效并配置开机自启"
        else
            echo "  [错误] nftables 家宽白名单加载失败！已中止以免无白名单暴露端口，请检查内核 nftables 支持。" >&2
            exit 1
        fi
    else
        echo "  [错误] 白名单 IP (${RES_WHITELIST_IP}) 含非法地址，已中止部署以防无白名单暴露端口！" >&2
        exit 1
    fi
elif [ "$MODE" = "1" ] && [ "$SUBMODE" = "3" ]; then
    svc_disable_now "res-guard-${LISTEN_PORT}"
    nft delete table inet "res_guard_${LISTEN_PORT}" >/dev/null 2>&1 || true
    rm -f "/etc/nftables.d/res-whitelist-${LISTEN_PORT}.nft" "/etc/systemd/system/res-guard-${LISTEN_PORT}.service" "/etc/init.d/res-guard-${LISTEN_PORT}"
    [ "$IS_SYSTEMD" = "1" ] && systemctl daemon-reload >/dev/null 2>&1 || true
fi

HAS_V4_EGRESS="1"
has_ipv4_egress || HAS_V4_EGRESS="0"
install -m 600 /dev/null "$PURE_RESULT_FILE"
HAS_IPV4_EGRESS="$HAS_V4_EGRESS" MODE="$MODE" SUBMODE="$SUBMODE" LISTEN_PORT="$LISTEN_PORT" REALITY_SNI="$REALITY_SNI" REALITY_SELF_STEAL="$REALITY_SELF_STEAL" \
ENABLE_MLDSA65="$ENABLE_MLDSA65" ENABLE_ANTISTEAL="${ENABLE_ANTISTEAL:-n}" VLESS_ENC_AUTH="${VLESS_ENC_AUTH:-x25519}" CF_DOMAIN="$CF_DOMAIN" CF_ECH_XMUX="${CF_ECH_XMUX:-n}" ENABLE_RELAY="$ENABLE_RELAY" \
RES_PROTO="${RES_PROTO:-ss}" RES_IP="$RES_IP" RES_PORT="$RES_PORT" RES_USER="${RES_USER:-}" RES_SS_PASS="$RES_SS_PASS" XRAY_BUF="$XRAY_BUF" \
NODE_PREFIX="${NODE_PREFIX:-}" CLIENT_COUNT="${CLIENT_COUNT:-1}" CLIENT_REMARKS="${CLIENT_REMARKS:-}" \
SERVER_IP="$SERVER_IP" XRAY_BIN="$XRAY_BIN" XRAY_CFG="$XRAY_CFG" python3 - << 'GENPY' > "$PURE_RESULT_FILE"
import os, sys, json, uuid, secrets, subprocess, urllib.parse, base64, re
os.umask(0o077)

mode = os.environ["MODE"]
submode = os.environ["SUBMODE"]
port = int(os.environ["LISTEN_PORT"])
sni = os.environ["REALITY_SNI"]
use_pq = os.environ.get("ENABLE_MLDSA65", "n").lower() == "y"
use_antisteal = os.environ.get("ENABLE_ANTISTEAL", "n").lower() == "y"
vless_enc_auth = (os.environ.get("VLESS_ENC_AUTH", "x25519") or "x25519").strip().lower()
cf_domain = os.environ["CF_DOMAIN"]
cf_ech_xmux = os.environ.get("CF_ECH_XMUX", "n").strip().lower() == "y"
relay_on = os.environ.get("ENABLE_RELAY", "n").lower() == "y"
res_proto = (os.environ.get("RES_PROTO") or "ss").strip().lower()
res_ip = os.environ["RES_IP"].strip().strip("[]")
res_port = os.environ["RES_PORT"].strip()
res_user = os.environ.get("RES_USER", "").strip()
res_pass = os.environ["RES_SS_PASS"].strip()
node_prefix = os.environ.get("NODE_PREFIX", "").strip()
try:
    client_count = max(1, min(50, int(os.environ.get("CLIENT_COUNT", "1") or "1")))
except Exception:
    client_count = 1
client_remarks_raw = os.environ.get("CLIENT_REMARKS", "").strip()
buf_kb = int(os.environ.get("XRAY_BUF", "64"))
server_ip = os.environ["SERVER_IP"]
uri_ip = f"[{server_ip}]" if ":" in server_ip and not server_ip.startswith("[") else server_ip
xray_bin = os.environ["XRAY_BIN"]
cfg_path = os.environ["XRAY_CFG"]
meta_path = "/usr/local/etc/xray/.client_meta.json"

cfg = json.load(open(cfg_path, encoding="utf-8")) if os.path.exists(cfg_path) else {}
meta = json.load(open(meta_path, encoding="utf-8")) if os.path.exists(meta_path) else {}

cfg["log"] = {"access": "none", "error": "", "loglevel": "warning", "dnsLog": False}
cfg["policy"] = {
    "levels": {
        "0": {"handshake": 4, "connIdle": 120, "uplinkOnly": 2, "downlinkOnly": 5, "bufferSize": buf_kb}
    }
}

existing_same_port = [x for x in cfg.get("inbounds", []) if x.get("port") == port]
reused_inb = None
if existing_same_port and mode in ("1", "2") and not (mode == "1" and submode == "3"):
    cand = existing_same_port[0]
    if cand.get("protocol") == "dokodemo-door":
        _inner_p = cand.get("settings", {}).get("port")
        _inner_list = [x for x in cfg.get("inbounds", []) if x.get("port") == _inner_p and x.get("listen") == "127.0.0.1"]
        if _inner_list:
            cand = _inner_list[0]
    st_ex = cand.get("streamSettings", {})
    want_sec = ("none" if submode == "4" else "reality") if mode == "1" else "tls"
    want_net = ("xhttp" if submode == "1" else "raw") if mode == "1" else "xhttp"
    ex_net = "raw" if st_ex.get("network", "raw") in ("tcp", "raw") else st_ex.get("network")
    ex_is_vlessenc = cand.get("settings", {}).get("decryption", "none") != "none"
    want_vlessenc = (mode == "1" and submode == "4")
    if cand.get("protocol") == "vless" and st_ex.get("security") == want_sec and ex_net == want_net and ex_is_vlessenc == want_vlessenc:
        reused_inb = cand

if existing_same_port and reused_inb is None:
    if mode == "1" and submode == "3":
        if existing_same_port[0].get("protocol") != "shadowsocks":
            print(f"[ERROR] 端口 {port} 已被非 SS-2022 入站 ({existing_same_port[0].get('protocol')}) 占用，已中止以防误删老客户！请更换端口。", file=sys.stderr)
            sys.exit(1)
    else:
        print(f"[ERROR] 端口 {port} 已被不兼容的现有入站占用，已中止以防误删老客户！请更换端口或先手动清理原配置。", file=sys.stderr)
        sys.exit(1)

removed_tags = set()
if reused_inb is None:
    removed_ports = {port}
    for x in existing_same_port:
        if x.get("tag"):
            removed_tags.add(x.get("tag"))
        if x.get("protocol") == "dokodemo-door" and x.get("settings", {}).get("port"):
            removed_ports.add(x["settings"]["port"])
    for x in cfg.get("inbounds", []):
        if x.get("port") in removed_ports and x.get("tag"):
            removed_tags.add(x.get("tag"))
    for rt in removed_tags:
        meta.pop(rt, None)
    inbounds = [x for x in cfg.get("inbounds", []) if x.get("port") not in removed_ports]
else:
    inbounds = list(cfg.get("inbounds", []))

def detect_ipv6_only(srv_ip):
    env_v = os.environ.get("HAS_IPV4_EGRESS", "").strip()
    if env_v in ("0", "1"):
        return env_v == "0"
    if ":" in srv_ip:
        return True
    try:
        r4 = subprocess.check_output(["ip", "-4", "route", "show", "default"], text=True, stderr=subprocess.DEVNULL).strip()
        if r4:
            return False
        r6 = subprocess.check_output(["ip", "-6", "route", "show", "default"], text=True, stderr=subprocess.DEVNULL).strip()
        if r6:
            return True
    except Exception:
        pass
    return False

domain_strategy = "UseIP" if detect_ipv6_only(server_ip) else "UseIPv4"
outbounds = [x for x in cfg.get("outbounds", []) if x.get("tag") not in ("direct", "blocked", "direct-loopback")]
outbounds = [
    {"tag": "direct", "protocol": "freedom", "settings": {}, "streamSettings": {"sockopt": {"domainStrategy": domain_strategy}}},
    {"tag": "blocked", "protocol": "blackhole", "settings": {}},
] + outbounds

old_rules = cfg.get("routing", {}).get("rules", [])
guard_rules = []
custom_rules = []
for r in old_rules:
    if r.get("outboundTag") == "blocked" and (
        (bool(r.get("ip")) and set(r["ip"]) <= {"geoip:private", "geoip:cn"} and not r.get("domain") and not r.get("port") and not r.get("network") and not r.get("protocol") and not r.get("inboundTag") and not r.get("user"))
        or (r.get("protocol") == ["bittorrent"] and not r.get("ip") and not r.get("domain") and not r.get("port"))
        or (str(r.get("port", "")) == "25" and not r.get("ip") and not r.get("domain") and not r.get("protocol"))
    ):
        continue
    if r.get("outboundTag") == "direct" and r.get("domain") in (["geosite:google"], ["domain:dl.google.com", "domain:gvt1.com", "domain:gvt2.com"]) and not r.get("ip") and not r.get("inboundTag") and not r.get("user") and not r.get("network") and not r.get("port") and not r.get("protocol"):
        continue
    in_tags = r.get("inboundTag") or []
    if any(str(t).startswith("guard-") for t in in_tags):
        if not (set(in_tags) & removed_tags):
            guard_rules.append(r)
        continue
    custom_rules.append(r)

def rand_suf(n=8):
    return "".join(secrets.choice("abcdefghijklmnopqrstuvwxyz") for _ in range(n))

def make_batch_clients(prefix, flow_val, existing_emails):
    parts = [p.strip() for p in re.split(r"[,，]+", client_remarks_raw) if p.strip()] if client_remarks_raw else []
    res = []
    used = set(existing_emails)
    for i in range(client_count):
        suf = parts[i] if i < len(parts) else rand_suf(8)
        em = f"{prefix}-{suf}" if prefix else suf
        while em in used:
            em = f"{em}-{rand_suf(4)}"
        used.add(em)
        cobj = {"id": str(uuid.uuid4()), "email": em}
        if flow_val:
            cobj["flow"] = flow_val
        res.append(cobj)
    return res

share_link = ""
share_items = []
clash_items = []
loon_items = []
new_client_emails = []
tag = f"in-{port}"

if mode == "1" and submode == "3":
    existing_ss = existing_same_port[0] if (existing_same_port and existing_same_port[0].get("protocol") == "shadowsocks") else None
    tag = existing_ss.get("tag") if (existing_ss and existing_ss.get("tag")) else f"ss-res-{port}"
    ss_pass = existing_ss.get("settings", {}).get("password") if existing_ss else ""
    if not ss_pass:
        ss_pass = base64.b64encode(secrets.token_bytes(32)).decode()
    inbounds.append({
        "tag": tag, "listen": "::", "port": port, "protocol": "shadowsocks",
        "settings": {"method": "2022-blake3-aes-256-gcm", "password": ss_pass, "network": "tcp,udp"},
        "sniffing": {"enabled": True, "destOverride": ["http", "tls", "quic", "fakedns"], "routeOnly": True},
    })
    cred = base64.urlsafe_b64encode(f"2022-blake3-aes-256-gcm:{ss_pass}".encode()).decode().rstrip("=")
    share_link = f"ss://{cred}@{uri_ip}:{port}#{urllib.parse.quote(tag)}"
    clash_items.append((tag, f'- {{name: {json.dumps(tag, ensure_ascii=False)}, type: ss, server: "{server_ip}", port: {port}, cipher: "2022-blake3-aes-256-gcm", password: {json.dumps(ss_pass, ensure_ascii=False)}, udp: true}}'))
    print("RESULT_TYPE=RESIDENTIAL_SS")
    print(f"SS_IP={server_ip}")
    print(f"SS_PORT={port}")
    print(f"SS_PASS={ss_pass}")
elif mode == "1" and submode == "4":
    pre = node_prefix or "VLESS-Encryption"
    if reused_inb is not None:
        tag = reused_inb["tag"]
        enc_str = meta.get(tag, {}).get("vless_enc", "").strip()
        if not enc_str:
            raise SystemExit(f"[错误] 复用 VLESS Encryption 入站 {tag} 时缺失 .client_meta.json 中的客户端加密公钥 (vless_enc)，无法生成有效连接链接！请更换新端口部署或先清理该旧入站。")
        ex_ems = {c.get("email", "") for c in reused_inb.get("settings", {}).get("clients", [])}
        batch = make_batch_clients(pre, "", ex_ems)
        reused_inb["settings"].setdefault("clients", []).extend(batch)
        print("REUSED_EXISTING=1")
    else:
        ve_out = subprocess.check_output([xray_bin, "vlessenc"], text=True)
        pairs = re.findall(r'"decryption":\s*"([^"]+)"\s*"encryption":\s*"([^"]+)"', ve_out)
        if not pairs:
            raise SystemExit("当前 Xray-core 不支持 xray vlessenc，请升级至最新 Xray-core 后重试")
        pick_idx = 1 if (vless_enc_auth == "mlkem768" and len(pairs) > 1) else 0
        dec_str, enc_str = pairs[pick_idx]
        tag = f"vless-enc-{port}"
        batch = make_batch_clients(pre, "", set())
        inbounds.append({
            "tag": tag, "listen": "::", "port": port, "protocol": "vless",
            "settings": {"clients": batch, "decryption": dec_str},
            "streamSettings": {
                "network": "raw", "security": "none",
                "sockopt": {"tcpKeepAliveIdle": 120, "tcpKeepAliveInterval": 20},
            },
            "sniffing": {"enabled": True, "destOverride": ["http", "tls", "quic", "fakedns"], "routeOnly": True},
        })
        meta[tag] = {"vless_enc": enc_str, "vless_enc_auth": "mlkem768" if pick_idx == 1 else "x25519"}
    new_client_emails = [c["email"] for c in batch]
    enc_q = urllib.parse.quote(enc_str, safe=".")
    q = ["type=tcp", f"encryption={enc_q}", "security=none"]
    for c in batch:
        lnk = f"vless://{c['id']}@{uri_ip}:{port}?{'&'.join(q)}#{urllib.parse.quote(c['email'])}"
        share_items.append((c["email"], lnk))
        clash_items.append((c["email"], f'- {{name: {json.dumps(c["email"], ensure_ascii=False)}, type: vless, server: "{server_ip}", port: {port}, uuid: "{c["id"]}", udp: true, tls: false, encryption: {json.dumps(enc_str, ensure_ascii=False)}}}'))
    share_link = share_items[0][1] if len(share_items) == 1 else ""
    print("RESULT_TYPE=LINK")
elif mode == "1":
    is_xhttp = (submode == "1")
    flow_val = "" if is_xhttp else "xtls-rprx-vision"
    def_pre = "VLESS-XHTTP-REALITY" if is_xhttp else "VLESS-Vision-REALITY"
    pre = node_prefix or def_pre
    if reused_inb is not None:
        tag = reused_inb["tag"]
        ex_ems = {c.get("email", "") for c in reused_inb.get("settings", {}).get("clients", [])}
        batch = make_batch_clients(pre, flow_val, ex_ems)
        reused_inb["settings"].setdefault("clients", []).extend(batch)
        st = reused_inb.get("streamSettings", {})
        rs = st.get("realitySettings", {})
        sni = (rs.get("serverNames") or [sni])[0]
        sid = (rs.get("shortIds") or [""])[0]
        pub = meta.get(tag, {}).get("pbk", "")
        if not pub and rs.get("privateKey") and os.path.exists(xray_bin):
            try:
                _po = subprocess.check_output([xray_bin, "x25519", "-i", rs["privateKey"]], text=True)
                for _ln in _po.splitlines():
                    if "Public" in _ln or "Password" in _ln:
                        pub = _ln.split(":", 1)[1].strip()
                        break
            except Exception:
                pass
        if not pub:
            raise SystemExit(f"[错误] 复用 REALITY 入站 {tag} 时无法从 .client_meta.json 或 privateKey 推导公钥 pbk！")
        pq_verify = meta.get(tag, {}).get("pqv", "")
        if not pq_verify and rs.get("mldsa65Seed") and os.path.exists(xray_bin):
            try:
                _qo = subprocess.check_output([xray_bin, "mldsa65", "-i", rs["mldsa65Seed"]], text=True)
                for _ln in _qo.splitlines():
                    if "Verify" in _ln:
                        pq_verify = _ln.split(":", 1)[1].strip()
                        break
            except Exception:
                pass
        meta.setdefault(tag, {}).update({"pbk": pub, "pqv": pq_verify})
        print("REUSED_EXISTING=1")
    else:
        sid = secrets.token_hex(4)
        out = subprocess.check_output([xray_bin, "x25519"], text=True)
        priv = pub = ""
        for line in out.splitlines():
            if "Private" in line: priv = line.split(":", 1)[1].strip()
            elif "Public" in line or "Password" in line: pub = line.split(":", 1)[1].strip()
        pq_seed = pq_verify = ""
        if use_pq:
            try:
                pq_out = subprocess.check_output([xray_bin, "mldsa65"], text=True, stderr=subprocess.DEVNULL)
                for line in pq_out.splitlines():
                    if "Seed" in line: pq_seed = line.split(":", 1)[1].strip()
                    elif "Verify" in line: pq_verify = line.split(":", 1)[1].strip()
            except Exception:
                pass
        tag = f"vless-{'xhttp' if is_xhttp else 'vision'}-reality-{port}"
        batch = make_batch_clients(pre, flow_val, set())
        reality_cfg = {
            "show": False, "target": "127.0.0.1:8443" if os.environ.get("REALITY_SELF_STEAL", "0") == "1" else f"{sni}:443", "xver": 0, "serverNames": [sni],
            "privateKey": priv, "minClientVer": "1.0.0", "shortIds": [sid],
        }
        if pq_seed:
            reality_cfg["mldsa65Seed"] = pq_seed
        st = {
            "network": "xhttp" if is_xhttp else "raw",
            "security": "reality",
            "realitySettings": reality_cfg,
            "sockopt": {"tcpKeepAliveIdle": 120, "tcpKeepAliveInterval": 20},
        }
        if is_xhttp:
            st["xhttpSettings"] = {"path": "/vless-xhttp", "mode": "auto"}
        if use_antisteal:
            used_ports = {x.get("port") for x in inbounds} | {port}
            inner_port = 4431 if (port == 443 and 4431 not in used_ports) else (10000 + (port % 50000))
            while inner_port in used_ports:
                inner_port += 1
            guard_tag = f"guard-{tag}"
            inbounds.append({
                "tag": guard_tag, "listen": "::", "port": port, "protocol": "dokodemo-door",
                "settings": {"address": "127.0.0.1", "port": inner_port, "network": "tcp"},
                "sniffing": {"enabled": True, "destOverride": ["tls"], "routeOnly": True},
            })
            inbounds.append({
                "tag": tag, "listen": "127.0.0.1", "port": inner_port, "protocol": "vless",
                "settings": {"clients": batch, "decryption": "none"},
                "streamSettings": st,
                "sniffing": {"enabled": True, "destOverride": ["http", "tls", "quic", "fakedns"], "routeOnly": True},
            })
            guard_rules.append({"type": "field", "inboundTag": [guard_tag], "domain": [f"full:{sni}"], "outboundTag": "direct-loopback"})
            guard_rules.append({"type": "field", "inboundTag": [guard_tag], "outboundTag": "blocked"})
            meta[tag] = {"pbk": pub, "pqv": pq_verify, "public_port": port, "guard_tag": guard_tag}
        else:
            inbounds.append({
                "tag": tag, "listen": "::", "port": port, "protocol": "vless",
                "settings": {"clients": batch, "decryption": "none"},
                "streamSettings": st,
                "sniffing": {"enabled": True, "destOverride": ["http", "tls", "quic", "fakedns"], "routeOnly": True},
            })
            meta[tag] = {"pbk": pub, "pqv": pq_verify}
    new_client_emails = [c["email"] for c in batch]
    _xh_s = (reused_inb.get("streamSettings", {}).get("xhttpSettings", {}) if reused_inb is not None else {})
    _xh_path = _xh_s.get("path") or "/vless-xhttp"
    _xh_mode = _xh_s.get("mode") or "auto"
    q = [f"type={'xhttp' if is_xhttp else 'tcp'}", "encryption=none", "security=reality", f"pbk={pub}", "fp=chrome", f"sni={sni}", f"sid={sid}", "spx=%2F"]
    if is_xhttp: q += [f"path={urllib.parse.quote(_xh_path, safe='')}", f"mode={urllib.parse.quote(_xh_mode, safe='')}"]
    else: q.append("flow=xtls-rprx-vision")
    if pq_verify: q.append(f"pqv={urllib.parse.quote(pq_verify, safe='')}")
    for c in batch:
        lnk = f"vless://{c['id']}@{uri_ip}:{port}?{'&'.join(q)}#{urllib.parse.quote(c['email'])}"
        share_items.append((c["email"], lnk))
        if is_xhttp:
            xh_p_j = json.dumps(_xh_path, ensure_ascii=False)
            xh_m_j = json.dumps(_xh_mode, ensure_ascii=False)
            clash_items.append((c["email"], f'- {{name: {json.dumps(c["email"], ensure_ascii=False)}, type: vless, server: "{server_ip}", port: {port}, uuid: "{c["id"]}", udp: true, tls: true, network: xhttp, xhttp-opts: {{path: {xh_p_j}, mode: {xh_m_j}}}, servername: "{sni}", reality-opts: {{public-key: "{pub}", short-id: "{sid}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}'))
        else:
            clash_items.append((c["email"], f'- {{name: {json.dumps(c["email"], ensure_ascii=False)}, type: vless, server: "{server_ip}", port: {port}, uuid: "{c["id"]}", udp: true, tls: true, flow: xtls-rprx-vision, servername: "{sni}", reality-opts: {{public-key: "{pub}", short-id: "{sid}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}'))
            loon_nm = c["email"].replace('=', '-').replace(',', '-')
            loon_items.append((c["email"], f'{loon_nm} = VLESS, {server_ip}, {port}, "{c["id"]}", transport=tcp, flow=xtls-rprx-vision, public-key="{pub}", short-id={sid}, over-tls=true, sni={sni}, tls-profile=chrome147, udp=true'))
    share_link = share_items[0][1] if len(share_items) == 1 else ""
    print("RESULT_TYPE=LINK")
elif mode == "2":
    pre = node_prefix or "CF-VLESS-XHTTP-TLS"
    if reused_inb is not None:
        tag = reused_inb["tag"]
        ex_ems = {c.get("email", "") for c in reused_inb.get("settings", {}).get("clients", [])}
        batch = make_batch_clients(pre, "", ex_ems)
        reused_inb["settings"].setdefault("clients", []).extend(batch)
        cf_domain = reused_inb.get("streamSettings", {}).get("tlsSettings", {}).get("serverName", cf_domain)
        print("REUSED_EXISTING=1")
    else:
        tag = f"vless-cf-xhttp-{port}"
        batch = make_batch_clients(pre, "", set())
        inbounds.append({
            "tag": tag, "listen": "::", "port": port, "protocol": "vless",
            "settings": {"clients": batch, "decryption": "none"},
            "streamSettings": {
                "network": "xhttp", "security": "tls",
                "xhttpSettings": {"path": "/vless-xhttp", "mode": "packet-up"},
                "tlsSettings": {"serverName": cf_domain, "certificates": [{"certificateFile": "/usr/local/etc/xray/cf.crt", "keyFile": "/usr/local/etc/xray/cf.key"}], "alpn": ["h2", "http/1.1"]},
                "sockopt": {"trustedXForwardedFor": ["CF-Connecting-IP", "X-Forwarded-For"], "tcpKeepAliveIdle": 120, "tcpKeepAliveInterval": 20},
            },
            "sniffing": {"enabled": True, "destOverride": ["http", "tls", "quic", "fakedns"], "routeOnly": True},
        })
        meta[tag] = {"host": cf_domain}
    new_client_emails = [c["email"] for c in batch]
    _cf_xh = (reused_inb.get("streamSettings", {}).get("xhttpSettings", {}) if reused_inb is not None else {})
    _cf_path = urllib.parse.quote(_cf_xh.get("path") or "/vless-xhttp", safe="")
    _cf_mode = urllib.parse.quote(_cf_xh.get("mode") or "packet-up", safe="")
    _ech_q = "&ech=cloudflare-ech.com%2Bhttps%3A%2F%2Fdns.alidns.com%2Fdns-query&extra=%7B%22xmux%22%3A%7B%22maxConnections%22%3A1%7D%7D" if cf_ech_xmux else ""
    for c in batch:
        lnk = f"vless://{c['id']}@{cf_domain}:{port}?type=xhttp&path={_cf_path}&mode={_cf_mode}&encryption=none&security=tls&sni={cf_domain}&host={cf_domain}&alpn=h2&fp=chrome{_ech_q}#{urllib.parse.quote(c['email'])}"
        share_items.append((c["email"], lnk))
    share_link = share_items[0][1] if len(share_items) == 1 else ""
    print("RESULT_TYPE=LINK")

if reused_inb is None:
    stale_in_tags = removed_tags | {tag}
    stale_ob_tags = {f"out-res-{t}" for t in stale_in_tags}
    outbounds = [x for x in outbounds if x.get("tag") not in stale_ob_tags]
    _cleaned_rules = []
    for r in custom_rules:
        if r.get("outboundTag") in stale_ob_tags:
            continue
        r_in = r.get("inboundTag")
        if isinstance(r_in, list) and (set(r_in) & stale_in_tags):
            rem = [t for t in r_in if t not in stale_in_tags]
            if not rem:
                continue
            r = dict(r)
            r["inboundTag"] = rem
        _cleaned_rules.append(r)
    custom_rules = _cleaned_rules

relay_valid = relay_on and res_ip and res_port and (res_proto in ("socks", "http") or res_pass)
if relay_valid:
    if reused_inb is not None and new_client_emails:
        ob_tag = f"out-res-u-{port}-{secrets.token_hex(2)}"
    else:
        ob_tag = f"out-res-{tag}"
    if res_proto in ("socks", "http"):
        srv = {"address": res_ip, "port": int(res_port)}
        if res_user:
            srv["user"] = res_user
            srv["pass"] = res_pass
        outbounds.append({"tag": ob_tag, "protocol": res_proto, "settings": srv})
    else:
        outbounds.append({
            "tag": ob_tag, "protocol": "shadowsocks",
            "settings": {"address": res_ip, "port": int(res_port), "method": "2022-blake3-aes-256-gcm", "password": res_pass},
        })
    if reused_inb is not None and new_client_emails:
        custom_rules.insert(0, {"type": "field", "inboundTag": [tag], "user": new_client_emails, "outboundTag": ob_tag})
    else:
        custom_rules.append({"type": "field", "inboundTag": [tag], "outboundTag": ob_tag})
elif reused_inb is not None and new_client_emails:
    has_inb_relay = any(
        r.get("inboundTag") == [tag] and str(r.get("outboundTag", "")).startswith("out-res-")
        for r in custom_rules
    )
    if has_inb_relay:
        custom_rules.insert(0, {"type": "field", "inboundTag": [tag], "user": new_client_emails, "outboundTag": "direct"})

for _ob in outbounds:
    if _ob.get("protocol") in ("shadowsocks", "socks", "http") and isinstance(_ob.get("settings"), dict) and "servers" in _ob["settings"]:
        _sv = (_ob["settings"].get("servers") or [{}])[0]
        _flat = {k: v for k, v in _sv.items() if k != "users"}
        if isinstance(_sv.get("users"), list) and _sv["users"]:
            _flat.update(_sv["users"][0])
        _ob["settings"] = _flat

valid_ob_tags = {x.get("tag") for x in outbounds if x.get("tag")}
custom_rules = [r for r in custom_rules if not (str(r.get("outboundTag", "")).startswith("out-res-") and r.get("outboundTag") not in valid_ob_tags)]

if guard_rules:
    outbounds.append({"tag": "direct-loopback", "protocol": "freedom", "settings": {}})

cfg["inbounds"] = inbounds
cfg["outbounds"] = outbounds
has_relay_rule = any(str(r.get("outboundTag", "")).startswith("out-res-") for r in custom_rules)
base_rules = [
    {"type": "field", "outboundTag": "blocked", "ip": ["geoip:private"]},
    {"type": "field", "outboundTag": "blocked", "protocol": ["bittorrent"]},
    {"type": "field", "outboundTag": "blocked", "port": "25"},
]
if not has_relay_rule:
    base_rules.append({"type": "field", "domain": ["domain:dl.google.com", "domain:gvt1.com", "domain:gvt2.com"], "outboundTag": "direct"})
base_rules.append({"type": "field", "outboundTag": "blocked", "ip": ["geoip:cn"]})
cfg["routing"] = {
    "domainStrategy": "IPOnDemand",
    "rules": guard_rules + base_rules + custom_rules,
}

tmp_cfg = (cfg_path[:-5] + ".new.json") if cfg_path.endswith(".json") else (cfg_path + ".new.json")
with open(tmp_cfg, "w", encoding="utf-8") as f:
    json.dump(cfg, f, indent=2, ensure_ascii=False)
os.chmod(tmp_cfg, 0o600)
import sys
subprocess.check_call([xray_bin, "run", "-test", "-config", tmp_cfg], stdout=sys.stderr)
if os.path.exists(cfg_path):
    import glob, time, shutil
    bak_path = f"{cfg_path}.bak.{int(time.time())}"
    if os.path.exists(bak_path):
        bak_path = f"{bak_path}.{os.getpid()}"
    shutil.copy2(cfg_path, bak_path)
    os.chmod(bak_path, 0o600)
else:
    bak_path = None
os.replace(tmp_cfg, cfg_path)
if bak_path:
    print(f"BACKUP_PATH={bak_path}")
    baks = sorted(
        [p for p in glob.glob(f"{cfg_path}.bak.*") if re.search(r"\.bak\.[0-9]+(\.[0-9]+)?$", p) and p != bak_path],
        reverse=True,
    )
    for old_bak in baks[4:]:
        try:
            os.remove(old_bak)
        except OSError:
            pass
with open(meta_path, "w", encoding="utf-8") as f:
    json.dump(meta, f, indent=2, ensure_ascii=False)
os.chmod(meta_path, 0o600)
for _em, _lnk in share_items:
    _em_c = _em.replace("\t", " ").replace("\r", "").replace("\n", "")
    print(f"SHARE_LINK_ITEM={_em_c}\t{_lnk}")
for _em, _cy in clash_items:
    _em_c = _em.replace("\t", " ").replace("\r", "").replace("\n", "")
    print(f"CLASH_YAML_ITEM={_em_c}\t{_cy}")
for _em, _ly in loon_items:
    _em_c = _em.replace("\t", " ").replace("\r", "").replace("\n", "")
    print(f"LOON_ITEM={_em_c}\t{_ly}")
if share_link:
    print("SHARE_LINK=" + share_link)
GENPY

svc_enable_now xray
svc_restart xray || true
sleep 2
if ! svc_is_active xray; then
    echo "" >&2
    echo "==================================================================" >&2
    echo "  [错误] xray 服务重启后未能保持运行，正在输出日志并自动回滚旧配置..." >&2
    if [ "$IS_SYSTEMD" = "1" ]; then
        journalctl -u xray -n 25 --no-pager >&2 || true
    else
        rc-service xray status >&2 || true
    fi
    THIS_BAK=$(grep '^BACKUP_PATH=' "$PURE_RESULT_FILE" 2>/dev/null | head -n 1 | cut -d= -f2- || true)
    if [ -n "$THIS_BAK" ] && [ -f "$THIS_BAK" ]; then
        cp -f "$THIS_BAK" "$XRAY_CFG"
        chmod 600 "$XRAY_CFG" 2>/dev/null || true
        svc_restart xray 2>/dev/null || true
        echo "  [恢复] 已自动还原旧配置 ${THIS_BAK} 并尝试拉起 xray 服务。" >&2
    else
        echo "  [提示] 本次为首次部署或无历史备份副本，跳过配置还原。" >&2
    fi
    echo "==================================================================" >&2
    exit 1
fi
echo ""
echo "=================================================================="
echo "  [成功] 纯原生 Xray-core (${XRAY_VERSION}) 已通过 xray run -test 并正常运行！"
echo "  配置文件路径: ${XRAY_CFG}（随时可直接手改 JSON）"
if [ -f "$PURE_RESULT_FILE" ]; then
    SHARE_URL=$(grep "^SHARE_LINK=" "$PURE_RESULT_FILE" | cut -d'=' -f2- || true)
    if grep -q "^RESULT_TYPE=RESIDENTIAL_SS" "$PURE_RESULT_FILE"; then
        echo "------------------------------------------------------------------"
        echo "  【家宽落地 SS-2022 中转凭据】（请复制到前置优化机脚本中）："
        grep -E "^SS_(IP|PORT|PASS)=" "$PURE_RESULT_FILE" | sed 's/^/  /'
        [ -n "$SHARE_URL" ] && echo "  分享链接: ${SHARE_URL}"
    elif grep -q "^SHARE_LINK_ITEM=" "$PURE_RESULT_FILE" || [ -n "$SHARE_URL" ]; then
        echo "------------------------------------------------------------------"
        LINK_COUNT=$(grep -c "^SHARE_LINK_ITEM=" "$PURE_RESULT_FILE" 2>/dev/null || echo 0)
        if [ "$LINK_COUNT" -le 1 ]; then
            [ -z "$SHARE_URL" ] && SHARE_URL=$(grep "^SHARE_LINK_ITEM=" "$PURE_RESULT_FILE" | head -n 1 | cut -f2- || true)
            printf "  ${GREEN}【客户端导入链接】${R}${DIM}（请先关掉客户端顶部总开关再测速！）：${R}\n"
            printf "  ${WHITE}%s${R}\n" "${SHARE_URL}"
            if command -v qrencode >/dev/null 2>&1 && [ -n "$SHARE_URL" ]; then
                if [ "${#SHARE_URL}" -le 512 ]; then
                    printf "  ${CYAN}【手机扫码导入（Shadowrocket / v2rayNG / Stash）】：${R}\n"
                    qrencode -t ANSIUTF8 -m 1 "$SHARE_URL" || true
                else
                    printf "  ${DIM}  [提示] 当前链接较长（ML-KEM-768 全栈后量子密钥），已跳过终端二维码，请直接复制上方链接或 Clash YAML。${R}\n"
                fi
            fi
            if [ "$MODE" = "1" ] && [ "$REALITY_SELF_STEAL" = "1" ]; then
                printf "\n  ${CYAN}【REALITY 偷自己伪装站验收地址】：${R} ${WHITE}https://%s${R}\n" "${REALITY_SNI}"
            fi
            if [ "$MODE" = "2" ] && [ -n "$SHARE_URL" ]; then
                CF_OPT_URL="$(printf '%s' "$SHARE_URL" | sed -E "s|@[^:]+:|@${CF_OPT_HOST}:|")-CF%E4%BC%98%E9%80%89"
                printf "\n  ${YELLOW}【CF 优选加速链接 · 主选入口: %s（直接扫这个更快更稳）】：${R}\n" "${CF_OPT_HOST}"
                printf "  ${GREEN}%s${R}\n" "${CF_OPT_URL}"
                if command -v qrencode >/dev/null 2>&1; then
                    qrencode -t ANSIUTF8 -m 1 "$CF_OPT_URL" || true
                fi
                printf "  ${CYAN}【跨 IP 段备用优选链接（各地运营商限速不同，全部导入客户端一键测延迟切换）】：${R}\n"
                _alt_idx=0
                for _alt_host in www.visa.com.hk www.udacity.com time.is www.shopify.com; do
                    [ "$_alt_host" = "$CF_OPT_HOST" ] && continue
                    _alt_idx=$((_alt_idx + 1))
                    _alt_url="$(printf '%s' "$SHARE_URL" | sed -E "s|@[^:]+:|@${_alt_host}:|")-CF%E5%A4%87%E7%94%A8${_alt_idx}"
                    printf "  ${GREEN}[备用%d · %s]${R} %s\n" "$_alt_idx" "$_alt_host" "$_alt_url"
                    [ "$_alt_idx" -ge 2 ] && break
                done
            fi
        else
            printf "  ${GREEN}【本次批量生成 %s 个客户链接】${R}${DIM}（已自动追加至端口 %s，不覆盖原客户）：${R}\n" "${LINK_COUNT}" "${LISTEN_PORT}"
            IDX_L=0
            while IFS=$'\t' read -r _em _url; do
                _em="${_em#SHARE_LINK_ITEM=}"
                [ -z "$_url" ] && continue
                IDX_L=$((IDX_L + 1))
                printf "  ${CYAN}[%d] %s${R}\n  ${WHITE}%s${R}\n" "$IDX_L" "$_em" "$_url"
                if [ "$MODE" = "2" ]; then
                    _opt_url="$(printf '%s' "$_url" | sed -E "s|@[^:]+:|@${CF_OPT_HOST}:|")-CF%E4%BC%98%E9%80%89"
                    printf "  ${GREEN}[%d-CF优选] %s${R}\n" "$IDX_L" "$_opt_url"
                fi
            done < <(grep "^SHARE_LINK_ITEM=" "$PURE_RESULT_FILE")
        fi
    fi
    if grep -q "^CLASH_YAML_ITEM=" "$PURE_RESULT_FILE"; then
        printf "\n  ${CYAN}【Clash / Mihomo 节点配置（单行片段，可贴入已有配置 proxies）】：${R}\n"
        _mihomo_lines=()
        while IFS=$'\t' read -r _cem _cy; do
            [ -z "$_cy" ] && continue
            printf "  ${WHITE}%s${R}\n" "$_cy"
            _mihomo_lines+=("$_cy")
        done < <(grep "^CLASH_YAML_ITEM=" "$PURE_RESULT_FILE")
        emit_mihomo_base_yaml "mihomo-config.yaml" "${_mihomo_lines[@]}"
    fi
    if grep -q "^LOON_ITEM=" "$PURE_RESULT_FILE"; then
        printf "\n  ${CYAN}【Loon 原生节点配置（已适配 Xray v26 REALITY，直接贴入 [Proxy]）】：${R}\n"
        while IFS=$'\t' read -r _lem _ly; do
            [ -z "$_ly" ] && continue
            printf "  ${WHITE}%s${R}\n" "$_ly"
        done < <(grep "^LOON_ITEM=" "$PURE_RESULT_FILE")
    fi
    rm -f "$PURE_RESULT_FILE"
fi
if [ "$MODE" = "2" ]; then
    echo "------------------------------------------------------------------"
    echo "  【Cloudflare 后台 4 步检查清单（小白照着点）】："
    echo "  1. DNS 添加 A 记录: ${CF_DOMAIN} -> ${SERVER_IP}（务必开启小黄云 Proxied）"
    echo "  2. SSL/TLS 设为: Full（自签证书勿选 Flexible 或 Full Strict，防 525/526）"
    echo "  3. 云厂商安全组放行: TCP ${LISTEN_PORT}（CF 支持 443/2053/2083/2087/2096/8443）"
    echo "  4. 客户端优选提速: 仅改「地址(Address)」为优选 IP/域名，Host 与 SNI 保持 ${CF_DOMAIN} 不变"
fi
echo "------------------------------------------------------------------"
echo "  只读查看全部节点: bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh) 4"
echo "=================================================================="
