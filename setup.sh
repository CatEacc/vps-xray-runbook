#!/bin/bash
# ==============================================================================
# 生产级 VPS 一键部署与调优脚本 (CatEacc/vps-xray-runbook)
# 适用系统: Debian 11/12/13, Ubuntu 20.04/22.04/24.04 (AMD64 / ARM64)
# 核心版本: 3x-ui v3.13.0 | Xray-core v26.12.31 | Hysteria 2 (Latest)
# 八大模式:
#   1) VLESS + REALITY (XHTTP / Vision，回车默认 443，内置一键家宽落地/一键中转)
#   2) Cloudflare CDN 优选 (VLESS + XHTTP + TLS，回车默认 2053)
#   3) Hysteria 2 + 20000-50000 端口跳跃 (错开端口防冲突，可选一键中转家宽)
#   4) 纯系统底层内核调优模式 (不装任何代理面板)
#   5) 一键回滚系统底层调优
#   6) 一键只读导出所有节点链接、二维码与 SSH 面板隧道命令
#   7) 本机家宽 / 商宽 / 机房 IP 与环境只读快检
#   8) REALITY 优选 SNI 测速与域名四重体检 (纯只读，零改动筛域名)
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
if [ "$_EARLY_MODE" = "sni" ] || [ "$_EARLY_MODE" = "8" ]; then
    _IS_RO_SNI=1
fi
SCRIPT_TMPDIR=""
if [ "$_IS_RO_SNI" != "1" ]; then
    SCRIPT_TMPDIR=$(mktemp -d /tmp/xray-setup.XXXXXX)
fi
XUI_STOPPED_BY_SCRIPT=0
cleanup_on_exit() {
    local rc=$?
    if [ "$rc" -ne 0 ] && [ "${XUI_STOPPED_BY_SCRIPT:-0}" = "1" ]; then
        echo "[恢复] 检测到部署中途异常退出 (code=${rc})，正在自动拉起 x-ui 以防老客户断网..." >&2
        systemctl start x-ui 2>/dev/null || true
    fi
    if [ -n "${SCRIPT_TMPDIR:-}" ]; then
        rm -rf "$SCRIPT_TMPDIR"
    fi
}
trap cleanup_on_exit EXIT

XUI_VERSION="v3.13.0"
XRAY_VERSION="v26.12.31"
XRAY_VER_NUM="26.12.31"

if [ "$_IS_RO_SNI" != "1" ] && [ "$(id -u)" != "0" ]; then
    echo "[错误] 必须以 root 用户运行此脚本！请先执行 sudo -i"
    exit 1
fi

if [ "$_IS_RO_SNI" != "1" ] && ! command -v apt-get >/dev/null 2>&1; then
    echo "[提示] 检测到当前系统不是 Debian / Ubuntu（未找到 apt-get），3x-ui 面板版 (setup.sh) 仅支持 Debian / Ubuntu (systemd)。"
    if [ -f /etc/alpine-release ] || command -v apk >/dev/null 2>&1; then
        echo "  -> 检测到 Alpine Linux，请改用原生支持 Alpine (OpenRC) 的无面板纯内核版 pure.sh："
        echo "     bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)"
    fi
    exit 1
fi

if [ "$_IS_RO_SNI" = "1" ]; then
    SERVER_IP="${SERVER_IP:-YOUR_SERVER_IP}"
elif [ -z "${SERVER_IP:-}" ]; then
    SERVER_IP=$(curl -4fsSm 4 https://api.ipify.org 2>/dev/null || curl -4fsSm 4 https://ipv4.icanhazip.com 2>/dev/null || curl -6fsSm 4 https://api64.ipify.org 2>/dev/null || echo "YOUR_SERVER_IP")
fi
SERVER_IP=$(printf "%s" "$SERVER_IP" | tr -d '[:space:]')
[[ "$SERVER_IP" =~ ^[0-9a-fA-F.:]+$ ]] || SERVER_IP="YOUR_SERVER_IP"
OS_INFO=$(. /etc/os-release 2>/dev/null && echo "${PRETTY_NAME:-Linux}" || uname -s)
KERNEL_INFO=$(uname -r | cut -d'-' -f1)
ARCH_INFO=$(uname -m)
MEM_SHOW=$(LC_ALL=C free -m 2>/dev/null | awk '/^Mem:/ {print $2}')
MEM_SHOW="${MEM_SHOW:-0}"
BBR_STAT=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "unknown")
MPTCP_STAT=$(sysctl -n net.mptcp.enabled 2>/dev/null || echo "0")

# 256 色丝滑渐变配色
ESC="$(printf '\033')"
R="${ESC}[0m"
B="${ESC}[1m"
SKY="${ESC}[38;5;117m"
CYAN="${ESC}[38;5;51m"
GREEN="${ESC}[38;5;46m"
YELLOW="${ESC}[38;5;220m"
ORANGE="${ESC}[38;5;208m"
PINK="${ESC}[38;5;205m"
RED="${ESC}[38;5;196m"
WHITE="${ESC}[1;97m"
DIM="${ESC}[38;5;245m"
NC="${R}"

if [ "$_IS_RO_SNI" = "1" ]; then
    SCRIPT_VER="v1.5.2"
else
    SCRIPT_VER=$(curl -fsSm 2 https://api.github.com/repos/CatEacc/vps-xray-runbook/releases/latest 2>/dev/null | grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"]+"' | head -n 1 | cut -d'"' -f4 || true)
    SCRIPT_VER="${SCRIPT_VER:-v1.5.2}"
fi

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

svc_badge() {
    if systemctl is-active --quiet "$1" 2>/dev/null; then
        printf "${GREEN}● 运行中${R}"
    elif systemctl list-unit-files "${1}.service" 2>/dev/null | grep -q "^${1}\.service"; then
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

# ------------------------------------------------------------------------------
# 0. 交互菜单（也支持命令行传参: bash setup.sh [1-8|sni]）
# ------------------------------------------------------------------------------
MODE="${1:-${MODE:-}}"
SNI_QUERY_ARG="${2:-}"
if [ -z "$MODE" ]; then
    clear 2>/dev/null || true
    printf '\n'
    print_cateacc_logo
    printf '\n'
    printf "  ${CYAN}猫e/acc (CatEacc)${R} ${DIM}· VPS 生产级部署与调优脚本 ${YELLOW}${SCRIPT_VER}${R}\n"
    printf "  ${ESC}[38;2;241;91;181m──────────────────────────────────────────────────────────────────${R}\n"
    printf "  ${SKY}OS:${R}       ${GREEN}${OS_INFO} (${ARCH_INFO})${R}\n"
    printf "  ${SKY}Kernel:${R}   ${GREEN}${KERNEL_INFO}${R}  ${DIM}|${R}  ${SKY}BBR:${R} ${GREEN}${BBR_STAT}${R}  ${DIM}|${R}  ${SKY}MPTCP:${R} ${GREEN}${MPTCP_STAT}${R}\n"
    printf "  ${SKY}Memory:${R}   ${GREEN}${MEM_SHOW} MB${R}  ${DIM}|${R}  ${SKY}IP:${R} ${CYAN}${SERVER_IP}${R}\n"
    printf "  ${SKY}Status:${R}   3x-ui $(svc_badge x-ui)  ${DIM}|${R}  Hy2 $(svc_badge hysteria-server)  ${DIM}|${R}  ${PINK}Xray ${XRAY_VERSION}${R}\n"
    printf "  ${SKY}GitHub:${R}   ${CYAN}https://github.com/CatEacc/vps-xray-runbook${R}\n"
    printf "  ${SKY}Channel:${R}  ${CYAN}https://t.me/CatCryptoMaster${R}\n"
    printf "  ${ESC}[38;2;241;91;181m──────────────────────────────────────────────────────────────────${R}\n\n"
    printf "  ${WHITE}请选择部署方案：${R}\n"
    printf "  ${GREEN}[1]${R} ${WHITE}直连节点 / 家宽落地部署${R} ${CYAN}★ 推荐 · REALITY (XHTTP/Vision) / SS-2022 中转${R}\n"
    printf "      ${DIM}对齐 Project X 规范 (XHTTP / raw+Vision)，回车默认 443 可自选端口${R}\n"
    printf "  ${GREEN}[2]${R} ${WHITE}Cloudflare CDN 优选${R} ${YELLOW}· VLESS + XHTTP + TLS${R}\n"
    printf "      ${DIM}隐藏源站真实 IP、晚高峰兜底，回车默认 2053 可自选回源端口${R}\n"
    printf "  ${GREEN}[3]${R} ${WHITE}Hysteria 2 + 端口跳跃${R} ${PINK}· UDP 20000-50000 · 可选火蜥蜴混淆 / 中转家宽${R}\n"
    printf "      ${DIM}精品线 QUIC BBR / 廉价线 Brutal，默认 UDP 8443 错开 TCP 443${R}\n"
    printf "  ${GREEN}[4]${R} ${WHITE}纯系统底层内核调优模式${R} ${ORANGE}· 零代理面板${R}\n"
    printf "      ${DIM}仅部署 BBR / 按内存分档缓冲 / 1GB Swap / MPTCP 防护 / 默认封 TCP 25 / Fail2ban${R}\n"
    printf "  ${GREEN}[5]${R} ${WHITE}一键回滚系统底层调优${R} ${DIM}· 恢复原厂内核/日志/Swap 快照${R}\n"
    printf "  ${GREEN}[6]${R} ${WHITE}一键导出所有节点链接 & 面板访问命令${R} ${CYAN}· 只读${R}\n"
    printf "  ${GREEN}[7]${R} ${WHITE}本机家宽 / 商宽 / 机房 IP 与环境快检${R} ${SKY}· 只读 · 不测流媒体${R}\n"
    printf "  ${GREEN}[8]${R} ${WHITE}REALITY 优选 SNI 测速与域名四重体检${R} ${CYAN}· 只读 · 零改动筛域名${R}\n\n"
    read -rp "$(printf "${YELLOW}  请输入方案编号 [1-8] (回车默认 1，输入 0/q/exit 退出): ${R}")" MODE || MODE="1"
    check_exit_input "$MODE"
    MODE="${MODE:-1}"
fi

# 通用变量初始化
LISTEN_PORT="${LISTEN_PORT:-${PORT:-}}"
REALITY_SUBMODE="${REALITY_SUBMODE:-${SUBMODE:-1}}"   # 1=XHTTP+REALITY, 2=raw+Vision+REALITY, 3=家宽SS-2022落地
REALITY_SNI="addons.mozilla.org"
REALITY_SELF_STEAL="0"
CF_DOMAIN="cf.example.com"
CF_OPT_HOST="www.visa.com.hk"
CF_ORIGIN_GUARD="${CF_ORIGIN_GUARD:-n}"
CF_ECH_XMUX="${CF_ECH_XMUX:-n}"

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
        export DEBIAN_FRONTEND=noninteractive
        apt-get -o DPkg::Lock::Timeout=60 update -qq >/dev/null 2>&1 || true
        apt-get -o DPkg::Lock::Timeout=60 install -y -qq debian-keyring debian-archive-keyring apt-transport-https curl gnupg >/dev/null 2>&1 || true
        curl -1sLf --connect-timeout 10 --max-time 30 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
        curl -1sLf --connect-timeout 10 --max-time 30 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
        apt-get -o DPkg::Lock::Timeout=60 update -qq >/dev/null 2>&1 || true
        apt-get -o DPkg::Lock::Timeout=60 install -y -qq caddy >/dev/null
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
    systemctl enable caddy >/dev/null 2>&1 || true
    local ok=0
    if systemctl restart caddy; then
        for _ in $(seq 1 15); do
            if curl -fsSI --max-time 4 --resolve "${domain}:${backend_port}:127.0.0.1" "https://${domain}:${backend_port}" 2>/dev/null | grep -qiE '^HTTP/(2|1\.1) 200'; then
                ok=1
                break
            fi
            sleep 3
        done
    fi
    if [ "$ok" -ne 1 ]; then
        printf "  ${RED}[错误] Caddy 自动签发 %s 的 TLS 1.3 证书失败！请检查 80 端口是否放行及域名是否关闭 CF 小黄云。${R}\n" "$domain"
        journalctl -u caddy -n 20 --no-pager 2>/dev/null || true
        if [ -n "$caddy_bak" ] && [ -f "$caddy_bak" ]; then
            cp -a "$caddy_bak" "$caddyfile"
            systemctl restart caddy 2>/dev/null || true
            printf "  ${ORANGE}-> [恢复] 已还原原有 %s 配置。${R}\n" "$caddyfile"
        fi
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
        if nft -f /etc/nftables.d/reality-self-guard.nft >/dev/null 2>&1; then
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
HY2_BRUTAL="n"
HY2_OBFS="n"
ENABLE_RELAY="n"
RES_IP=""
RES_PORT=""
RES_SS_PASS=""
RES_WHITELIST_IP="${RES_WHITELIST_IP:-${WHITELIST_IP:-}}"

verify_reality_sni() {
    local target_sni="$1"
    if ! command -v python3 >/dev/null 2>&1; then
        return 0
    fi
    printf "  ${SKY}-> 正在对 ${WHITE}%s${SKY} 执行实时四重复检 (TLS 1.3+H2 / 非 CF / 无国内 CDN / 中国大陆可达)...${R}\n" "$target_sni"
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
    cn_note = "国内探针暂跳过"
    cn_warn = ""
    try:
        payload = json.dumps({
            "type": "http", "target": h, "locations": [{"country": "CN"}], "limit": 2,
            "measurementOptions": {"protocol": "HTTPS", "port": 443, "request": {"method": "HEAD", "path": "/"}}
        }).encode()
        req = urllib.request.Request("https://api.globalping.io/v1/measurements", data=payload,
            headers={"Content-Type": "application/json", "User-Agent": "CatEacc-SNI-Check/1.0"})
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
                cn_warn = "中国大陆探针超时未响应，疑似已被 GFW 阻断或国内无法访问！"
            elif finished:
                ok_cnt, cn_cdn_ip = 0, ""
                for item in finished:
                    rr = item.get("result", {})
                    if rr.get("status") == "finished" and rr.get("statusCode"):
                        ok_cnt += 1
                    rip = rr.get("resolvedAddress", "")
                    if rip and not cn_cdn_ip:
                        try:
                            cc = urllib.request.urlopen(f"https://ipinfo.io/{rip}/country", timeout=2.5).read().decode().strip()
                            if cc == "CN":
                                cn_cdn_ip = rip
                        except Exception:
                            pass
                if cn_cdn_ip:
                    cn_warn = f"中国大陆解析到境内 IP ({cn_cdn_ip})，存在国内 CDN，严禁用于 REALITY！"
                elif ok_cnt == 0:
                    cn_warn = f"中国大陆探针 0/{len(finished)} 可达，疑似已被 GFW 阻断或 SNI 封锁！"
                else:
                    cn_note = f"国内直连可达 {ok_cnt}/{len(finished)} | 无境内 CDN"
    except Exception:
        pass
    warns = []
    if ver != "TLSv1.3":
        warns.append(f"TLS={ver}(非TLSv1.3)")
    if alpn != "h2":
        warns.append(f"ALPN={alpn}(非h2)")
    if cdn in ("CF", "CloudFront"):
        warns.append(f"背后套了 {cdn} 免费公共 CDN，不建议用于 REALITY")
    if cn_warn:
        warns.append(cn_warn)
    cdn_desc = "纯源站(Direct)" if cdn == "Direct" else f"付费企业CDN({cdn})"
    if warns:
        print(f"WARN|{'; '.join(warns)} ({ver}+{alpn}, {rtt:.1f} ms)")
    else:
        print(f"OK|{ver} + {alpn} | {cdn_desc} | {cn_note} ({rtt:.1f} ms)")
except Exception as e:
    print(f"WARN|{e}")
CHKPY
) || true
    if [[ "$chk_out" == OK\|* ]]; then
        printf "  ${GREEN}-> [实时复检通过]${R} ${WHITE}%s${R}: ${GREEN}%s${R}\n" "$target_sni" "${chk_out#OK|}"
        return 0
    else
        printf "  ${RED}-> [实时复检警告]${R} ${WHITE}%s${R}: ${ORANGE}%s${R}\n" "$target_sni" "${chk_out#WARN|}"
        return 1
    fi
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

prompt_relay_target() {
    RES_PROTO="ss"
    RES_USER=""
    printf "\n  ${CYAN}─── 后端家宽 / 住宅代理中转对接方式 ───${R}\n"
    printf "  ${GREEN}[1]${R} ${WHITE}粘贴自建家宽 ss:// 分享链接${R} ${DIM}(自动解析 IP/端口/密钥，也支持直接输入 IP 手填)${R}\n"
    printf "  ${GREEN}[2]${R} ${WHITE}全自动远程部署家宽机并对接${R} ${PINK}★ 终极懒人版 · 填 SSH 账密自动装好并拉回凭据${R}\n"
    printf "  ${GREEN}[3]${R} ${WHITE}绑定第三方静态住宅代理（SOCKS5 / HTTP）${R} ${CYAN}· 填 IP:端口:账号:密码 · 支持同端口按客户独立分流${R}\n"
    read -rp "$(printf "  ${YELLOW}请选择对接方式 [1-3] (回车默认 1): ${R}")" RELAY_MODE
    RELAY_MODE="${RELAY_MODE:-1}"

    if [ "$RELAY_MODE" = "3" ]; then
        printf "  ${GREEN}[1]${R} SOCKS5  ${GREEN}[2]${R} HTTP\n"
        read -rp "$(printf "  ${SKY}-> 请选择住宅代理协议 [1-2] (回车默认 1 SOCKS5): ${R}")" PROXY_TYPE_PICK
        [ "${PROXY_TYPE_PICK:-1}" = "2" ] && RES_PROTO="http" || RES_PROTO="socks"
        read -rp "$(printf "  ${SKY}-> 请输入住宅代理 IP 或域名: ${R}")" RES_IP
        RES_IP=$(strip_brackets "$RES_IP")
        read -rp "$(printf "  ${SKY}-> 请输入住宅代理端口: ${R}")" RES_PORT
        RES_PORT=$(validate_port "${RES_PORT:-1080}" 1080)
        read -rp "$(printf "  ${SKY}-> 请输入住宅代理用户名（无认证直接回车）: ${R}")" RES_USER
        RES_USER=$(printf "%s" "$RES_USER" | tr -d '\r\n')
        if [ -n "$RES_USER" ]; then
            read -rp "$(printf "  ${SKY}-> 请输入住宅代理密码: ${R}")" RES_SS_PASS
            RES_SS_PASS=$(printf "%s" "$RES_SS_PASS" | tr -d '\r\n')
        else
            RES_SS_PASS=""
        fi
        printf "  ${GREEN}-> [已配置]${R} 第三方住宅出站: ${CYAN}%s://%s:%s${R}\n" "$RES_PROTO" "$RES_IP" "$RES_PORT"
        return 0
    fi

    if [ "$RELAY_MODE" = "2" ]; then
        read -rp "$(printf "  ${SKY}-> 后端家宽机 SSH IP: ${R}")" RES_SSH_IP
        RES_SSH_IP=$(strip_brackets "$RES_SSH_IP")
        read -rp "$(printf "  ${SKY}-> 后端家宽机 SSH 端口 (回车默认 22): ${R}")" RES_SSH_PORT
        RES_SSH_PORT=$(validate_port "${RES_SSH_PORT:-22}" 22)
        read -rsp "$(printf "  ${SKY}-> 后端家宽机 root 密码 (输入不回显，仅内存生效不落盘): ${R}")" RES_SSH_PASS
        echo ""
        local safe_src_ip=""
        if [[ "$SERVER_IP" =~ ^[0-9a-fA-F.:]+$ ]]; then
            safe_src_ip="$SERVER_IP"
        fi
        if [[ "$RES_SSH_IP" =~ ^[a-zA-Z0-9.:-]+$ ]] && [ -n "$RES_SSH_PASS" ]; then
            if ! command -v sshpass >/dev/null 2>&1; then
                printf "  ${DIM}-> 正在安装 sshpass 以进行自动化对接...${R}\n"
                export DEBIAN_FRONTEND=noninteractive
                apt-get -o DPkg::Lock::Timeout=60 update -qq && apt-get -o DPkg::Lock::Timeout=60 install -y -qq sshpass >/dev/null 2>&1 || true
            fi
            printf "  ${CYAN}-> 正在连接家宽机 %s:%s 自动部署 SS-2022 落地并添加本机白名单 (%s)...${R}\n" "$RES_SSH_IP" "$RES_SSH_PORT" "${safe_src_ip:-无}"
            local remote_out=""
            if command -v sshpass >/dev/null 2>&1; then
                remote_out=$(SSHPASS="$RES_SSH_PASS" sshpass -e ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=15 -p "$RES_SSH_PORT" "root@${RES_SSH_IP}" \
                    "tmp_s=\$(mktemp /tmp/res_setup.XXXXXX.sh) && trap 'rm -f \"\$tmp_s\"' EXIT && curl -fsSL --connect-timeout 15 --max-time 60 https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh -o \"\$tmp_s\" && AUTO_YES=1 SUBMODE=3 RES_WHITELIST_IP='${safe_src_ip}' bash \"\$tmp_s\" 1" 2>&1 || true)
            fi
            unset RES_SSH_PASS SSHPASS
            RES_IP=$(printf "%s\n" "$remote_out" | grep -oE 'SS_IP=[^[:space:]]+' | tail -n 1 | cut -d'=' -f2- || true)
            RES_PORT=$(printf "%s\n" "$remote_out" | grep -oE 'SS_PORT=[0-9]+' | tail -n 1 | cut -d'=' -f2- || true)
            RES_SS_PASS=$(printf "%s\n" "$remote_out" | grep -oE 'SS_PASS=[^[:space:]]+' | tail -n 1 | cut -d'=' -f2- || true)
            if [ -z "$RES_IP" ] || [ "$RES_IP" = "YOUR_SERVER_IP" ] || [ "$RES_IP" = "未知" ]; then
                RES_IP="$RES_SSH_IP"
            fi
            if [ -n "$RES_IP" ] && [ -n "$RES_PORT" ] && [ -n "$RES_SS_PASS" ]; then
                printf "  ${GREEN}-> [自动对接成功]${R} 家宽落地已就绪: ${CYAN}%s:%s${R} (已自动白名单放行本机 IP)\n" "$RES_IP" "$RES_PORT"
                return 0
            else
                printf "  ${ORANGE}-> [提示] 远程自动部署未能获取凭据（请检查密码/网络），自动切换为方式 1 手动粘贴：${R}\n"
            fi
        else
            unset RES_SSH_PASS SSHPASS
            printf "  ${ORANGE}-> [提示] IP 格式非法或密码为空，自动切换为方式 1：${R}\n"
        fi
    fi

    read -rp "$(printf "  ${YELLOW}-> 请粘贴家宽 ss:// 链接，或直接输入家宽机 IP: ${R}")" SS_OR_IP
    if [[ "$SS_OR_IP" == ss://* ]] && command -v python3 >/dev/null 2>&1; then
        local parsed
        parsed=$(SS_URI="$SS_OR_IP" python3 - << 'SSPY'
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
            printf "  ${GREEN}-> [解析成功]${R} 目标家宽: ${CYAN}%s:%s${R} ${DIM}(密钥已自动提取)${R}\n" "$RES_IP" "$RES_PORT"
            return 0
        else
            printf "  ${ORANGE}-> [提示] ss:// 链接解析失败，请改为分步输入：${R}\n"
            read -rp "$(printf "  ${SKY}-> 请输入后端家宽机 IP: ${R}")" RES_IP
            RES_IP=$(strip_brackets "$RES_IP")
        fi
    else
        RES_IP=$(strip_brackets "$SS_OR_IP")
    fi
    read -rp "$(printf "  ${SKY}-> 请输入后端家宽机 SS-2022 端口: ${R}")" RES_PORT
    RES_PORT=$(validate_port "${RES_PORT:-30001}" 30001)
    read -rp "$(printf "  ${SKY}-> 请输入后端家宽机 SS-2022 密钥 (Base64): ${R}")" RES_SS_PASS
    RES_SS_PASS=$(printf "%s" "$RES_SS_PASS" | tr -d '[:space:]')
}

case "$MODE" in
    1)
        if [ "${AUTO_YES:-0}" = "1" ]; then
            REALITY_SUBMODE="${SUBMODE:-${REALITY_SUBMODE:-2}}"
            if [ "$REALITY_SUBMODE" = "3" ]; then
                DEF_PORT=$((50001 + RANDOM % 10000))
                LISTEN_PORT=$(validate_port "${LISTEN_PORT:-${PORT:-$DEF_PORT}}" "$DEF_PORT")
                RES_WHITELIST_IP="${WHITELIST_IP:-${RES_WHITELIST_IP:-}}"
            else
                LISTEN_PORT=$(validate_port "${LISTEN_PORT:-${PORT:-443}}" 443)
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
                DEF_NODE_PRE="VLESS-Vision-REALITY"
                [ "$REALITY_SUBMODE" = "1" ] && DEF_NODE_PRE="VLESS-XHTTP-REALITY"
                NODE_PREFIX="${PREFIX:-${NODE_PREFIX:-$DEF_NODE_PRE}}"
                CLIENT_COUNT=$(validate_client_count "${CLIENTS:-${CLIENT_COUNT:-1}}")
                CLIENT_REMARKS="${REMARKS:-${CLIENT_REMARKS:-}}"
                ENABLE_RELAY="${ENABLE_RELAY:-n}"
            fi
            printf "  ${GREEN}[无交互模式]${R} MODE=1 SUBMODE=%s PORT=%s SNI=%s CLIENTS=%s\n" "$REALITY_SUBMODE" "$LISTEN_PORT" "$REALITY_SNI" "$CLIENT_COUNT"
        else
            echo ""
            printf "  ${CYAN}─── 方案 1 子模式选择 ───${R}\n"
            printf "  ${GREEN}[1]${R} ${WHITE}VLESS + XHTTP + REALITY${R} ${DIM}（RPRX 最新 H2/XMUX，适合新版 v2rayN/v2rayNG）${R}\n"
            printf "  ${GREEN}[2]${R} ${WHITE}VLESS + raw + REALITY + Vision${R} ${CYAN}（全客户端通吃，极低延迟）${R}\n"
            printf "  ${GREEN}[3]${R} ${WHITE}设为【海外住宅家宽落地机】${R} ${PINK}（随机高位端口 SS-2022，供优化机一键中转）${R}\n"
            read -rp "$(printf "  ${YELLOW}请选择子模式 [1-3] (回车默认 1，输入 0/q/exit 退出): ${R}")" REALITY_SUBMODE || REALITY_SUBMODE="1"
            check_exit_input "$REALITY_SUBMODE"
            REALITY_SUBMODE="${REALITY_SUBMODE:-1}"

            if [ "$REALITY_SUBMODE" = "3" ]; then
                DEF_PORT=$((50001 + RANDOM % 10000))
                read -rp "$(printf "  ${YELLOW}请输入家宽落地 SS-2022 监听端口 (回车默认随机高位端口 ${CYAN}${DEF_PORT}${YELLOW}): ${R}")" LISTEN_PORT || LISTEN_PORT="$DEF_PORT"
                check_exit_input "$LISTEN_PORT"
                LISTEN_PORT=$(validate_port "${LISTEN_PORT:-$DEF_PORT}" "$DEF_PORT")
                read -rp "$(printf "  ${YELLOW}请输入允许连入的前置优化机 IP（留空则不设白名单，多个用逗号分隔）: ${R}")" RES_WHITELIST_IP || RES_WHITELIST_IP=""
            else
                read -rp "$(printf "  ${YELLOW}请输入 REALITY 监听端口 (回车默认 443，也可手动输入如 8443): ${R}")" LISTEN_PORT || LISTEN_PORT="443"
                check_exit_input "$LISTEN_PORT"
                LISTEN_PORT=$(validate_port "${LISTEN_PORT:-443}" 443)
                printf "\n  ${CYAN}─── 请选择 REALITY 回落目标域名 (SNI) ───${R}\n"
                printf "  ${GREEN}[1]${R} ${WHITE}按机房地区自动测速优选${R} ${ORANGE}★ 推荐：本土 5 站 + 全球兜底池 + 选后自动实时复检${R}\n"
                printf "  ${GREEN}[2]${R} ${WHITE}addons.mozilla.org${R}     ${DIM}（免测默认：Firefox 扩展商店 · 纯海外无国内 CDN）${R}\n"
                printf "  ${GREEN}[3]${R} ${WHITE}www.python.org${R}         ${DIM}（免测默认：Python 官网 · 非 CF 国内直连可达）${R}\n"
                printf "  ${GREEN}[4]${R} ${WHITE}手动输入自定义域名${R}     ${DIM}（自动四重体检 TLS 1.3+H2 / 非 CF / 国内 CDN / 是否被墙）${R}\n"
                printf "  ${GREEN}[5]${R} ${WHITE}偷自己域名（Caddy 自动建站）${R} ${CYAN}★ 零 ASN 差异：需自有域名灰云解析本机 + 80 端口空闲${R}\n"
                read -rp "$(printf "  ${YELLOW}请输入选项 [1-5] (回车默认 1): ${R}")" SNI_OPT || SNI_OPT="1"
                case "${SNI_OPT:-1}" in
                    1)
                        if run_sni_speedtest_table; then
                            echo ""
                            read -rp "$(printf "  ${YELLOW}-> 请选择编号 [1-${#SNI_ARR[@]}] (回车默认 1): ${R}")" PICK_IDX || PICK_IDX="1"
                            PICK_IDX="${PICK_IDX:-1}"
                            if [[ "$PICK_IDX" =~ ^[0-9]+$ ]] && [ "$PICK_IDX" -ge 1 ] && [ "$PICK_IDX" -le "${#SNI_ARR[@]}" ]; then
                                REALITY_SNI="${SNI_ARR[$((PICK_IDX - 1))]}"
                            else
                                REALITY_SNI="${SNI_ARR[0]}"
                            fi
                            printf "  ${ORANGE}-> 已选定目标 SNI: ${WHITE}%s${R}\n" "$REALITY_SNI"
                            verify_reality_sni "$REALITY_SNI" || true
                        else
                            printf "  ${ORANGE}-> [提示] 测速未命中或尚未安装 python3，自动回退 addons.mozilla.org${R}\n"
                            REALITY_SNI="addons.mozilla.org"
                        fi
                        ;;
                    2) REALITY_SNI="addons.mozilla.org" ;;
                    3) REALITY_SNI="www.python.org" ;;
                    4)
                        read -rp "$(printf "  ${YELLOW}-> 请输入自定义目标域名 (如 www.example.com): ${R}")" SNI_CUSTOM || SNI_CUSTOM=""
                        REALITY_SNI=$(clean_domain "${SNI_CUSTOM:-addons.mozilla.org}")
                        if [[ ! "$REALITY_SNI" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                            printf "  ${ORANGE}-> [提示] 域名格式异常，已回退 addons.mozilla.org${R}\n"
                            REALITY_SNI="addons.mozilla.org"
                        fi
                        verify_reality_sni "$REALITY_SNI" || true
                        ;;
                    5)
                        read -rp "$(printf "  ${YELLOW}-> 请输入已灰云解析到本机的自有域名 (如 self.example.com): ${R}")" SNI_SELF || SNI_SELF=""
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
                DEF_NODE_PRE="VLESS-Vision-REALITY"
                [ "$REALITY_SUBMODE" = "1" ] && DEF_NODE_PRE="VLESS-XHTTP-REALITY"
                prompt_multi_clients "$DEF_NODE_PRE"
                read -rp "$(printf "  ${YELLOW}是否给这批新客户绑定后端家宽 / 住宅代理落地？[y/N]: ${R}")" ENABLE_RELAY || ENABLE_RELAY="n"
                ENABLE_RELAY="${ENABLE_RELAY:-n}"
                if [[ "$ENABLE_RELAY" =~ ^[Yy]$ ]]; then
                    prompt_relay_target
                fi
            fi
        fi
        ;;
    2)
        if [ "${AUTO_YES:-0}" = "1" ]; then
            LISTEN_PORT=$(validate_port "${LISTEN_PORT:-${PORT:-2053}}" 2053)
            CF_DOMAIN=$(clean_domain "${CF_DOMAIN:-cf.example.com}")
            if [[ ! "$CF_DOMAIN" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                echo "[错误] Cloudflare 域名格式非法: ${CF_DOMAIN}" >&2
                exit 1
            fi
            CF_OPT_HOST="${CF_OPT_HOST:-www.visa.com.hk}"
            CF_ORIGIN_GUARD="${CF_ORIGIN_GUARD:-n}"
            CF_ECH_XMUX="${CF_ECH_XMUX:-n}"
            NODE_PREFIX="${PREFIX:-${NODE_PREFIX:-CF-VLESS-XHTTP-TLS}}"
            CLIENT_COUNT=$(validate_client_count "${CLIENTS:-${CLIENT_COUNT:-1}}")
            CLIENT_REMARKS="${REMARKS:-${CLIENT_REMARKS:-}}"
            ENABLE_RELAY="${ENABLE_RELAY:-n}"
        else
        read -rp "$(printf "  ${YELLOW}请输入 Cloudflare 回源端口 (回车默认 2053，支持 443/2053/2083/2087/2096/8443): ${R}")" LISTEN_PORT
        check_exit_input "$LISTEN_PORT"
        LISTEN_PORT=$(validate_port "${LISTEN_PORT:-2053}" 2053)
        case "$LISTEN_PORT" in
            443|2053|2083|2087|2096|8443) ;;
            *) printf "  ${ORANGE}-> [警告] 端口 %s 不在 Cloudflare 免费版 HTTPS 端口列表 (443/2053/2083/2087/2096/8443) 中，开启小黄云将无法回源！${R}\n" "$LISTEN_PORT" ;;
        esac
        read -rp "$(printf "  ${YELLOW}请输入 Cloudflare CDN 域名 (如 cf.example.com): ${R}")" CF_IN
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
        read -rp "$(printf "  ${YELLOW}是否给这批新客户绑定后端家宽 / 住宅代理落地？[y/N]: ${R}")" ENABLE_RELAY
        ENABLE_RELAY="${ENABLE_RELAY:-n}"
        if [[ "$ENABLE_RELAY" =~ ^[Yy]$ ]]; then
            prompt_relay_target
        fi
        fi
        ;;
    3)
        if [ "${AUTO_YES:-0}" = "1" ]; then
            LISTEN_PORT=$(validate_port "${LISTEN_PORT:-${PORT:-8443}}" 8443)
            HY2_SNI=$(clean_domain "${SNI:-${HY2_SNI:-addons.mozilla.org}}")
            if [[ ! "$HY2_SNI" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
                printf "  ${ORANGE}-> [提示] HY2_SNI 域名格式非法 (%s)，自动回退 addons.mozilla.org${R}\n" "$HY2_SNI"
                HY2_SNI="addons.mozilla.org"
            fi
            HY2_BRUTAL="${HY2_BRUTAL:-n}"
            HY2_OBFS="${HY2_OBFS:-n}"
            NODE_PREFIX="${PREFIX:-${NODE_PREFIX:-Hy2-PortHopping}}"
            CLIENT_COUNT=$(validate_client_count "${CLIENTS:-${CLIENT_COUNT:-1}}")
            CLIENT_REMARKS="${REMARKS:-${CLIENT_REMARKS:-}}"
            ENABLE_RELAY="${ENABLE_RELAY:-n}"
        else
        read -rp "$(printf "  ${YELLOW}请输入 Hysteria 2 本地 UDP 监听端口 (回车默认 8443 以错开 TCP 443，也可填 443): ${R}")" LISTEN_PORT
        LISTEN_PORT=$(validate_port "${LISTEN_PORT:-8443}" 8443)
        HY2_SNI_DEFAULT=$(python3 -c "import sqlite3,json,os; db='/etc/x-ui/x-ui.db'; con=sqlite3.connect(db) if os.path.exists(db) else None; rows=con.execute('SELECT stream_settings FROM inbounds WHERE enable=1 ORDER BY id DESC').fetchall() if con else []; print(next((n for (r,) in rows for n in (json.loads(r or '{}').get('realitySettings',{}).get('serverNames') or []) if n), ''))" 2>/dev/null || true)
        if [ -n "$HY2_SNI_DEFAULT" ]; then
            printf "  ${CYAN}提示：建议 Hysteria 2 伪装域名与本机 VLESS REALITY 保持一致（避免烂大街的 www.bing.com，同 IP 对外站点更统一）。${R}\n"
            read -rp "$(printf "  ${YELLOW}请输入 Hysteria 2 伪装域名 / SNI (回车自动沿用本机 VLESS SNI: %s，也可自定义): ${R}" "$HY2_SNI_DEFAULT")" HY2_SNI_IN
            HY2_SNI=$(clean_domain "${HY2_SNI_IN:-$HY2_SNI_DEFAULT}")
        else
            printf "  ${CYAN}提示：建议选用正规大站作为 Hysteria 2 伪装域名（避免烂大街的 www.bing.com；若后续再搭 VLESS 建议保持同一 SNI）。${R}\n"
            read -rp "$(printf "  ${YELLOW}请输入 Hysteria 2 伪装域名 / SNI (回车默认 addons.mozilla.org，也可自定义): ${R}")" HY2_SNI_IN
            HY2_SNI=$(clean_domain "${HY2_SNI_IN:-addons.mozilla.org}")
        fi
        if [[ ! "$HY2_SNI" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]]; then
            printf "  ${ORANGE}-> [提示] 域名格式异常，自动回退 %s${R}\n" "${HY2_SNI_DEFAULT:-addons.mozilla.org}"
            HY2_SNI="${HY2_SNI_DEFAULT:-addons.mozilla.org}"
        fi
        printf "  ${GREEN}-> 已选定 Hysteria 2 伪装 SNI:${R} ${WHITE}%s${R}\n" "$HY2_SNI"
        read -rp "$(printf "  ${YELLOW}是否为廉价高丢包线路开启 Brutal？(CN2/9929 精品线强烈选 n) [y/N]: ${R}")" HY2_BRUTAL
        HY2_BRUTAL="${HY2_BRUTAL:-n}"
        printf "  ${CYAN}提示：标准 HTTP/3 (QUIC) + 端口跳跃已足够隐蔽；仅当确认当地运营商专门封禁 QUIC 握手时再开启火蜥蜴混淆（开启后变为随机乱码 UDP，部分宽带可能反而触发 UDP QoS 限速）。${R}\n"
        read -rp "$(printf "  ${YELLOW}是否开启火蜥蜴混淆 (obfs: salamander)？(常规线路建议直接回车选 n) [y/N]: ${R}")" HY2_OBFS
        HY2_OBFS="${HY2_OBFS:-n}"
        prompt_multi_clients "Hy2-PortHopping"
        read -rp "$(printf "  ${YELLOW}是否一键中转到后端家宽 / 住宅代理？[y/N]: ${R}")" ENABLE_RELAY
        ENABLE_RELAY="${ENABLE_RELAY:-n}"
        if [[ "$ENABLE_RELAY" =~ ^[Yy]$ ]]; then
            prompt_relay_target
        fi
        fi
        ;;
    4)
        ;;
    5|rollback)
        BACKUP_DIR="/var/backups/vps-xray-tuning"
        if [ ! -f "${BACKUP_DIR}/snapshot.done" ]; then
            echo "  [错误] 未检测到本脚本创建的调优快照 (${BACKUP_DIR}/snapshot.done)，已中止回滚以防误删系统原有配置。"
            exit 1
        fi
        echo ""
        printf "  ${YELLOW}即将撤销本脚本写入的底层内核/日志/Fail2ban/Swap 调优（不影响 3x-ui/Xray/Hy2 节点）。${R}\n"
        read -rp "确认执行一键回滚还原？[y/N]: " DO_RB
        if [[ ! "${DO_RB:-n}" =~ ^[Yy]$ ]]; then
            echo "  已取消回滚。"
            exit 0
        fi
        rm -f /etc/sysctl.d/99-zzz-proxy-tuning.conf /etc/modules-load.d/99-proxy.conf
        if [ -f "${BACKUP_DIR}/sysctl_orig.conf" ]; then
            while IFS='=' read -r k v; do
                [ -n "${k:-}" ] && sysctl -w "$(echo "$k" | xargs)=$(echo "$v" | xargs)" >/dev/null 2>&1 || true
            done < "${BACKUP_DIR}/sysctl_orig.conf"
        fi
        sysctl --system >/dev/null 2>&1 || true
        rm -f /etc/systemd/journald.conf.d/99-vps-limit.conf
        if [ -f "${BACKUP_DIR}/journald.conf.bak" ]; then
            cp -a "${BACKUP_DIR}/journald.conf.bak" /etc/systemd/journald.conf
        fi
        systemctl restart systemd-journald 2>/dev/null || true
        if [ -f "${BACKUP_DIR}/99-nofile.conf.bak" ]; then
            cp -a "${BACKUP_DIR}/99-nofile.conf.bak" /etc/security/limits.d/99-nofile.conf
        else
            rm -f /etc/security/limits.d/99-nofile.conf
        fi
        if [ -f "${BACKUP_DIR}/jail.local.bak" ]; then
            cp -a "${BACKUP_DIR}/jail.local.bak" /etc/fail2ban/jail.local
            systemctl restart fail2ban 2>/dev/null || true
        elif [ -f /etc/fail2ban/jail.local ] && [ -f "${BACKUP_DIR}/snapshot.done" ]; then
            rm -f /etc/fail2ban/jail.local
            systemctl restart fail2ban 2>/dev/null || true
        fi
        if [ -f "${BACKUP_DIR}/swap_created_by_script" ] && [ -f /swapfile ]; then
            swapoff /swapfile 2>/dev/null || true
            safe_sed_i '\|^[[:space:]]*/swapfile[[:space:]]|d' /etc/fstab
            rm -f /swapfile "${BACKUP_DIR}/swap_created_by_script"
        fi
        if [ -s "${BACKUP_DIR}/apt_units.orig" ]; then
            while IFS= read -r u; do
                [ -n "$u" ] && systemctl enable --now "$u" 2>/dev/null || true
            done < "${BACKUP_DIR}/apt_units.orig"
        fi
        echo "  [完成] 已恢复系统底层调优原厂快照 (拥塞控制: $(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo N/A))"
        exit 0
        ;;
    6|links)
        echo ""
        command -v python3 >/dev/null 2>&1 || { echo "  [提示] 当前系统缺少 python3，请先执行 apt-get update && apt-get install -y python3"; exit 1; }
        mkdir -p /run/sshd 2>/dev/null || true
        SSH_PORT_SHOW=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2; exit}' )
        SSH_PORT_SHOW="${SSH_PORT_SHOW:-22}"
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
        SERVER_IP="$SERVER_IP" SERVER_IPV6="$SERVER_IPV6" EXPORT_V6="$EXPORT_V6" SSH_PORT_SHOW="$SSH_PORT_SHOW" python3 - << 'EXPPY'
import sqlite3, json, os, subprocess, urllib.parse, base64, shutil

def print_qr(url):
    if shutil.which('qrencode') and url:
        try:
            subprocess.run(['qrencode', '-t', 'ANSIUTF8', '-m', '1', url], check=False)
        except Exception:
            pass

server_ip = os.environ.get('SERVER_IP', 'YOUR_SERVER_IP')
server_ipv6 = os.environ.get('SERVER_IPV6', '').strip()
export_v6 = (os.environ.get('EXPORT_V6', 'n').lower() in ('y', '1', 'yes', 'true') and bool(server_ipv6) and ':' not in server_ip)
uri_ip = f"[{server_ip}]" if ":" in server_ip and not server_ip.startswith("[") else server_ip
ssh_port = os.environ.get('SSH_PORT_SHOW', '22')
db_path = '/etc/x-ui/x-ui.db'

print("==================================================================")
print("  【节点分享链接一键导出】")
print("==================================================================")
found = 0
if os.path.exists(db_path):
    conn = sqlite3.connect(db_path)
    c = conn.cursor()
    for remark, port, proto, s_str, st_str, enable in c.execute(
        "SELECT remark, port, protocol, settings, stream_settings, enable FROM inbounds"
    ).fetchall():
        if not enable or proto == 'socks':
            continue
        s = json.loads(s_str or '{}')
        st = json.loads(st_str or '{}')
        if proto == 'vless':
            clients = [cl for cl in s.get('clients', []) if cl.get('enable', True)]
            if not clients:
                continue
            net = st.get('network', 'tcp')
            sec = st.get('security', 'none')
            for idx_c, cl in enumerate(clients):
                u = cl.get('id', '')
                flow = cl.get('flow', '')
                label = remark if len(clients) == 1 else f"{remark}-{cl.get('email') or idx_c+1}"
                r_enc = urllib.parse.quote(label or f'VLESS-{port}')
                if sec == 'reality':
                    rs = st.get('realitySettings', {})
                    rs_set = rs.get('settings', {})
                    pbk = rs_set.get('publicKey', '')
                    pqv = rs_set.get('mldsa65Verify', '')
                    sni = (rs.get('serverNames') or ['addons.mozilla.org'])[0]
                    sid = (rs.get('shortIds') or [''])[0]
                    pq_str = f"&pqv={urllib.parse.quote(pqv, safe='')}" if pqv else ""
                    if net == 'xhttp':
                        xh = st.get('xhttpSettings', {})
                        path = urllib.parse.quote(xh.get('path', '/vless-xhttp'), safe='')
                        xmode = xh.get('mode', 'auto')
                        link = f"vless://{u}@{uri_ip}:{port}?type=xhttp&path={path}&mode={xmode}&security=reality&pbk={pbk}&fp=chrome&sni={sni}&sid={sid}&spx=%2F{pq_str}#{r_enc}"
                    else:
                        fl = f"&flow={flow}" if flow else ""
                        link = f"vless://{u}@{uri_ip}:{port}?type=tcp&security=reality&pbk={pbk}&fp=chrome&sni={sni}&sid={sid}&spx=%2F{fl}{pq_str}#{r_enc}"
                    print(f"  [{label}] {link}")
                    lb_raw = label or f'VLESS-{port}'
                    j_lb = json.dumps(lb_raw, ensure_ascii=False)
                    j_lb_v6 = json.dumps(f"{lb_raw}-v6备用入口", ensure_ascii=False)
                    loon_nm = lb_raw.replace('=', '-').replace(',', '-')
                    if net == 'xhttp':
                        xh_c = st.get('xhttpSettings', {})
                        xh_p = json.dumps(xh_c.get('path', '/vless-xhttp'), ensure_ascii=False)
                        xh_m = json.dumps(xh_c.get('mode', 'auto'), ensure_ascii=False)
                        clash_extra = f", network: xhttp, xhttp-opts: {{path: {xh_p}, mode: {xh_m}}}"
                    else:
                        clash_extra = f", flow: {flow}" if flow else ""
                    print(f'    [Clash/Mihomo] - {{name: {j_lb}, type: vless, server: "{server_ip}", port: {port}, uuid: "{u}", udp: true, tls: true{clash_extra}, servername: "{sni}", reality-opts: {{public-key: "{pbk}", short-id: "{sid}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}')
                    if net != 'xhttp':
                        fl_l = f", flow={flow}" if flow else ""
                        print(f'    [Loon] {loon_nm} = VLESS, {server_ip}, {port}, "{u}", transport=tcp{fl_l}, public-key="{pbk}", short-id={sid}, over-tls=true, sni={sni}, tls-profile=chrome147, udp=true')
                    print_qr(link)
                    if export_v6:
                        link_v6 = link.replace(f"@{uri_ip}:{port}?", f"@[{server_ipv6}]:{port}?", 1) + "-v6%E5%A4%87%E7%94%A8%E5%85%A5%E5%8F%A3"
                        print(f"  [{label}-v6备用入口] {link_v6}")
                        print(f'    [Clash/Mihomo] - {{name: {j_lb_v6}, type: vless, server: "{server_ipv6}", port: {port}, uuid: "{u}", udp: true, tls: true{clash_extra}, servername: "{sni}", reality-opts: {{public-key: "{pbk}", short-id: "{sid}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}')
                        if net != 'xhttp':
                            fl_l = f", flow={flow}" if flow else ""
                            print(f'    [Loon] {loon_nm}-v6备用入口 = VLESS, {server_ipv6}, {port}, "{u}", transport=tcp{fl_l}, public-key="{pbk}", short-id={sid}, over-tls=true, sni={sni}, tls-profile=chrome147, udp=true')
                    found += 1
                elif sec == 'tls':
                    sni = st.get('tlsSettings', {}).get('serverName', server_ip)
                    if net == 'xhttp':
                        xh = st.get('xhttpSettings', {})
                        path = urllib.parse.quote(xh.get('path', '/vless-xhttp'), safe='')
                        xmode = xh.get('mode', 'packet-up')
                        link = f"vless://{u}@{sni}:{port}?type=xhttp&path={path}&mode={xmode}&host={sni}&security=tls&sni={sni}&alpn=h2&fp=chrome#{r_enc}"
                    else:
                        path = urllib.parse.quote(st.get('wsSettings', {}).get('path', '/'), safe='')
                        link = f"vless://{u}@{sni}:{port}?type={net}&path={path}&host={sni}&security=tls&sni={sni}&fp=chrome#{r_enc}"
                    print(f"  [{label}] {link}")
                    print_qr(link)
                    if port in (443, 2053, 2083, 2087, 2096, 8443) and sni and sni != server_ip:
                        opt_link = link.replace(f"@{sni}:{port}?", f"@www.visa.com.hk:{port}?", 1) + "-CF%E4%BC%98%E9%80%89"
                        print(f"  [{label}-CF优选] {opt_link}")
                    found += 1
        elif proto == 'shadowsocks':
            method = s.get('method', '')
            pwd = s.get('password', '')
            if method and pwd:
                if method.startswith('2022-blake3-'):
                    ss_cls = [cl for cl in (s.get('clients') or []) if cl.get('enable', True) and cl.get('password')]
                    if ss_cls:
                        for idx_c, cl in enumerate(ss_cls):
                            full_pwd = f"{pwd}:{cl['password']}"
                            lbl = remark if len(ss_cls) == 1 else f"{remark}-{cl.get('email') or idx_c+1}"
                            cred = base64.urlsafe_b64encode(f"{method}:{full_pwd}".encode()).decode().rstrip('=')
                            print(f"  [{lbl}] ss://{cred}@{uri_ip}:{port}#{urllib.parse.quote(lbl or f'SS-{port}')}")
                            j_rk = json.dumps(lbl or f'SS-{port}', ensure_ascii=False)
                            print(f'    [Clash/Mihomo] - {{name: {j_rk}, type: ss, server: "{server_ip}", port: {port}, cipher: "{method}", password: {json.dumps(full_pwd, ensure_ascii=False)}, udp: true}}')
                            print(f"    (家宽中转参数: IP={server_ip} | PORT={port} | PASS={full_pwd})")
                            found += 1
                    else:
                        print(f"  [警告] [{remark}] (端口 {port}) 为 SS-2022 入站但无启用客户端，3x-ui v3.12+ 会自动注入 /locked 拒连！请添加启用客户端并使用 服务器密码:客户端密码。")
                else:
                    cred = base64.urlsafe_b64encode(f"{method}:{pwd}".encode()).decode().rstrip('=')
                    print(f"  [{remark}] ss://{cred}@{uri_ip}:{port}#{urllib.parse.quote(remark or f'SS-{port}')}")
                    j_rk = json.dumps(remark or f'SS-{port}', ensure_ascii=False)
                    print(f'    [Clash/Mihomo] - {{name: {j_rk}, type: ss, server: "{server_ip}", port: {port}, cipher: "{method}", password: {json.dumps(pwd, ensure_ascii=False)}, udp: true}}')
                    print(f"    (家宽中转参数: IP={server_ip} | PORT={port} | PASS={pwd})")
                    found += 1

    kv = dict(c.execute("SELECT key, value FROM settings WHERE key IN ('webPort','webBasePath','webListen','webCertFile')").fetchall())
    u_row = c.execute("SELECT username FROM users LIMIT 1").fetchone()
    panel_user = u_row[0].strip() if (u_row and u_row[0]) else "admin"
    conn.close()
else:
    kv = {}
    panel_user = "admin"

if os.path.exists('/etc/hysteria/config.yaml'):
    hy_port = '8443'
    hy_pass = ''
    hy_userpass = []
    hy_obfs_pass = ''
    hy_sni = ''
    section = ''
    in_userpass = False
    for line in open('/etc/hysteria/config.yaml', encoding='utf-8', errors='ignore'):
        if line and not line[0].isspace():
            section = line.split(':', 1)[0].strip()
            in_userpass = False
        ls = line.strip()
        if not ls or ls.startswith('#'):
            continue
        if ls.startswith('listen:'):
            hy_port = ls.split('#', 1)[0].rsplit(':', 1)[-1].strip().strip('"').strip("'")
        elif section == 'auth' and ls.startswith('userpass:'):
            in_userpass = True
        elif section == 'auth' and in_userpass:
            indent = len(line) - len(line.lstrip(' '))
            if indent >= 4 and ':' in ls:
                u_k, u_v = ls.split(':', 1)
                u_k = u_k.strip().strip('"').strip("'")
                u_v = u_v.split('#', 1)[0].strip().strip('"').strip("'")
                if u_k and u_v:
                    hy_userpass.append((u_k, u_v))
            elif indent <= 2:
                in_userpass = False
        elif ls.startswith('password:'):
            val = ls.split('#', 1)[0].split(':', 1)[1].strip().strip('"').strip("'")
            if section == 'obfs':
                hy_obfs_pass = val
            elif section == 'auth' and not hy_pass:
                hy_pass = val
        elif ls.startswith('url:') and '://' in ls:
            hy_sni = ls.split('://', 1)[1].split('/', 1)[0].strip().strip('"').strip("'")
    pin = ''
    if os.path.exists('/etc/hysteria/server.crt'):
        try:
            pin = subprocess.check_output(
                ['openssl', 'x509', '-in', '/etc/hysteria/server.crt', '-noout', '-sha256', '-fingerprint'],
                text=True
            ).split('=', 1)[1].strip()
        except Exception:
            pass
        if not hy_sni:
            try:
                subj = subprocess.check_output(
                    ['openssl', 'x509', '-in', '/etc/hysteria/server.crt', '-noout', '-subject'],
                    text=True
                )
                if 'CN' in subj:
                    hy_sni = subj.split('CN', 1)[1].split('=', 1)[1].split(',', 1)[0].strip()
            except Exception:
                pass
    hy_sni = hy_sni or 'addons.mozilla.org'
    hy_entries = [(f"Hysteria2-{uk}", f"{uk}:{uv}") for uk, uv in hy_userpass] if hy_userpass else ([("Hysteria2-PortHopping", hy_pass)] if hy_pass else [])
    if hy_entries:
        # 自签证书需 insecure=1 / skip-cert-verify: true 跳过 CA 链校验，同时保留 pinSHA256 / fingerprint 严格锁定指纹
        obfs_q = f"&obfs=salamander&obfs-password={urllib.parse.quote(hy_obfs_pass, safe='')}" if hy_obfs_pass else ""
        obfs_clash = f', obfs: salamander, obfs-password: {json.dumps(hy_obfs_pass, ensure_ascii=False)}' if hy_obfs_pass else ""
        fp_part = f', fingerprint: "{pin}"' if pin else ''
        for hy_label, hy_cred in hy_entries:
            if ':' in hy_cred and hy_userpass:
                u_part, p_part = hy_cred.split(':', 1)
                auth_uri = f"{urllib.parse.quote(u_part, safe='')}:{urllib.parse.quote(p_part, safe='')}"
            else:
                auth_uri = urllib.parse.quote(hy_cred, safe='')
            hy_url = f"hysteria2://{auth_uri}@{uri_ip}:{hy_port}?insecure=1&sni={hy_sni}&pinSHA256={pin}&mport=20000-50000{obfs_q}#{urllib.parse.quote(hy_label, safe='')}"
            print(f"  [{hy_label}] {hy_url}")
            print(f'    [Clash/Mihomo] - {{name: {json.dumps(hy_label, ensure_ascii=False)}, type: hysteria2, server: "{server_ip}", port: {hy_port}, password: {json.dumps(hy_cred, ensure_ascii=False)}, ports: "20000-50000", sni: "{hy_sni}"{fp_part}{obfs_clash}, skip-cert-verify: true}}')
            if len(hy_entries) <= 3:
                print_qr(hy_url)
            if export_v6:
                hy_url_v6 = hy_url.replace(f"@{uri_ip}:{hy_port}?", f"@[{server_ipv6}]:{hy_port}?", 1) + "-v6%E5%A4%87%E7%94%A8%E5%85%A5%E5%8F%A3"
                print(f"  [{hy_label}-v6备用入口] {hy_url_v6}")
                print(f'    [Clash/Mihomo] - {{name: {json.dumps(hy_label + "-v6备用入口", ensure_ascii=False)}, type: hysteria2, server: "{server_ipv6}", port: {hy_port}, password: {json.dumps(hy_cred, ensure_ascii=False)}, ports: "20000-50000", sni: "{hy_sni}"{fp_part}{obfs_clash}, skip-cert-verify: true}}')
            found += 1

if not found:
    print("  (当前未检测到已启用的节点)")

if kv:
    wport = kv.get('webPort', '54321').strip()
    wbase = kv.get('webBasePath', '/').strip()
    if not wbase.startswith('/'):
        wbase = '/' + wbase
    scheme = 'https' if kv.get('webCertFile', '').strip() else 'http'
    p_flag = f"-p {ssh_port} " if ssh_port != '22' else ""
    Y, G, C, O, W, D, N = "\033[1;33m", "\033[1;32m", "\033[1;36m", "\033[38;5;208m", "\033[1;97m", "\033[38;5;245m", "\033[0m"
    print("")
    print(f"{Y}=================================================================={N}")
    print(f"  {Y}【3x-ui 面板安全访问指南】{N} {O}(已锁死 127.0.0.1:{wport}，公网直连会拒绝访问属正常！){N}")
    print(f"{Y}=================================================================={N}")
    print(f"  {W}第 1 步：{N}在{O}【自己电脑】{N}按 Win+R 输 cmd 回车（Mac 开终端，{O}千万别在 VPS 里敲！{N}），复制运行：")
    print("")
    print(f"  {G}ssh {p_flag}-L {wport}:127.0.0.1:{wport} root@{server_ip}{N}")
    print("")
    print(f"  {D}（提示：输入 VPS root 密码时屏幕不显示字符属正常，输完回车；登录成功后黑框窗口【不要关闭】！）{N}")
    print(f"  {W}第 2 步：{N}用自己电脑浏览器打开下方本地地址：")
    print(f"  {C}{scheme}://127.0.0.1:{wport}{wbase}{N}")
    print(f"  {W}面板账号：{N}{C}{panel_user}{N}  {D}（密码采用 bcrypt 单向加密存库，无法反查明文）{N}")
    print(f"  {W}第 3 步：{N}浏览器若提示“不是私密连接”，点{G}「高级」->「继续前往」{N}（本地自签证书正常现象）。")
    print(f"  {O}PS：忘记面板密码时，在 VPS 终端复制下面这行即可一键重设（把 你的新密码 换成自定义密码）：{N}")
    print(f"  {G}/usr/local/x-ui/x-ui setting -username {panel_user} -password 你的新密码 && systemctl restart x-ui{N}")
print("\033[1;33m==================================================================\033[0m")
EXPPY
        exit 0
        ;;
    7)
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
            if ip:
                break
        except Exception:
            pass

print(f"  公网 IPv4:   {ip or '获取失败'}")

ptr = "NONE"
if ip:
    try:
        ptr = socket.gethostbyaddr(ip)[0]
    except Exception:
        ptr = "NONE"

ptr_low = ptr.lower()
ptr_is_biz = any(k in ptr_low for k in (".biz.", "business", ".corp.", "-static-", "static."))
ptr_is_res = any(k in ptr_low for k in (".res.", "home", "dyn", "dhcp", "pool", "lightspeed", "fios", "cpe.", "cpe-", "hsd1", "cable"))
if ptr == "NONE":
    ptr_tag = "无反解（需结合下方双类型判断）"
elif ptr_is_biz:
    ptr_tag = "预警：疑似商宽前缀（含 .biz / business / static）"
elif ptr_is_res:
    ptr_tag = "住宅宽带特征"
else:
    ptr_tag = "常规反解"
print(f"  rDNS / PTR:  {ptr}  [{ptr_tag}]")

asn_str = org_str = isp_str = loc = ""
is_dc = is_proxy = is_mobile = None
try:
    req = urllib.request.Request(
        f"http://ip-api.com/json/{ip}?fields=status,countryCode,regionName,city,isp,org,as,hosting,proxy,mobile",
        headers={"User-Agent": "CatEacc-ISP-Check/1.0"},
    )
    d = json.loads(urllib.request.urlopen(req, timeout=6).read().decode())
    if d.get("status") == "success":
        asn_str = d.get("as") or ""
        isp_str = d.get("isp") or ""
        org_str = d.get("org") or ""
        loc = f"{d.get('countryCode', '')} / {d.get('regionName', '')} / {d.get('city', '')}".strip(" /")
        is_dc = bool(d.get("hosting"))
        is_proxy = bool(d.get("proxy"))
        is_mobile = bool(d.get("mobile"))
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
if isp_str or org_str:
    print(f"  ISP / Org:   ISP={isp_str or '-'} | Org={org_str or '-'}")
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
        s_ip, e_ip = rd.get("startAddress") or "", rd.get("endAddress") or ""
        if s_ip and e_ip:
            rdap_range = f"{s_ip} - {e_ip}"
        for ev in (rd.get("events") or []):
            act = (ev.get("eventAction") or "").lower()
            dt = str(ev.get("eventDate") or "")[:10]
            if act == "registration" and dt and not rdap_reg:
                rdap_reg = dt
            elif act == "last changed" and dt and not rdap_upd:
                rdap_upd = dt
        for ent in (rd.get("entities") or []):
            vcard = ent.get("vcardArray")
            if isinstance(vcard, list) and len(vcard) > 1:
                for item in vcard[1]:
                    if isinstance(item, list) and len(item) >= 4 and item[0] == "fn":
                        rdap_org = str(item[3])
                        break
            if rdap_org:
                break
    except Exception:
        pass
    if rdap_rir and (not rdap_type or not rdap_org or not rdap_reg):
        try:
            with socket.create_connection((rdap_rir, 43), timeout=3.5) as ws:
                q_str = (f"n + {ip}\r\n" if "arin" in rdap_rir.lower() else f"{ip}\r\n").encode()
                ws.sendall(q_str)
                chunks = []
                while True:
                    b = ws.recv(4096)
                    if not b:
                        break
                    chunks.append(b)
                    if sum(len(x) for x in chunks) > 32768:
                        break
                wtxt = b"".join(chunks).decode("utf-8", errors="ignore")
                for wln in wtxt.splitlines():
                    if ":" not in wln or wln.startswith(("#", "%")):
                        continue
                    wk, wv = [x.strip() for x in wln.split(":", 1)]
                    wkl = wk.lower()
                    if not rdap_org and wkl in ("orgname", "org-name", "descr", "owner"):
                        rdap_org = wv
                    elif not rdap_type and wkl in ("nettype", "status"):
                        rdap_type = wv
                    elif not rdap_cc and wkl == "country":
                        rdap_cc = wv
                    elif not rdap_reg and wkl in ("regdate", "created"):
                        rdap_reg = wv[:10]
                    elif not rdap_upd and wkl in ("updated", "last-modified"):
                        rdap_upd = wv[:10]
        except Exception:
            pass
print(f"  RDAP 归属:   NetName={rdap_net or '查询超时'} | 组织={rdap_org or '-'} | 段={rdap_range or '-'}")
print(f"  WHOIS 详情:  国家={rdap_cc or '-'} | 类型={rdap_type or '-'} | 注册={rdap_reg or '-'} | 更新={rdap_upd or '-'} | 注册局={rdap_rir or '-'}")

virt = "unknown"
try:
    virt = subprocess.check_output(["systemd-detect-virt"], text=True, stderr=subprocess.DEVNULL).strip() or "none"
except Exception:
    pass
hv_balloon = False
try:
    hv_balloon = "hv_balloon" in open("/proc/modules", encoding="utf-8", errors="ignore").read()
except Exception:
    pass
virt_note = f"{virt}"
if virt == "microsoft":
    virt_note += " (Hyper-V 母鸡，hv_balloon=" + ("已加载/建议屏蔽" if hv_balloon else "未加载") + ")"
print(f"  虚拟化环境:  {virt_note}")

smtp_stat = "已封禁/不可达（安全）"
try:
    with socket.create_connection(("gmail-smtp-in.l.google.com", 25), timeout=2.5):
        smtp_stat = "可连出（未封禁，建议跑本脚本封禁出站 TCP 25）"
except Exception:
    pass
print(f"  出站 TCP 25: {smtp_stat}")

print("------------------------------------------------------------------")
comb_org = f"{asn_str} {isp_str} {org_str} {rdap_net} {rdap_org}".lower()
is_gfiber = "google fiber" in comb_org or "as16591" in comb_org
dc_sub_kw = ("cogent", "psinet", "hosting", "datacenter", "data center", "digitalocean", "amazon", "google cloud", "google llc", "oracle", "hetzner", "vultr", "linode", "akamai", "choopa", "colocrossing", "multacom", "zenlayer", "dmit")
dc_word_kw = {"cloud", "server", "vps", "aws", "ovh", "gcp"}
org_words = set(re.findall(r"[a-z0-9]+", comb_org))
looks_dc_org = (not is_gfiber) and (any(k in comb_org for k in dc_sub_kw) or bool(org_words & dc_word_kw))
asn_tokens = {w for w in re.findall(r"[a-z0-9]+", asn_str.lower()) if len(w) >= 4 and not re.match(r"^as\d+$", w)}
rdap_low = f"{rdap_net} {rdap_org}".lower()
is_broadcast_mismatch = bool(asn_tokens and rdap_org and not any(t in rdap_low for t in asn_tokens))

if is_dc is True or looks_dc_org:
    verdict = "[机房商业 VPS / 骨干网段] 建议作为前置迎宾/中转机（443 REALITY / CF CDN / Hy2 端口跳跃）"
elif is_dc is False and ptr_is_biz:
    verdict = "[运营商商宽段] 注意：非机房段但 PTR 含商宽特征（.biz / business / static），买住宅家宽建议换段"
elif is_dc is False and not is_proxy and ptr_is_res and not is_broadcast_mismatch:
    verdict = "[原生住宅家宽] 建议作为后端纯净落地机（选方案 1 -> 子模式 3 高位 SS-2022 + 白名单）"
elif is_broadcast_mismatch:
    verdict = "[疑似广播 IP / 非原生池] 注意：广播 ASN 与 RDAP 原始注册商不一致且无住宅 PTR，请复核 IPinfo 双字段"
elif is_dc is False and not is_proxy:
    verdict = "[疑似住宅/ISP 段] 无明显机房标记，建议再用 IPinfo 复核 asn.type 与 company.type 是否同为 isp"
else:
    verdict = "[混合/未知类型] 请结合上方 PTR 与 RDAP 归属综合判断"
print(f"  综合建议:    {verdict}")
print("==================================================================")
ISPPY
        exit 0
        ;;
    8|sni)
        readonly_sni_menu "$SNI_QUERY_ARG"
        ;;
    *)
        echo "[错误] 无效的方案编号: ${MODE}，仅支持 1 / 2 / 3 / 4 / 5 / 6 / 7 / 8"
        exit 1
        ;;
esac

if [ ! -d /run/systemd/system ] || ! command -v systemctl >/dev/null 2>&1; then
    echo "[错误] 未检测到运行中的 systemd（如无 systemd 的 Docker/LXC 容器），setup.sh 部署模式依赖 systemd 守护服务！无 systemd 环境请改用 pure.sh。" >&2
    exit 1
fi

# ------------------------------------------------------------------------------
# 阶段一：改前自动原厂快照 + 系统底层优化、Swap 兜底、日志收敛、TCP 25 封禁与 Fail2ban
# ------------------------------------------------------------------------------
BACKUP_DIR="/var/backups/vps-xray-tuning"
if [ ! -f "${BACKUP_DIR}/snapshot.done" ]; then
    (
        umask 077
        mkdir -p "$BACKUP_DIR"
        [ -f /etc/fail2ban/jail.local ] && cp -a /etc/fail2ban/jail.local "${BACKUP_DIR}/jail.local.bak"
        [ -f /etc/security/limits.d/99-nofile.conf ] && cp -a /etc/security/limits.d/99-nofile.conf "${BACKUP_DIR}/99-nofile.conf.bak"
        : > "${BACKUP_DIR}/apt_units.orig"
        for u in apt-daily.timer apt-daily-upgrade.timer unattended-upgrades.service; do
            systemctl is-enabled "$u" >/dev/null 2>&1 && echo "$u" >> "${BACKUP_DIR}/apt_units.orig" || true
        done
        : > "${BACKUP_DIR}/sysctl_orig.conf"
        for key in \
            net.core.default_qdisc net.ipv4.tcp_congestion_control net.mptcp.enabled \
            net.core.somaxconn net.core.netdev_max_backlog net.ipv4.tcp_max_syn_backlog \
            net.ipv4.ip_local_port_range net.ipv4.tcp_tw_reuse net.ipv4.tcp_fin_timeout \
            net.ipv4.tcp_keepalive_time net.ipv4.tcp_keepalive_intvl net.ipv4.tcp_keepalive_probes \
            net.ipv4.tcp_max_tw_buckets net.ipv4.tcp_slow_start_after_idle net.ipv4.tcp_mtu_probing \
            net.ipv4.tcp_no_metrics_save net.ipv4.tcp_ecn net.core.rmem_max net.core.wmem_max \
            net.core.rmem_default net.core.wmem_default net.ipv4.udp_rmem_min net.ipv4.udp_wmem_min \
            net.ipv4.tcp_rmem net.ipv4.tcp_wmem net.ipv4.tcp_fastopen net.ipv4.tcp_notsent_lowat \
            net.ipv4.tcp_adv_win_scale net.netfilter.nf_conntrack_max \
            net.netfilter.nf_conntrack_udp_timeout net.netfilter.nf_conntrack_udp_timeout_stream \
            net.ipv4.ip_forward fs.file-max vm.swappiness; do
            val=$(sysctl -n "$key" 2>/dev/null || true)
            if [ -n "$val" ]; then
                printf "%s = %s\n" "$key" "$(echo "$val" | tr '\t' ' ' | tr -s ' ')" >> "${BACKUP_DIR}/sysctl_orig.conf"
            fi
        done
        date -u +"%Y-%m-%dT%H:%M:%SZ" > "${BACKUP_DIR}/snapshot.done"
    )
    echo "[快照] 已自动保存原厂底层参数快照至 ${BACKUP_DIR}（随时可用模式 5 一键回滚）"
fi

echo "[1/5] 更新系统组件并安装基础依赖..."
export DEBIAN_FRONTEND=noninteractive
apt-get -o DPkg::Lock::Timeout=60 update -y && apt-get -o DPkg::Lock::Timeout=60 -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" upgrade -y
apt-get -o DPkg::Lock::Timeout=60 install -y curl wget unzip chrony cron iptables nftables iptables-persistent sqlite3 fail2ban python3 python3-systemd openssl qrencode || \
  apt-get -o DPkg::Lock::Timeout=60 install -y curl wget unzip chrony cron iptables nftables iptables-persistent sqlite3 fail2ban python3 openssl

echo "[2/5] 配置原子钟对时、1GB Swap 兜底、默认封禁出站 TCP 25、日志限额与 SSH/Fail2ban 加固..."
systemctl enable --now chrony 2>/dev/null || true
chronyc makestep >/dev/null 2>&1 || true
timedatectl set-timezone Asia/Shanghai 2>/dev/null || true
systemctl restart cron 2>/dev/null || true

DISK_AVAIL_MB=$(df -Pm / 2>/dev/null | awk 'NR==2 {print $4}' || echo 0)
if [ ! -f /swapfile ]; then
    if [ "${DISK_AVAIL_MB:-0}" -lt 1800 ]; then
        echo "  [提示] 根目录剩余磁盘空间仅 ${DISK_AVAIL_MB:-0}MB (< 1800MB)，已自动跳过 1GB Swap 创建（防止撑爆极小盘；极小盘建议使用纯内核版 pure.sh）。"
    elif fallocate -l 1G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none; then
        chmod 600 /swapfile
        mkswap /swapfile >/dev/null 2>&1 || true
        if swapon /swapfile 2>/dev/null; then
            touch "${BACKUP_DIR}/swap_created_by_script"
        else
            rm -f /swapfile
            dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none 2>/dev/null || true
            chmod 600 /swapfile
            mkswap /swapfile >/dev/null 2>&1 || true
            if swapon /swapfile 2>/dev/null; then
                touch "${BACKUP_DIR}/swap_created_by_script"
            else
                rm -f /swapfile
                echo "  [提示] 当前虚拟化/文件系统不支持挂载 Swap，已自动跳过。"
            fi
        fi
    fi
fi
if swapon --show=NAME --noheadings 2>/dev/null | grep -qx "/swapfile"; then
    awk '!/^[[:space:]]*#/ && $1=="/swapfile"{found=1} END{exit !found}' /etc/fstab 2>/dev/null || echo "/swapfile none swap sw,nofail 0 0" >> /etc/fstab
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
    if nft -f /etc/nftables.d/smtp-guard.nft 2>/dev/null; then
        SMTP_GUARD_OK=1
        cat << 'EOF' > /etc/systemd/system/smtp-guard.service
[Unit]
Description=Block Outbound TCP 25 (SMTP Anti-Spam)
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /etc/nftables.d/smtp-guard.nft
ExecStop=/usr/sbin/nft delete table inet smtp_guard

[Install]
WantedBy=multi-user.target
EOF
        systemctl daemon-reload && systemctl enable --now smtp-guard.service >/dev/null 2>&1 || true
    else
        echo "  [警告] nftables 加载 smtp-guard 失败，尝试回退 iptables 封禁出站 TCP 25..." >&2
    fi

    # CVE-2026-157840 (ConfusedTCP): 零重启独立 nftables 表拦截伪造 127.0.0.6 的外部 ICMPv4 报文
    _ctcp_need=$(awk -v v="$(uname -r 2>/dev/null || echo 0.0)" 'BEGIN{split(v,a,"[^0-9]+"); maj=a[1]+0; min=a[2]+0; print (maj<7 || (maj==7 && min<4)) ? 1 : 0}')
    if [ "$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null || echo 0)" = "1" ] || [ "${_ctcp_need:-1}" = "0" ]; then
        CONFUSED_TCP_GUARD_OK=2
    else
        NFT_BIN=$(command -v nft)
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
        else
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
        if nft -f "$CF_NFT" 2>/dev/null; then
            cat << EOF > "/etc/systemd/system/${CF_SVC}"
[Unit]
Description=Allow Only Cloudflare Origin IPs on CF Backhaul Port ${LISTEN_PORT}
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f ${CF_NFT}
ExecStop=/usr/sbin/nft delete table inet ${CF_TBL}

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload && systemctl enable --now "${CF_SVC}" >/dev/null 2>&1 || true
            printf "  ${GREEN}-> [防扫已生效]${R} 回源端口 ${WHITE}%s${R} 已通过 nftables 独立表锁定仅放行 Cloudflare 官方 IP 段 (%s)。\n" "$LISTEN_PORT" "$CF_SVC"
        else
            printf "  ${RED}-> [错误] nftables 加载 cf-origin-guard 失败，已中止以防无白名单暴露回源端口！${R}\n" >&2
            exit 1
        fi
    else
        printf "  ${RED}-> [错误] 拉取 Cloudflare 官方 IP 段失败，已中止以防误封或无白名单暴露！${R}\n" >&2
        exit 1
    fi
elif [ "$MODE" = "2" ]; then
    systemctl disable --now "cf-origin-guard-${LISTEN_PORT}.service" >/dev/null 2>&1 || true
    nft delete table inet "cf_origin_guard_${LISTEN_PORT}" >/dev/null 2>&1 || true
    rm -f "/etc/nftables.d/cf-origin-guard-${LISTEN_PORT}.nft" "/etc/systemd/system/cf-origin-guard-${LISTEN_PORT}.service"
    systemctl daemon-reload >/dev/null 2>&1 || true
fi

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
apt-get clean >/dev/null 2>&1 || true

if [ -f /etc/gai.conf ]; then
    safe_sed_i '/^precedence ::ffff:0:0\/96\s\+100/d' /etc/gai.conf
    echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf 2>/dev/null || true
fi
if [ ! -L /etc/resolv.conf ] && [ -f /etc/resolv.conf ]; then
    safe_sed_i '/^options /d' /etc/resolv.conf
    if [ -z "$(ip -6 addr show scope global 2>/dev/null | grep inet6 || true)" ]; then
        safe_sed_i '/^nameserver .*:/d' /etc/resolv.conf
    fi
    echo "options timeout:1 attempts:2" >> /etc/resolv.conf 2>/dev/null || true
elif systemctl is-active --quiet systemd-resolved 2>/dev/null; then
    mkdir -p /etc/systemd/resolved.conf.d
    if has_ipv4_egress; then
        printf "[Resolve]\nDNS=1.1.1.1 8.8.8.8\nFallbackDNS=1.0.0.1 9.9.9.9\n" > /etc/systemd/resolved.conf.d/99-fast-dns.conf
    else
        printf "[Resolve]\nDNS=2606:4700:4700::1111 2001:4860:4860::8888\nFallbackDNS=2606:4700:4700::1001 2620:fe::fe\n" > /etc/systemd/resolved.conf.d/99-fast-dns.conf
    fi
    systemctl restart systemd-resolved 2>/dev/null || true
fi

# 开启 SSH 公钥登录；注意不盲目静默关闭密码登录（防止 AWS/Oracle cloud-init 占位符公钥把密码用户锁在门外）
mkdir -p /run/sshd
safe_sed_i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null || true
grep -q "^PubkeyAuthentication yes" /etc/ssh/sshd_config 2>/dev/null || echo "PubkeyAuthentication yes" >> /etc/ssh/sshd_config 2>/dev/null || true
if sshd -t 2>/dev/null; then
    systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || true
fi

SSH_PORTS=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2}' | paste -sd, - )
SSH_PORTS="${SSH_PORTS:-22}"
F2B_IGNOREIP="127.0.0.1/8 ::1"
ADMIN_SSH_IP=$(printf "%s" "${SSH_CLIENT:-${SSH_CONNECTION:-}}" | awk '{print $1}')
if printf "%s" "$ADMIN_SSH_IP" | grep -Eq '^[0-9a-fA-F:.]+$'; then
    F2B_IGNOREIP="${F2B_IGNOREIP} ${ADMIN_SSH_IP}"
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
backend = systemd
port = $SSH_PORTS
mode = normal
EOF
systemctl enable --now fail2ban 2>/dev/null || true
systemctl restart fail2ban 2>/dev/null || true
[ -n "$ADMIN_SSH_IP" ] && fail2ban-client set sshd unbanip "$ADMIN_SSH_IP" >/dev/null 2>&1 || true

echo "[3/5] 注入按内存分档的高并发内核栈 (BBR + MPTCP 防护)..."
mkdir -p /etc/modules-load.d
printf "tcp_bbr\nnf_conntrack\n" > /etc/modules-load.d/99-proxy.conf
modprobe tcp_bbr 2>/dev/null || true
modprobe nf_conntrack 2>/dev/null || true

MEM_MB=$(LC_ALL=C free -m 2>/dev/null | awk '/^Mem:/ {print $2}')
if [ "${MEM_MB:-1000}" -le 700 ]; then
    RMEM_MAX=16777216; TCP_MAX=8388608; DEF_BUF=262144; CONN_MAX=65536
elif [ "${MEM_MB:-1000}" -lt 1500 ]; then
    RMEM_MAX=33554432; TCP_MAX=16777216; DEF_BUF=524288; CONN_MAX=65536
else
    RMEM_MAX=67108864; TCP_MAX=33554432; DEF_BUF=1048576; CONN_MAX=131072
fi

mkdir -p /etc/sysctl.d /etc/security/limits.d
rm -f /etc/sysctl.d/99-network-tuning.conf /etc/sysctl.d/99-proxy-tuning.conf* /etc/sysctl.d/99-bbr-network.conf
cat << EOF > /etc/sysctl.d/99-zzz-proxy-tuning.conf
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
-net.mptcp.enabled = 0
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
-net.netfilter.nf_conntrack_max = $CONN_MAX
-net.netfilter.nf_conntrack_udp_timeout = 30
-net.netfilter.nf_conntrack_udp_timeout_stream = 60
net.ipv4.ip_forward = 1
fs.file-max = 2097152
vm.swappiness = 10
EOF

grep -vE '^\s*#|^\s*$' /etc/sysctl.d/99-zzz-proxy-tuning.conf | sed 's/^-//' | while IFS='=' read -r k v; do
    sysctl -w "$(echo "$k" | xargs)=$(echo "$v" | xargs)" >/dev/null 2>&1 || true
done

cat << 'EOF' > /etc/security/limits.d/99-nofile.conf
* soft nofile 1048576
* hard nofile 1048576
root soft nofile 1048576
root hard nofile 1048576
EOF

if [ "$MODE" = "4" ]; then
    echo "=================================================================="
    echo "  【方案 4】纯系统底层内核调优已全部完成！"
    echo "  拥塞控制   : $(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo N/A)"
    echo "  MPTCP      : $(sysctl -n net.mptcp.enabled 2>/dev/null || echo 0)"
    if [ "${SMTP_GUARD_OK:-0}" = "1" ]; then
        echo "  出站 TCP 25: 已通过 smtp-guard.service (nftables) 默认封禁"
    elif [ "${SMTP_GUARD_OK:-0}" = "2" ]; then
        echo "  出站 TCP 25: 已通过 iptables 封禁并配置开机持久化"
    else
        echo "  出站 TCP 25: [警告] 防火墙加载失败，未能封禁出站 TCP 25（请检查内核模块或权限）"
    fi
    if [ "${CONFUSED_TCP_GUARD_OK:-0}" = "1" ]; then
        echo "  ConfusedTCP: 已通过 confused-tcp-guard.service (nftables) 启用零重启防护 (CVE-2026-157840)"
    elif [ "${CONFUSED_TCP_GUARD_OK:-0}" = "2" ]; then
        echo "  ConfusedTCP: 本机已禁用 IPv6 或内核 >= 7.4，不受 CVE-2026-157840 影响"
    fi
    echo "=================================================================="
    exit 0
fi

# ------------------------------------------------------------------------------
# 阶段二：安装 3x-ui v3.13.0 + 锁定 Xray v26.12.31 + 模板安全加固
# ------------------------------------------------------------------------------
echo "[4/5] 安装 3x-ui ${XUI_VERSION} 并锁定 Xray ${XRAY_VERSION}..."

cat << 'EOF' > /etc/logrotate.d/x-ui
/var/log/x-ui/*.log {
    weekly
    size 2M
    rotate 2
    compress
    missingok
    notifempty
    copytruncate
}
EOF

mkdir -p /etc/systemd/system/x-ui.service.d /etc/systemd/system/hysteria-server.service.d
cat << 'EOF' > /etc/systemd/system/x-ui.service.d/limits.conf
[Unit]
StartLimitIntervalSec=0

[Service]
LimitNOFILE=1048576
Restart=always
RestartSec=3s
OOMScoreAdjust=-500
ExecStartPre=-/bin/rm -f /etc/x-ui/system_metrics.gob
EOF
cat << 'EOF' > /etc/systemd/system/hysteria-server.service.d/limits.conf
[Unit]
StartLimitIntervalSec=0

[Service]
LimitNOFILE=1048576
Restart=always
RestartSec=3s
OOMScoreAdjust=-500
EOF
systemctl daemon-reload

ARCH=$(uname -m)
case "$ARCH" in
    x86_64|amd64)   XRAY_ARCH="64"; XRAY_BIN="/usr/local/x-ui/bin/xray-linux-amd64" ;;
    aarch64|arm64)  XRAY_ARCH="arm64-v8a"; XRAY_BIN="/usr/local/x-ui/bin/xray-linux-arm64" ;;
    *) echo "[错误] 暂不支持的 CPU 架构: ${ARCH}"; exit 1 ;;
esac

FRESH_XUI_PASS=""
FRESH_XUI_INSTALLED=0
if [ ! -x /usr/local/x-ui/x-ui ]; then
    FRESH_XUI_INSTALLED=1
    XUI_INSTALL_LOG="${SCRIPT_TMPDIR}/xui_install.log"
    install -m 600 /dev/null "$XUI_INSTALL_LOG"
    # 实时流式输出安装进度，喂足多次 n 并加 300s 超时防上游交互或下载卡死
    (printf 'n\nn\nn\nn\nn\n' | timeout 300 bash <(curl -fsSL --connect-timeout 15 --max-time 30 "https://raw.githubusercontent.com/MHSanaei/3x-ui/${XUI_VERSION}/install.sh") "$XUI_VERSION" 2>&1 || true) | tee "$XUI_INSTALL_LOG"
    FRESH_XUI_PASS=$(sed 's/\x1b\[[0-9;]*m//g' "$XUI_INSTALL_LOG" | awk -F':' '/Password:/ {gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit}' || true)
    rm -f "$XUI_INSTALL_LOG"
fi
if [ ! -x /usr/local/x-ui/x-ui ]; then
    echo "[错误] 3x-ui 安装失败，未检测到 /usr/local/x-ui/x-ui！"
    exit 1
fi

# 仅首次全新安装 3x-ui 时清理其可能生成的裸 IP ACME 证书，避免误删用户存量证书与备份
if [ "$FRESH_XUI_INSTALLED" = "1" ]; then
    rm -rf /root/cert/ip 2>/dev/null || true
    if command -v crontab >/dev/null 2>&1; then
        (crontab -l 2>/dev/null | grep -v "/root/cert/ip" || true) | crontab - 2>/dev/null || true
    fi
fi

# 先完成 Xray 二进制下载与 SHA256 校验，再停 x-ui 写库，避免下载失败导致全机断网
XRAY_DL_DIR="${SCRIPT_TMPDIR}/xray-install"
mkdir -p "$XRAY_DL_DIR"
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
chmod +x "${XRAY_DL_DIR}/xray"
XRAY_VER_OUT=$("${XRAY_DL_DIR}/xray" version)
[[ "$XRAY_VER_OUT" == *"$XRAY_VER_NUM"* ]]

# 确保 x-ui.db 已完成首次建表迁移后，于真正写库前停止服务，并在异常退出时由 trap 自动拉起
if ! python3 -c "import sqlite3; c=sqlite3.connect('/etc/x-ui/x-ui.db'); assert c.execute(\"SELECT 1 FROM sqlite_master WHERE type='table' AND name='inbounds'\").fetchone()" 2>/dev/null; then
    systemctl start x-ui 2>/dev/null || true
    for _ in $(seq 1 20); do
        if python3 -c "import sqlite3; c=sqlite3.connect('/etc/x-ui/x-ui.db'); assert c.execute(\"SELECT 1 FROM sqlite_master WHERE type='table' AND name='inbounds'\").fetchone()" 2>/dev/null; then
            break
        fi
        sleep 0.5
    done
fi
# 若为家宽落地机且填写了前置白名单 IP，在停止 x-ui 与修改数据库之前先完成校验与 nftables 加载（失败即安全中止，零脏配置）
if [ "$MODE" = "1" ] && [ "$REALITY_SUBMODE" = "3" ] && [ -n "$RES_WHITELIST_IP" ]; then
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
open(f"/etc/nftables.d/res-guard-{port}.nft", "w", encoding="utf-8").write("\n".join(lines) + "\n")
NFTPY
    then
        RES_TBL="res_guard_${LISTEN_PORT}"
        RES_NFT="/etc/nftables.d/res-guard-${LISTEN_PORT}.nft"
        RES_SVC="res-guard-${LISTEN_PORT}.service"
        if nft -f "$RES_NFT"; then
            cat << EOF > "/etc/systemd/system/${RES_SVC}"
[Unit]
Description=Residential Landing Port ${LISTEN_PORT} Whitelist
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f ${RES_NFT}
ExecStop=/usr/sbin/nft delete table inet ${RES_TBL}

[Install]
WantedBy=multi-user.target
EOF
            systemctl daemon-reload && systemctl enable --now "${RES_SVC}" >/dev/null 2>&1 || true
            echo "  [OK] 家宽端口 ${LISTEN_PORT} 独立白名单已生效并配置开机自启 (${RES_SVC})"
        else
            echo "  [错误] nftables 家宽白名单加载失败！已中止以免无白名单暴露端口，请检查内核 nftables 支持。" >&2
            exit 1
        fi
    else
        echo "  [错误] 白名单 IP (${RES_WHITELIST_IP}) 含非法地址，已中止部署以防无白名单暴露端口！" >&2
        exit 1
    fi
elif [ "$MODE" = "1" ] && [ "$REALITY_SUBMODE" = "3" ]; then
    systemctl disable --now "res-guard-${LISTEN_PORT}.service" >/dev/null 2>&1 || true
    nft delete table inet "res_guard_${LISTEN_PORT}" >/dev/null 2>&1 || true
    rm -f "/etc/nftables.d/res-guard-${LISTEN_PORT}.nft" "/etc/systemd/system/res-guard-${LISTEN_PORT}.service"
    systemctl daemon-reload >/dev/null 2>&1 || true
fi

# 若为 REALITY 偷自己模式，在停止 x-ui 前先完成 Caddy 安装与 ACME 证书签发，避免装包与轮询期间老客户断流
if [ "$MODE" = "1" ] && [ "${REALITY_SELF_STEAL:-0}" = "1" ]; then
    setup_reality_self_steal_caddy "$REALITY_SNI"
fi

if systemctl is-active --quiet x-ui 2>/dev/null; then
    XUI_STOPPED_BY_SCRIPT=1
fi
systemctl stop x-ui 2>/dev/null || true
cp -f "${XRAY_DL_DIR}/xray" "${XRAY_BIN}.new" && chmod +x "${XRAY_BIN}.new" && mv -f "${XRAY_BIN}.new" "$XRAY_BIN"
cp -f "${XRAY_DL_DIR}/geoip.dat" /usr/local/x-ui/bin/geoip.dat 2>/dev/null || true
cp -f "${XRAY_DL_DIR}/geosite.dat" /usr/local/x-ui/bin/geosite.dat 2>/dev/null || true
rm -rf "$XRAY_DL_DIR"

install -d -m 700 /etc/x-ui
if [ ! -f /etc/x-ui/panel_local.key ] || [ ! -f /etc/x-ui/panel_local.crt ]; then
    (
        umask 077
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp384r1 -days 3650 -nodes \
          -keyout /etc/x-ui/panel_local.key -out /etc/x-ui/panel_local.crt \
          -subj "/CN=127.0.0.1" -addext "subjectAltName=IP:127.0.0.1" 2>/dev/null
    )
fi
chmod 700 /etc/x-ui && chmod 600 /etc/x-ui/panel_local.key && chmod 644 /etc/x-ui/panel_local.crt

# ------------------------------------------------------------------------------
# 阶段三：按用户所选方案离线写入入站、中转出站与安全路由（x-ui 已停止，零锁竞争）
# ------------------------------------------------------------------------------
echo "[5/5] 写入 Xray 安全路由并按所选方案创建节点..."

if [ "$MODE" = "2" ]; then
    NEED_CF_CERT="0"
    if [ ! -f /etc/x-ui/cf.crt ] || [ ! -f /etc/x-ui/cf.key ]; then
        NEED_CF_CERT="1"
    elif ! openssl x509 -in /etc/x-ui/cf.crt -noout -subject 2>/dev/null | grep -Fq "CN = ${CF_DOMAIN}" && \
         ! openssl x509 -in /etc/x-ui/cf.crt -noout -subject 2>/dev/null | grep -Fq "CN=${CF_DOMAIN}"; then
        NEED_CF_CERT="1"
    fi
    if [ "$NEED_CF_CERT" = "1" ]; then
        (
            umask 077
            openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp384r1 -days 3650 -nodes \
              -keyout /etc/x-ui/cf.key -out /etc/x-ui/cf.crt \
              -subj "/CN=${CF_DOMAIN}" -addext "subjectAltName=DNS:${CF_DOMAIN}" 2>/dev/null
        )
    fi
    chmod 644 /etc/x-ui/cf.crt && chmod 600 /etc/x-ui/cf.key
fi

if [ "$MODE" = "3" ]; then
    HY2_SNI="${HY2_SNI:-addons.mozilla.org}"
    install -d -m 750 /etc/hysteria
    CUR_HY2_CN=$(openssl x509 -in /etc/hysteria/server.crt -noout -subject 2>/dev/null | sed -n 's/.*CN[[:space:]]*=[[:space:]]*\([^,/]*\).*/\1/p' || true)
    if [ ! -f /etc/hysteria/server.crt ] || [ ! -f /etc/hysteria/server.key ] || [ "$CUR_HY2_CN" != "$HY2_SNI" ]; then
        (
            umask 077
            openssl ecparam -genkey -name secp384r1 -out /etc/hysteria/server.key
            openssl req -new -x509 -days 3650 -key /etc/hysteria/server.key -out /etc/hysteria/server.crt \
              -subj "/CN=${HY2_SNI}" -addext "subjectAltName=DNS:${HY2_SNI}" 2>/dev/null
        )
    fi
    chmod 644 /etc/hysteria/server.crt
    chmod 640 /etc/hysteria/server.key
fi

_db_bak=""
if [ -s /etc/x-ui/x-ui.db ]; then
    _db_bak="/etc/x-ui/x-ui.db.bak.$(date +%s)"
    [ -e "$_db_bak" ] && _db_bak="${_db_bak}.$$"
    python3 -c 'import sqlite3,sys; s=sqlite3.connect(sys.argv[1]); d=sqlite3.connect(sys.argv[2]); s.backup(d); d.close(); s.close()' /etc/x-ui/x-ui.db "$_db_bak" 2>/dev/null || cp -a /etc/x-ui/x-ui.db "$_db_bak"
    chmod 600 "$_db_bak" 2>/dev/null || true
    # 仅轮转本脚本生成的纯数字时间戳备份，且始终保护本次备份（直接用 find 排除防空管道触发 pipefail）
    find /etc/x-ui -maxdepth 1 -type f ! -path "$_db_bak" -regextype posix-extended -regex '.*/x-ui\.db\.bak\.[0-9]+(\.[0-9]+)?$' 2>/dev/null \
        | sort -r | tail -n +5 | xargs -r rm -f || true
fi
HAS_V4_EGRESS="1"
has_ipv4_egress || HAS_V4_EGRESS="0"
SETUP_RESULT_FILE="${SCRIPT_TMPDIR}/setup_result.txt"
install -m 600 /dev/null "$SETUP_RESULT_FILE"
HAS_IPV4_EGRESS="$HAS_V4_EGRESS" XRAY_BUF=$([ "${MEM_MB:-1000}" -le 700 ] && echo 32 || echo 64) \
MODE="$MODE" REALITY_SUBMODE="$REALITY_SUBMODE" LISTEN_PORT="$LISTEN_PORT" \
REALITY_SNI="$REALITY_SNI" REALITY_SELF_STEAL="$REALITY_SELF_STEAL" CF_DOMAIN="$CF_DOMAIN" CF_OPT_HOST="${CF_OPT_HOST:-}" CF_ECH_XMUX="${CF_ECH_XMUX:-n}" SERVER_IP="$SERVER_IP" \
ENABLE_RELAY="$ENABLE_RELAY" RES_PROTO="${RES_PROTO:-ss}" RES_IP="$RES_IP" RES_PORT="$RES_PORT" RES_USER="${RES_USER:-}" RES_SS_PASS="$RES_SS_PASS" \
NODE_PREFIX="${NODE_PREFIX:-}" CLIENT_COUNT="${CLIENT_COUNT:-1}" CLIENT_REMARKS="${CLIENT_REMARKS:-}" \
XRAY_BIN="$XRAY_BIN" \
python3 - << 'PYEOF' > "$SETUP_RESULT_FILE"
import sqlite3, json, os, uuid, secrets, subprocess, base64, time, urllib.parse, re
os.umask(0o077)

mode = os.environ['MODE']
submode = os.environ['REALITY_SUBMODE']
port = int(os.environ['LISTEN_PORT'] or '443')
sni = os.environ['REALITY_SNI']
self_steal = os.environ.get('REALITY_SELF_STEAL', '0') == '1'
cf_domain = os.environ['CF_DOMAIN']
cf_opt_host = os.environ.get('CF_OPT_HOST', '').strip().strip('[]')
cf_ech_xmux = os.environ.get('CF_ECH_XMUX', 'n').strip().lower() == 'y'
server_ip = os.environ['SERVER_IP']
enable_relay = os.environ['ENABLE_RELAY'].lower() == 'y'
res_proto = (os.environ.get('RES_PROTO') or 'ss').strip().lower()
res_ip = os.environ['RES_IP'].strip().strip('[]')
res_port = os.environ['RES_PORT'].strip()
res_user = os.environ.get('RES_USER', '').strip()
res_ss_pass = os.environ['RES_SS_PASS'].strip()
node_prefix = os.environ.get('NODE_PREFIX', '').strip()
try:
    client_count = max(1, min(50, int(os.environ.get('CLIENT_COUNT', '1') or '1')))
except Exception:
    client_count = 1
client_remarks_raw = os.environ.get('CLIENT_REMARKS', '').strip()
xray_bin = os.environ['XRAY_BIN']

if port == 62789:
    raise SystemExit("端口 62789 为 Xray 内部 API 端口，请更换业务监听端口！")

conn = sqlite3.connect('/etc/x-ui/x-ui.db')
c = conn.cursor()

# 若业务 TCP 入站端口与面板 webPort 撞车，自动将面板迁至 54321 防止 bind 冲突
if mode in ('1', '2'):
    wp_row = c.execute("SELECT value FROM settings WHERE key='webPort'").fetchone()
    if wp_row and wp_row[0] and wp_row[0].strip() == str(port):
        new_wp = '54321' if port != 54321 else '54322'
        c.execute("UPDATE settings SET value=? WHERE key='webPort'", (new_wp,))

# 1. 基础模板与安全路由
row = c.execute("SELECT value FROM settings WHERE key='xrayTemplateConfig'").fetchone()
cfg = json.loads(row[0]) if (row and row[0]) else {}
cfg['api'] = {"tag": "api", "services": ["HandlerService", "LoggerService", "StatsService"]}
cfg['stats'] = {}
cfg['log'] = {"access": "none", "dnsLog": False, "error": "", "loglevel": "warning", "maskAddress": ""}
cfg['inbounds'] = [{
    "listen": "127.0.0.1", "port": 62789, "protocol": "dokodemo-door",
    "settings": {"address": "127.0.0.1"}, "tag": "api"
}]
lvl0 = cfg.setdefault('policy', {}).setdefault('levels', {}).setdefault('0', {})
lvl0.pop('udpTimeout', None)
lvl0.update({
    'handshake': 4, 'connIdle': 120, 'uplinkOnly': 2, 'downlinkOnly': 5,
    'bufferSize': int(os.environ.get('XRAY_BUF', '64')),
    'statsUserUplink': True, 'statsUserDownlink': True, 'statsUserOnline': True
})

def detect_ipv6_only(srv_ip):
    env_v = os.environ.get('HAS_IPV4_EGRESS', '').strip()
    if env_v in ('0', '1'):
        return env_v == '0'
    if ':' in srv_ip:
        return True
    try:
        r4 = subprocess.check_output(['ip', '-4', 'route', 'show', 'default'], text=True, stderr=subprocess.DEVNULL).strip()
        if r4:
            return False
        r6 = subprocess.check_output(['ip', '-6', 'route', 'show', 'default'], text=True, stderr=subprocess.DEVNULL).strip()
        if r6:
            return True
    except Exception:
        pass
    return False

domain_strategy = 'UseIP' if detect_ipv6_only(server_ip) else 'UseIPv4'
outbounds = cfg.setdefault('outbounds', [])
if not outbounds:
    outbounds.append({"protocol": "freedom", "settings": {}, "streamSettings": {"sockopt": {"domainStrategy": domain_strategy}}, "tag": "direct"})
else:
    for ob in outbounds:
        if ob.get('protocol') == 'freedom':
            ob.setdefault('settings', {}).pop('domainStrategy', None)
            ob.setdefault('streamSettings', {}).setdefault('sockopt', {})['domainStrategy'] = domain_strategy
if not any(ob.get('tag') == 'blocked' for ob in outbounds):
    outbounds.append({"protocol": "blackhole", "settings": {}, "tag": "blocked"})

tables = [r[0] for r in c.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()]
has_clients_tbl = 'clients' in tables and 'client_inbounds' in tables

def sync_v3_client(inb_id, email, client_uuid, client_flow, sub_id, client_pass='', client_method=''):
    if not (has_clients_tbl and email and (client_uuid or client_pass)):
        return
    now_ms = int(time.time() * 1000)
    col_info = c.execute("PRAGMA table_info(clients)").fetchall()
    col_names = [r[1] for r in col_info]
    if 'uuid' not in col_names:
        return
    defaults = {
        'email': email, 'uuid': client_uuid or '', 'password': client_pass or '', 'flow': client_flow or '',
        'method': client_method or '', 'comment': '', 'sub_id': sub_id, 'tg_id': 0, 'total_gb': 0,
        'limit_ip': 0, 'expiry_time': 0, 'enable': 1, 'reset': 0, 'security': 'auto',
        'created_at': now_ms, 'updated_at': now_ms
    }
    ins_cols, ins_vals = [], []
    for _, name, ctype, notnull, dflt, pk in col_info:
        if pk:
            continue
        if name in defaults:
            val = defaults[name]
            if name == 'tg_id' and 'TEXT' in (ctype or '').upper():
                val = ''
            ins_cols.append(name)
            ins_vals.append(val)
        elif notnull and dflt is None:
            ins_cols.append(name)
            ins_vals.append(0 if 'INT' in (ctype or '').upper() else '')
    q = f"INSERT OR IGNORE INTO clients ({','.join(ins_cols)}) VALUES ({','.join(['?']*len(ins_cols))})"
    c.execute(q, ins_vals)
    row_cid = c.execute("SELECT id FROM clients WHERE email=?", (email,)).fetchone()
    if row_cid:
        cid = row_cid[0]
        ci_cols = [r[1] for r in c.execute("PRAGMA table_info(client_inbounds)").fetchall()]
        if 'flow_override' in ci_cols:
            c.execute("INSERT OR IGNORE INTO client_inbounds (client_id, inbound_id, flow_override) VALUES (?, ?, ?)", (cid, inb_id, client_flow or ''))
        else:
            c.execute("INSERT OR IGNORE INTO client_inbounds (client_id, inbound_id) VALUES (?, ?)", (cid, inb_id))

def unique_email(base_email):
    cand = base_email
    while True:
        hit = c.execute("SELECT 1 FROM client_traffics WHERE email=? LIMIT 1", (cand,)).fetchone()
        if not hit and has_clients_tbl:
            hit = c.execute("SELECT 1 FROM clients WHERE email=? LIMIT 1", (cand,)).fetchone()
        if not hit:
            return cand
        cand = f"{base_email}-{secrets.token_hex(2)}"

def gen_rand_suffix(n=8):
    alphabet = 'abcdefghijklmnopqrstuvwxyz'
    return ''.join(secrets.choice(alphabet) for _ in range(n))

def build_batch_clients(prefix, flow_val):
    parts = [p.strip() for p in re.split(r'[,，]+', client_remarks_raw) if p.strip()] if client_remarks_raw else []
    out = []
    used = set()
    for i in range(client_count):
        suf = parts[i] if i < len(parts) else gen_rand_suffix(8)
        base_em = f"{prefix}-{suf}" if prefix else suf
        em = unique_email(base_em)
        while em in used:
            em = unique_email(f"{base_em}-{gen_rand_suffix(4)}")
        used.add(em)
        u = str(uuid.uuid4())
        sid_c = secrets.token_hex(8)
        out.append({
            "id": u, "flow": flow_val, "email": em,
            "limitIp": 0, "totalGB": 0, "expiryTime": 0,
            "enable": True, "subId": sid_c, "reset": 0, "tgId": 0
        })
    return out

def upsert_or_reuse_inbound(remark, listen, in_port, proto, settings_obj, stream_obj, tag, client_email=None, client_uuid=None, client_flow="", sub_id="", batch_clients=None, client_pass="", client_method=""):
    ex = c.execute("SELECT id, remark, protocol, settings, stream_settings, tag FROM inbounds WHERE port=?", (in_port,)).fetchone()
    if ex:
        if ex[2] != proto:
            raise SystemExit(f"端口 {in_port} 已被 {ex[2]} 协议占用，请更换监听端口或在面板删除旧入站！")
        ex_st = json.loads(ex[4] or '{}')
        want_st = stream_obj or {}
        ex_net = 'tcp' if ex_st.get('network', 'tcp') in ('tcp', 'raw') else ex_st.get('network')
        want_net = 'tcp' if want_st.get('network', 'tcp') in ('tcp', 'raw') else want_st.get('network')
        if (ex_net, ex_st.get('security', 'none')) != (want_net, want_st.get('security', 'none')):
            raise SystemExit(f"端口 {in_port} 已存在不同传输/安全模式的节点 ({ex_net}+{ex_st.get('security', 'none')})，请更换监听端口或在 3x-ui 面板删除旧入站后重跑！")
        actual_tag = ex[5] or tag
        ex_set_str = ex[3]
        if batch_clients:
            ex_set = json.loads(ex[3] or '{}')
            cur_cls = ex_set.setdefault('clients', [])
            for cl in batch_clients:
                cur_cls.append(cl)
                c.execute("INSERT INTO client_traffics (inbound_id, enable, email, up, down, expiry_time, total, reset) VALUES (?, 1, ?, 0, 0, 0, 0, 0)", (ex[0], cl['email']))
                sync_v3_client(ex[0], cl['email'], cl.get('id', ''), cl.get('flow', ''), cl.get('subId', secrets.token_hex(8)), cl.get('password', ''), cl.get('method', ''))
            ex_set_str = json.dumps(ex_set, indent=2)
            c.execute("UPDATE inbounds SET enable=1, tag=?, settings=? WHERE id=?", (actual_tag, ex_set_str, ex[0]))
        elif proto == 'shadowsocks' and str(json.loads(ex[3] or '{}').get('method', '')).startswith('2022-blake3-') and client_pass:
            ex_set = json.loads(ex[3] or '{}')
            cur_cls = ex_set.setdefault('clients', [])
            active_ss = [cl for cl in cur_cls if cl.get('enable', True) and cl.get('password')]
            if not active_ss:
                ss_em = unique_email(client_email or f"relay-ss2022-{in_port}")
                ss_sid = sub_id or secrets.token_hex(8)
                cur_cls.append({
                    "method": client_method or "", "password": client_pass, "email": ss_em,
                    "limitIp": 0, "totalGB": 0, "expiryTime": 0,
                    "enable": True, "tgId": 0, "subId": ss_sid, "reset": 0
                })
                c.execute("INSERT INTO client_traffics (inbound_id, enable, email, up, down, expiry_time, total, reset) VALUES (?, 1, ?, 0, 0, 0, 0, 0)", (ex[0], ss_em))
                sync_v3_client(ex[0], ss_em, '', '', ss_sid, client_pass, client_method or '')
                ex_set_str = json.dumps(ex_set, indent=2)
                c.execute("UPDATE inbounds SET enable=1, tag=?, settings=? WHERE id=?", (actual_tag, ex_set_str, ex[0]))
            else:
                c.execute("UPDATE inbounds SET enable=1, tag=? WHERE id=?", (actual_tag, ex[0]))
        else:
            c.execute("UPDATE inbounds SET enable=1, tag=? WHERE id=?", (actual_tag, ex[0]))
        return (ex[0], ex[1], ex[2], ex_set_str, ex[4], actual_tag), True
    if batch_clients:
        settings_obj["clients"] = batch_clients
    elif client_email:
        client_email = unique_email(client_email)
        if isinstance(settings_obj, dict) and settings_obj.get("clients"):
            settings_obj["clients"][0]["email"] = client_email
    sniff = {"enabled": True, "destOverride": ["http", "tls", "quic", "fakedns"], "metadataOnly": False, "routeOnly": True}
    c.execute("""
        INSERT INTO inbounds (user_id, up, down, total, remark, enable, expiry_time, listen, port, protocol, settings, stream_settings, tag, sniffing)
        VALUES (1, 0, 0, 0, ?, 1, 0, ?, ?, ?, ?, ?, ?, ?)
    """, (remark, listen, in_port, proto, json.dumps(settings_obj, indent=2), json.dumps(stream_obj, indent=2), tag, json.dumps(sniff)))
    inb_id = c.lastrowid
    if batch_clients:
        for cl in batch_clients:
            c.execute("INSERT INTO client_traffics (inbound_id, enable, email, up, down, expiry_time, total, reset) VALUES (?, 1, ?, 0, 0, 0, 0, 0)", (inb_id, cl['email']))
            sync_v3_client(inb_id, cl['email'], cl.get('id', ''), cl.get('flow', ''), cl.get('subId', secrets.token_hex(8)), cl.get('password', ''), cl.get('method', ''))
    elif client_email:
        c.execute("INSERT INTO client_traffics (inbound_id, enable, email, up, down, expiry_time, total, reset) VALUES (?, 1, ?, 0, 0, 0, 0, 0)", (inb_id, client_email))
        sync_v3_client(inb_id, client_email, client_uuid, client_flow, sub_id or secrets.token_hex(8), client_pass, client_method)
    return (inb_id, remark, proto, json.dumps(settings_obj), json.dumps(stream_obj), tag), False

def build_link_from_row(rem, in_port, proto, s_str, st_str, client_override=None):
    s = json.loads(s_str or '{}')
    st = json.loads(st_str or '{}')
    if proto == 'shadowsocks':
        return 'RESIDENTIAL_SS', s.get('password', '')
    if proto == 'vless':
        cl = client_override if client_override else (s.get('clients') or [{}])[0]
        u = cl.get('id', '')
        fl = cl.get('flow', '')
        net = st.get('network', 'tcp')
        sec = st.get('security', 'none')
        link_label = (cl.get('email') if client_override and cl.get('email') else rem) or f'VLESS-{in_port}'
        r_enc = urllib.parse.quote(link_label)
        uri_ip = f"[{server_ip}]" if ":" in server_ip and not server_ip.startswith("[") else server_ip
        if sec == 'reality':
            rs = st.get('realitySettings', {})
            rs_set = rs.get('settings', {})
            pbk = rs_set.get('publicKey', '')
            pqv = rs_set.get('mldsa65Verify', '')
            pq_q = f"&pqv={urllib.parse.quote(pqv, safe='')}" if pqv else ""
            sni_v = (rs.get('serverNames') or ['addons.mozilla.org'])[0]
            sid_v = (rs.get('shortIds') or [''])[0]
            if net == 'xhttp':
                xh = st.get('xhttpSettings', {})
                p_enc = urllib.parse.quote(xh.get('path', '/vless-xhttp'), safe='')
                xm = xh.get('mode', 'auto')
                return 'LINK', f"vless://{u}@{uri_ip}:{in_port}?type=xhttp&path={p_enc}&mode={xm}&security=reality&pbk={pbk}&fp=chrome&sni={sni_v}&sid={sid_v}&spx=%2F{pq_q}#{r_enc}"
            fl_q = f"&flow={fl}" if fl else ""
            return 'LINK', f"vless://{u}@{uri_ip}:{in_port}?type=tcp&security=reality&pbk={pbk}&fp=chrome&sni={sni_v}&sid={sid_v}&spx=%2F{fl_q}{pq_q}#{r_enc}"
        if sec == 'tls':
            host_v = st.get('tlsSettings', {}).get('serverName', cf_domain)
            if net == 'xhttp':
                xh = st.get('xhttpSettings', {})
                p_enc = urllib.parse.quote(xh.get('path', '/vless-xhttp'), safe='')
                xm = xh.get('mode', 'packet-up')
                ech_q = '&ech=cloudflare-ech.com%2Bhttps%3A%2F%2Fdns.alidns.com%2Fdns-query&extra=%7B%22xmux%22%3A%7B%22maxConnections%22%3A1%7D%7D' if cf_ech_xmux else ''
                return 'LINK', f"vless://{u}@{host_v}:{in_port}?type=xhttp&path={p_enc}&mode={xm}&host={host_v}&security=tls&sni={host_v}&alpn=h2&fp=chrome{ech_q}#{r_enc}"
            p_enc = urllib.parse.quote(st.get('wsSettings', {}).get('path', '/'), safe='')
            return 'LINK', f"vless://{u}@{host_v}:{in_port}?type={net}&path={p_enc}&host={host_v}&security=tls&sni={host_v}&fp=chrome#{r_enc}"
    return '', ''

inbound_tag_for_relay = None

if mode == '1' and submode == '3':
    ss_pass = base64.b64encode(os.urandom(32)).decode()
    ss_cl_pass = base64.b64encode(os.urandom(32)).decode()
    ss_cl_email = unique_email(f"relay-ss2022-{port}")
    ss_cl_sid = secrets.token_hex(8)
    tag = f"in-ss-{port}"
    # 3x-ui v3.12.0+ (c3a32c83) locks SS-2022 inbounds with no enabled clients using a random /locked user;
    # always create an enabled relay client and export serverKey:clientKey so relay outbounds connect cleanly.
    settings_obj = {
        "method": "2022-blake3-aes-256-gcm",
        "password": ss_pass,
        "network": "tcp,udp",
        "clients": [{
            "method": "", "password": ss_cl_pass, "email": ss_cl_email,
            "limitIp": 0, "totalGB": 0, "expiryTime": 0,
            "enable": True, "tgId": 0, "subId": ss_cl_sid, "reset": 0
        }]
    }
    stream_obj = {"network": "tcp", "security": "none", "sockopt": {"tcpKeepAliveIdle": 120, "tcpKeepAliveInterval": 20}}
    row_inb, reused = upsert_or_reuse_inbound(
        "Residential-SS2022", "", port, "shadowsocks", settings_obj, stream_obj, tag,
        client_email=ss_cl_email, sub_id=ss_cl_sid, client_pass=ss_cl_pass
    )
    _, _, _, s_raw, _, _ = row_inb
    s_parsed = json.loads(s_raw or '{}')
    real_srv_pass = s_parsed.get('password', ss_pass)
    active_cls = [cl for cl in (s_parsed.get('clients') or []) if cl.get('enable', True) and cl.get('password')]
    real_pass = f"{real_srv_pass}:{active_cls[0]['password']}" if active_cls else real_srv_pass
    if reused:
        print("REUSED_EXISTING=1")
    print("RESULT_TYPE=RESIDENTIAL_SS")
    print(f"SS_IP={server_ip}")
    print(f"SS_PORT={port}")
    print(f"SS_PASS={real_pass}")
    print(f'CLASH_YAML_ITEM=Residential-SS2022\t- {{name: "Residential-SS2022", type: ss, server: "{server_ip}", port: {port}, cipher: "2022-blake3-aes-256-gcm", password: {json.dumps(real_pass, ensure_ascii=False)}, udp: true}}')

elif mode == '1':
    out = subprocess.check_output([xray_bin, 'x25519'], text=True)
    priv = pub = ''
    for line in out.splitlines():
        if 'Private' in line: priv = line.split(':', 1)[1].strip()
        elif 'Public' in line or 'Password' in line: pub = line.split(':', 1)[1].strip()
    sid = secrets.token_hex(4)
    u = str(uuid.uuid4())
    tag = f"inbound-{port}"
    flow = "" if submode == '1' else "xtls-rprx-vision"
    net = "xhttp" if submode == '1' else "tcp"
    default_rem = "VLESS-XHTTP-REALITY" if submode == '1' else "VLESS-Vision-REALITY"
    remark = node_prefix or default_rem
    batch_cls = build_batch_clients(remark, flow)
    settings_obj = {
        "clients": batch_cls,
        "decryption": "none", "fallbacks": []
    }
    # 显式指定 minClientVer: "1.0.0"，防止 Xray v26.7.11+ 空值默认 >=26.3.27 拒连 Clash/sing-box/旧版小火箭
    # 自动写入公网 IP 至 externalProxy，避免走 127.0.0.1 SSH 隧道开面板时二维码/链接变成 localhost
    ext_proxy = [{"forceTls": "same", "dest": server_ip, "port": port, "remark": ""}] if (server_ip and server_ip != "YOUR_SERVER_IP") else []
    stream_obj = {
        "network": net, "security": "reality", "externalProxy": ext_proxy,
        "realitySettings": {
            "show": False, "xver": 0, "target": "127.0.0.1:8443" if self_steal else f"{sni}:443", "serverNames": [sni],
            "privateKey": priv, "minClientVer": "1.0.0", "maxClientVer": "", "maxTimeDiff": 0,
            "shortIds": [sid],
            "settings": {"publicKey": pub, "fingerprint": "chrome", "serverName": "", "spiderX": "/"}
        },
        "sockopt": {"tcpKeepAliveIdle": 120, "tcpKeepAliveInterval": 20}
    }
    if submode == '1':
        stream_obj["xhttpSettings"] = {"path": "/vless-xhttp", "host": "", "mode": "auto"}
    row_inb, reused = upsert_or_reuse_inbound(remark, "", port, "vless", settings_obj, stream_obj, tag, batch_clients=batch_cls)
    _, rem_actual, proto_actual, s_raw, st_raw, tag_actual = row_inb
    inbound_tag_for_relay = tag_actual or tag
    relay_new_emails = [cl['email'] for cl in batch_cls]
    relay_reused_port = reused
    if reused:
        print("REUSED_EXISTING=1")
    print("RESULT_TYPE=LINK")
    _st_act = json.loads(st_raw or '{}')
    _rs_act = _st_act.get('realitySettings', {})
    _pbk_act = _rs_act.get('settings', {}).get('publicKey', pub)
    _sni_act = (_rs_act.get('serverNames') or [sni])[0]
    _sid_act = (_rs_act.get('shortIds') or [sid])[0]
    for idx_c, cl in enumerate(batch_cls):
        _, cl_link = build_link_from_row(rem_actual, port, proto_actual, s_raw, st_raw, client_override=cl)
        em_clean = cl['email'].replace('\t', ' ').replace('\r', '').replace('\n', '')
        print(f"SHARE_LINK_ITEM={em_clean}\t{cl_link}")
        if _st_act.get('network', net) == 'xhttp':
            _xh_act = _st_act.get('xhttpSettings', {})
            _xh_p = json.dumps(_xh_act.get('path', '/vless-xhttp'), ensure_ascii=False)
            _xh_m = json.dumps(_xh_act.get('mode', 'auto'), ensure_ascii=False)
            print(f'CLASH_YAML_ITEM={em_clean}\t- {{name: {json.dumps(em_clean, ensure_ascii=False)}, type: vless, server: "{server_ip}", port: {port}, uuid: "{cl["id"]}", udp: true, tls: true, network: xhttp, xhttp-opts: {{path: {_xh_p}, mode: {_xh_m}}}, servername: "{_sni_act}", reality-opts: {{public-key: "{_pbk_act}", short-id: "{_sid_act}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}')
        else:
            fl_y = f", flow: {cl.get('flow')}" if cl.get('flow') else ""
            print(f'CLASH_YAML_ITEM={em_clean}\t- {{name: {json.dumps(em_clean, ensure_ascii=False)}, type: vless, server: "{server_ip}", port: {port}, uuid: "{cl["id"]}", udp: true, tls: true{fl_y}, servername: "{_sni_act}", reality-opts: {{public-key: "{_pbk_act}", short-id: "{_sid_act}", support-x25519mlkem768: true}}, client-fingerprint: chrome}}')
            loon_nm = em_clean.replace('=', '-').replace(',', '-')
            fl_l = f", flow={cl.get('flow')}" if cl.get('flow') else ""
            print(f'LOON_ITEM={em_clean}\t{loon_nm} = VLESS, {server_ip}, {port}, "{cl["id"]}", transport=tcp{fl_l}, public-key="{_pbk_act}", short-id={_sid_act}, over-tls=true, sni={_sni_act}, tls-profile=chrome147, udp=true')
        if idx_c == 0 and len(batch_cls) == 1:
            print(f"SHARE_LINK={cl_link}")

elif mode == '2':
    tag = f"inbound-{port}"
    remark = node_prefix or "CF-VLESS-XHTTP-TLS"
    batch_cls = build_batch_clients(remark, "")
    settings_obj = {
        "clients": batch_cls,
        "decryption": "none", "fallbacks": []
    }
    # 自动写入优选域名（或 CF 域名）至 externalProxy，避免走 SSH 隧道开面板时二维码变成 localhost 或暴露源站 IP
    cf_ext_dest = cf_opt_host or cf_domain
    cf_ext_proxy = [{"forceTls": "same", "dest": cf_ext_dest, "port": port, "remark": ""}] if cf_ext_dest else []
    stream_obj = {
        "network": "xhttp", "security": "tls", "externalProxy": cf_ext_proxy,
        "tlsSettings": {
            "serverName": cf_domain, "minVersion": "1.2", "maxVersion": "1.3",
            "certificates": [{"certificateFile": "/etc/x-ui/cf.crt", "keyFile": "/etc/x-ui/cf.key", "ocspStapling": 0}],
            "alpn": ["h2", "http/1.1"]
        },
        "xhttpSettings": {"path": "/vless-xhttp", "mode": "packet-up"},
        "sockopt": {"tcpKeepAliveIdle": 120, "tcpKeepAliveInterval": 20, "trustedXForwardedFor": ["CF-Connecting-IP", "X-Forwarded-For"]}
    }
    row_inb, reused = upsert_or_reuse_inbound(remark, "", port, "vless", settings_obj, stream_obj, tag, batch_clients=batch_cls)
    _, rem_actual, proto_actual, s_raw, st_raw, tag_actual = row_inb
    inbound_tag_for_relay = tag_actual or tag
    relay_new_emails = [cl['email'] for cl in batch_cls]
    relay_reused_port = reused
    if reused:
        print("REUSED_EXISTING=1")
    print("RESULT_TYPE=LINK")
    for idx_c, cl in enumerate(batch_cls):
        _, cl_link = build_link_from_row(rem_actual, port, proto_actual, s_raw, st_raw, client_override=cl)
        em_clean = cl['email'].replace('\t', ' ').replace('\r', '').replace('\n', '')
        print(f"SHARE_LINK_ITEM={em_clean}\t{cl_link}")
        if idx_c == 0 and len(batch_cls) == 1:
            print(f"SHARE_LINK={cl_link}")

elif mode == '3':
    inbound_tag_for_relay = "socks-in-10855"
    relay_new_emails = []
    relay_reused_port = False
    if enable_relay and res_ip and res_port and (res_proto in ('socks', 'http') or res_ss_pass):
        settings_obj = {"auth": "noauth", "udp": True, "ip": "127.0.0.1"}
        stream_obj = {"network": "tcp", "security": "none"}
        row_hy2_socks, _ = upsert_or_reuse_inbound("Hy2-SOCKS5-Bridge", "127.0.0.1", 10855, "socks", settings_obj, stream_obj, inbound_tag_for_relay)
        inbound_tag_for_relay = row_hy2_socks[5] or inbound_tag_for_relay
    else:
        c.execute("DELETE FROM inbounds WHERE tag='socks-in-10855'")

# 为存量 REALITY 节点自动补齐 minClientVer="1.0.0" 与 sniffing/keepalive
for inb_id, sniff_raw, stream_raw in c.execute("SELECT id, sniffing, stream_settings FROM inbounds").fetchall():
    sn = json.loads(sniff_raw or '{}')
    sn.update({'enabled': True, 'destOverride': ['http', 'tls', 'quic', 'fakedns'], 'metadataOnly': False, 'routeOnly': True})
    st = json.loads(stream_raw or '{}')
    so = st.setdefault('sockopt', {})
    so.setdefault('tcpKeepAliveIdle', 120)
    so.setdefault('tcpKeepAliveInterval', 20)
    if st.get('security') == 'reality':
        rs = st.setdefault('realitySettings', {})
        if not rs.get('minClientVer'):
            rs['minClientVer'] = '1.0.0'
    c.execute("UPDATE inbounds SET sniffing=?, stream_settings=? WHERE id=?", (json.dumps(sn), json.dumps(st, indent=2), inb_id))

# 处理按入站/按用户隔离的家宽/住宅代理中转出站，支持 SS-2022 / SOCKS5 / HTTP
relay_reused_port = bool(globals().get('relay_reused_port', False))
relay_new_emails = list(globals().get('relay_new_emails', []))
relay_tag = None
relay_per_user = False
relay_valid = enable_relay and res_ip and res_port and (res_proto in ('socks', 'http') or res_ss_pass)
if inbound_tag_for_relay:
    if relay_valid and relay_reused_port and relay_new_emails:
        cand_relay_tag = f"out-res-u-{port}-{secrets.token_hex(2)}"
        relay_per_user = True
    else:
        cand_relay_tag = f"out-res-{inbound_tag_for_relay}"
        if not relay_reused_port:
            outbounds = [ob for ob in outbounds if ob.get('tag') != cand_relay_tag]
    if relay_valid:
        if res_proto in ('socks', 'http'):
            srv_obj = {"address": res_ip, "port": int(res_port)}
            if res_user:
                srv_obj["user"] = res_user
                srv_obj["pass"] = res_ss_pass
            outbounds.append({
                "tag": cand_relay_tag,
                "protocol": res_proto,
                "settings": srv_obj
            })
        else:
            outbounds.append({
                "tag": cand_relay_tag,
                "protocol": "shadowsocks",
                "settings": {
                    "address": res_ip,
                    "port": int(res_port),
                    "method": "2022-blake3-aes-256-gcm",
                    "password": res_ss_pass
                }
            })
        relay_tag = cand_relay_tag
for _ob in outbounds:
    if _ob.get("protocol") in ("shadowsocks", "socks", "http") and isinstance(_ob.get("settings"), dict) and "servers" in _ob["settings"]:
        _sv = (_ob["settings"].get("servers") or [{}])[0]
        _flat = {k: v for k, v in _sv.items() if k != "users"}
        if isinstance(_sv.get("users"), list) and _sv["users"]:
            _flat.update(_sv["users"][0])
        _ob["settings"] = _flat
cfg['outbounds'] = outbounds
valid_out_tags = {ob.get('tag') for ob in outbounds if ob.get('tag')}

old_rules = cfg.setdefault('routing', {}).setdefault('rules', [])
custom_rules = [
    r for r in old_rules
    if not (r.get('outboundTag') == 'api' and r.get('inboundTag') == ['api'])
    and not (r.get('outboundTag') == 'blocked' and bool(r.get('ip')) and set(r['ip']) <= {'geoip:private', 'geoip:cn'} and not r.get('domain') and not r.get('port') and not r.get('network') and not r.get('protocol') and not r.get('inboundTag') and not r.get('user'))
    and not (r.get('outboundTag') == 'blocked' and r.get('protocol') == ['bittorrent'] and not r.get('ip') and not r.get('domain') and not r.get('port'))
    and not (r.get('outboundTag') == 'blocked' and str(r.get('port', '')) == '25' and not r.get('ip') and not r.get('domain') and not r.get('protocol'))
    and not (r.get('outboundTag') == 'direct' and r.get('domain') in (['geosite:google'], ['domain:dl.google.com', 'domain:gvt1.com', 'domain:gvt2.com']) and not r.get('ip') and not r.get('inboundTag') and not r.get('user') and not r.get('network') and not r.get('port') and not r.get('protocol'))
    and not ((not relay_reused_port) and inbound_tag_for_relay and r.get('inboundTag') == [inbound_tag_for_relay] and str(r.get('outboundTag', '')).startswith('out-res'))
    and not (str(r.get('outboundTag', '')).startswith('out-res') and r.get('outboundTag') not in valid_out_tags)
]
if relay_tag and inbound_tag_for_relay:
    if relay_per_user and relay_new_emails:
        custom_rules.insert(0, {'type': 'field', 'user': relay_new_emails, 'outboundTag': relay_tag})
    else:
        custom_rules.append({'type': 'field', 'inboundTag': [inbound_tag_for_relay], 'outboundTag': relay_tag})
elif (not relay_tag) and inbound_tag_for_relay and relay_reused_port and relay_new_emails:
    # 复用已绑整端口落地的端口时，若本次新客户明确选直连，前置按用户直连规则防止被静默劫持进老落地
    has_inb_relay = any(
        r.get('inboundTag') == [inbound_tag_for_relay] and str(r.get('outboundTag', '')).startswith('out-res')
        for r in custom_rules
    )
    if has_inb_relay:
        custom_rules.insert(0, {'type': 'field', 'user': relay_new_emails, 'outboundTag': 'direct'})

has_relay_rule = any(str(r.get('outboundTag', '')).startswith('out-res') for r in custom_rules)
base_rules = [
    {'type': 'field', 'inboundTag': ['api'], 'outboundTag': 'api'},
    {'type': 'field', 'outboundTag': 'blocked', 'ip': ['geoip:private']},
    {'type': 'field', 'outboundTag': 'blocked', 'protocol': ['bittorrent']},
    {'type': 'field', 'outboundTag': 'blocked', 'port': '25'},
]
if not has_relay_rule:
    base_rules.append({'type': 'field', 'domain': ['domain:dl.google.com', 'domain:gvt1.com', 'domain:gvt2.com'], 'outboundTag': 'direct'})
base_rules.append({'type': 'field', 'outboundTag': 'blocked', 'ip': ['geoip:cn']})

cfg.setdefault('routing', {})['domainStrategy'] = 'IPOnDemand'
cfg['routing']['rules'] = base_rules + custom_rules

for k, v in [
    ('xrayTemplateConfig', json.dumps(cfg, indent=2)),
    ('webListen', '127.0.0.1'),
    ('webCertFile', '/etc/x-ui/panel_local.crt'),
    ('webKeyFile', '/etc/x-ui/panel_local.key'),
    ('subEnable', 'false'),
    ('subListen', '127.0.0.1'),
]:
    c.execute("DELETE FROM settings WHERE key=?", (k,))
    c.execute("INSERT INTO settings (key, value) VALUES (?, ?)", (k, v))

conn.commit()
conn.execute("VACUUM")
conn.close()
PYEOF
chmod 600 /etc/x-ui/x-ui.db 2>/dev/null || true

# 方案 3：部署 Hysteria 2 + 20000-50000 端口跳跃
HY2_LINK=""
if [ "$MODE" = "3" ]; then
    HY2_PASS=""
    HY2_OBFS_PASS=""
    if [ -f /etc/hysteria/config.yaml ]; then
        HY2_PASS=$(awk '/^auth:/{s="auth";next} /^[^ ]/{s=""} s=="auth" && /^[[:space:]]*password:[[:space:]]*/ {sub(/^[[:space:]]*password:[[:space:]]*/, ""); sub(/[[:space:]]+#.*$/, ""); print; exit}' /etc/hysteria/config.yaml | tr -d '\r\n' | sed 's/^["'\'']//; s/["'\'']$//' || true)
        HY2_OBFS_PASS=$(awk '/^obfs:/{s="obfs";next} /^[^ ]/{s=""} s=="obfs" && /^[[:space:]]*password:[[:space:]]*/ {sub(/^[[:space:]]*password:[[:space:]]*/, ""); sub(/[[:space:]]+#.*$/, ""); print; exit}' /etc/hysteria/config.yaml | tr -d '\r\n' | sed 's/^["'\'']//; s/["'\'']$//' || true)
    fi
    if ! command -v hysteria >/dev/null 2>&1; then
        bash <(curl -fsSL --connect-timeout 15 --max-time 180 --retry 2 --retry-delay 2 https://get.hy2.sh/)
    fi
    HY2_PIN=$(openssl x509 -in /etc/hysteria/server.crt -noout -sha256 -fingerprint | cut -d'=' -f2)
    HY2_PASS="${HY2_PASS:-$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 16)}"

    if [ "${MEM_MB:-1000}" -le 700 ]; then
        HY2_STREAM_WIN=6291456; HY2_CONN_WIN=15728640
    else
        HY2_STREAM_WIN=8388608; HY2_CONN_WIN=20971520
    fi

    if [[ "$HY2_BRUTAL" =~ ^[Yy]$ ]]; then
        IGNORE_BW="false"
        BW_BLOCK="bandwidth:
  up: 500 mbps
  down: 100 mbps"
    else
        IGNORE_BW="true"
        BW_BLOCK="# bandwidth:
#   up: 500 mbps
#   down: 100 mbps"
    fi

    if [[ "$ENABLE_RELAY" =~ ^[Yy]$ ]] && [ -n "$RES_IP" ] && [ -n "$RES_PORT" ] && { [ "${RES_PROTO:-ss}" = "socks" ] || [ "${RES_PROTO:-ss}" = "http" ] || [ -n "$RES_SS_PASS" ]; }; then
        ACL_GEOIP_LINE=""
        ACL_CN_LINE=""
        OUTBOUND_BLOCK="outbounds:
  - name: residential-landing
    type: socks5
    socks5:
      addr: 127.0.0.1:10855"
    else
        HY2_DIRECT_MODE="4"
        has_ipv4_egress || HY2_DIRECT_MODE="6"
        ACL_GEOIP_LINE="  geoip: /usr/local/x-ui/bin/geoip.dat"
        ACL_CN_LINE="    - reject(geoip:cn)"
        OUTBOUND_BLOCK="outbounds:
  - name: direct
    type: direct
    direct:
      mode: ${HY2_DIRECT_MODE}"
    fi

    HY2_LINKS_FILE="${SCRIPT_TMPDIR}/hy2_links.txt"
    HY2_CLASH_FILE="${SCRIPT_TMPDIR}/hy2_clash.txt"
    (umask 077; : > "$HY2_LINKS_FILE"; : > "$HY2_CLASH_FILE")
    URI_HOST="$SERVER_IP"
    [[ "$URI_HOST" == *:* && "$URI_HOST" != \[* ]] && URI_HOST="[${URI_HOST}]"
    HY2_PRE="${NODE_PREFIX:-Hy2-PortHopping}"
    HY2_SNI="${HY2_SNI:-addons.mozilla.org}"
    # 自签证书需 insecure=1 / skip-cert-verify: true 跳过 CA 链校验，同时保留 pinSHA256 / fingerprint 严格锁定指纹
    HY2_INSEC="1"
    HY2_SCV="true"
    HY2_OBFS_BLOCK=""
    HY2_OBFS_Q=""
    HY2_OBFS_CLASH=""
    if [[ "${HY2_OBFS:-n}" =~ ^[Yy]$ ]]; then
        HY2_OBFS_PASS="${HY2_OBFS_PASS:-$(openssl rand -base64 24 | tr -dc 'a-zA-Z0-9' | head -c 24)}"
        HY2_OBFS_ENC=$(HY2_OBFS_PASS="$HY2_OBFS_PASS" python3 -c "import os, urllib.parse; print(urllib.parse.quote(os.environ['HY2_OBFS_PASS'], safe=''))")
        HY2_OBFS_SAFE=$(printf '%s' "$HY2_OBFS_PASS" | sed 's/\\/\\\\/g; s/"/\\"/g')
        HY2_OBFS_Q="&obfs=salamander&obfs-password=${HY2_OBFS_ENC}"
        HY2_OBFS_CLASH=", obfs: salamander, obfs-password: \"${HY2_OBFS_SAFE}\""
        HY2_OBFS_BLOCK="obfs:
  type: salamander
  salamander:
    password: \"${HY2_OBFS_SAFE}\""
    fi
    HY2_HAS_USERPASS=0
    HY2_HAS_SINGLE_PASS=0
    if [ -f /etc/hysteria/config.yaml ]; then
        grep -q "type: userpass" /etc/hysteria/config.yaml && HY2_HAS_USERPASS=1
        grep -q "type: password" /etc/hysteria/config.yaml && HY2_HAS_SINGLE_PASS=1
    fi
    if [ "${CLIENT_COUNT:-1}" -le 1 ] && [ -z "${CLIENT_REMARKS:-}" ] && [ "$HY2_HAS_USERPASS" -eq 0 ]; then
        HY2_AUTH_BLOCK="auth:
  type: password
  password: \"$(printf '%s' "$HY2_PASS" | sed 's/\\/\\\\/g; s/"/\\"/g')\""
        HY2_RAND_SUF=$(python3 -c 'import secrets; print("".join(secrets.choice("abcdefghijklmnopqrstuvwxyz") for _ in range(8)))')
        HY2_PASS_ENC=$(HY2_PASS="$HY2_PASS" python3 -c "import os, urllib.parse; print(urllib.parse.quote(os.environ['HY2_PASS'], safe=''))")
        HY2_REM_ENC=$(HY2_REM="${HY2_PRE}-${HY2_RAND_SUF}" python3 -c "import os, urllib.parse; print(urllib.parse.quote(os.environ['HY2_REM'], safe=''))")
        HY2_LINK="hysteria2://${HY2_PASS_ENC}@${URI_HOST}:${LISTEN_PORT}?insecure=${HY2_INSEC}&sni=${HY2_SNI}&pinSHA256=${HY2_PIN}&mport=20000-50000${HY2_OBFS_Q}#${HY2_REM_ENC}"
        HY2_SAFE_NAME=$(printf '%s' "${HY2_PRE}-${HY2_RAND_SUF}" | sed 's/\\/\\\\/g; s/"/\\"/g')
        HY2_SAFE_PASS=$(printf '%s' "${HY2_PASS}" | sed 's/\\/\\\\/g; s/"/\\"/g')
        printf '%s\n' "- {name: \"${HY2_SAFE_NAME}\", type: hysteria2, server: \"${SERVER_IP}\", port: ${LISTEN_PORT}, password: \"${HY2_SAFE_PASS}\", ports: \"20000-50000\", sni: \"${HY2_SNI}\", fingerprint: \"${HY2_PIN}\"${HY2_OBFS_CLASH}, skip-cert-verify: ${HY2_SCV}}" >> "$HY2_CLASH_FILE"
    else
        if [ "$HY2_HAS_SINGLE_PASS" -eq 1 ] && [ "${FORCE_HY2_MIGRATE:-0}" != "1" ]; then
            echo "[错误] 检测到现有 Hysteria 2 为单密码模式，切换为多用户 userpass 会使旧单密码客户端失效！" >&2
            echo "       如确认迁移，请先备份 /etc/hysteria/config.yaml 后附加 FORCE_HY2_MIGRATE=1 重跑。" >&2
            exit 1
        fi
        [ -f /etc/hysteria/config.yaml ] && cp -a /etc/hysteria/config.yaml "/etc/hysteria/config.yaml.bak.$(date +%s)" 2>/dev/null || true
        HY2_AUTH_BLOCK="auth:
  type: userpass
  userpass:"
        # 保留现有 userpass 中的历史客户（若存在）
        if [ "$HY2_HAS_USERPASS" -eq 1 ]; then
            OLD_UP=$(awk '/userpass:/{f=1;next} /^[^ ]/{f=0} f && /^    [^ ]+:/{print}' /etc/hysteria/config.yaml || true)
            [ -n "$OLD_UP" ] && HY2_AUTH_BLOCK="${HY2_AUTH_BLOCK}
${OLD_UP}"
        fi
        mapfile -t _HY2_REMS < <(CLIENT_REMARKS="${CLIENT_REMARKS:-}" python3 -c 'import os,re; s=os.environ.get("CLIENT_REMARKS",""); [print(p.strip()) for p in re.split(r"[,，]+", s) if p.strip()]')
        for ((_hi=0; _hi<CLIENT_COUNT; _hi++)); do
            _hsuf="${_HY2_REMS[$_hi]:-}"
            _hsuf=$(printf "%s" "$_hsuf" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g' | tr '\t\r\n' '   ')
            [ -z "$_hsuf" ] && _hsuf=$(python3 -c 'import secrets; print("".join(secrets.choice("abcdefghijklmnopqrstuvwxyz") for _ in range(8)))')
            _huser="u$(python3 -c 'import secrets; print("".join(secrets.choice("abcdefghijklmnopqrstuvwxyz0123456789") for _ in range(6)))')"
            _hpass=$(python3 -c 'import secrets; print("".join(secrets.choice("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") for _ in range(20)))')
            HY2_AUTH_BLOCK="${HY2_AUTH_BLOCK}
    ${_huser}: \"${_hpass}\""
            _hlabel=$(printf '%s' "${HY2_PRE}-${_hsuf}" | tr '\t\r\n' '   ')
            _hrem_enc=$(HY2_REM="$_hlabel" python3 -c "import os, urllib.parse; print(urllib.parse.quote(os.environ['HY2_REM'], safe=''))")
            _hlink="hysteria2://${_huser}:${_hpass}@${URI_HOST}:${LISTEN_PORT}?insecure=${HY2_INSEC}&sni=${HY2_SNI}&pinSHA256=${HY2_PIN}&mport=20000-50000${HY2_OBFS_Q}#${_hrem_enc}"
            printf "%s\t%s\n" "$_hlabel" "$_hlink" >> "$HY2_LINKS_FILE"
            _hlabel_safe=$(printf '%s' "$_hlabel" | sed 's/\\/\\\\/g; s/"/\\"/g')
            printf '%s\n' "- {name: \"${_hlabel_safe}\", type: hysteria2, server: \"${SERVER_IP}\", port: ${LISTEN_PORT}, password: \"${_huser}:${_hpass}\", ports: \"20000-50000\", sni: \"${HY2_SNI}\", fingerprint: \"${HY2_PIN}\"${HY2_OBFS_CLASH}, skip-cert-verify: ${HY2_SCV}}" >> "$HY2_CLASH_FILE"
            if [ "$CLIENT_COUNT" -eq 1 ]; then
                HY2_LINK="$_hlink"
            fi
        done
    fi

    (
    umask 077
    cat << EOF > /etc/hysteria/config.yaml
listen: :${LISTEN_PORT}
${BW_BLOCK}
ignoreClientBandwidth: ${IGNORE_BW}
quic:
  initStreamReceiveWindow: ${HY2_STREAM_WIN}
  maxStreamReceiveWindow: ${HY2_STREAM_WIN}
  initConnReceiveWindow: ${HY2_CONN_WIN}
  maxConnReceiveWindow: ${HY2_CONN_WIN}
  maxIdleTimeout: 30s
  keepAlivePeriod: 10s
tls:
  sniGuard: disable
  cert: /etc/hysteria/server.crt
  key: /etc/hysteria/server.key
${HY2_AUTH_BLOCK}
${HY2_OBFS_BLOCK}
acl:
${ACL_GEOIP_LINE}
  inline:
    - reject(all, tcp/25)
    - reject(all, udp/25)
    - reject(127.0.0.0/8)
    - reject(10.0.0.0/8)
    - reject(172.16.0.0/12)
    - reject(192.168.0.0/16)
    - reject(169.254.0.0/16)
    - reject(::1/128)
    - reject(fc00::/7)
    - reject(fe80::/10)
${ACL_CN_LINE}
masquerade:
  type: proxy
  proxy:
    url: https://${HY2_SNI}/
    rewriteHost: true
${OUTBOUND_BLOCK}
EOF
    )
    id -u hysteria >/dev/null 2>&1 && chown -R hysteria:hysteria /etc/hysteria || true
    chmod 644 /etc/hysteria/server.crt
    chmod 640 /etc/hysteria/server.key /etc/hysteria/config.yaml

    # 检测是否已有 sing-box 端口跳跃服务占用 UDP 20000-50000 区间
    _conflict_sb=$(systemctl list-units --type=service --state=active --no-legend 'sb-hy2-hopping-*.service' 2>/dev/null | awk '{print $1}' | head -n 1 || true)
    if [ -n "$_conflict_sb" ]; then
        echo "[错误] 检测到本机已启用 ${_conflict_sb} 占用 UDP 20000-50000 端口跳跃区间，请先停用冲突服务后再部署。" >&2
        exit 1
    fi
    # 覆盖端口跳跃服务前先停止旧实例，确保修改监听端口时旧 PREROUTING 转发规则被干净卸载
    systemctl stop hy2-port-hopping.service 2>/dev/null || true
    cat << EOF > /etc/systemd/system/hy2-port-hopping.service
[Unit]
Description=Hysteria 2 Port Hopping (IPv4/IPv6 Idempotent)
After=network.target

[Service]
Type=oneshot
ExecStart=/bin/sh -ec 'iptables -t nat -C PREROUTING -p udp -m addrtype --dst-type LOCAL --dport 20000:50000 -j REDIRECT --to-ports ${LISTEN_PORT} 2>/dev/null || iptables -t nat -A PREROUTING -p udp -m addrtype --dst-type LOCAL --dport 20000:50000 -j REDIRECT --to-ports ${LISTEN_PORT}; if command -v ip6tables >/dev/null 2>&1; then ip6tables -t nat -C PREROUTING -p udp -m addrtype --dst-type LOCAL --dport 20000:50000 -j REDIRECT --to-ports ${LISTEN_PORT} 2>/dev/null || ip6tables -t nat -A PREROUTING -p udp -m addrtype --dst-type LOCAL --dport 20000:50000 -j REDIRECT --to-ports ${LISTEN_PORT} 2>/dev/null || true; fi; sysctl -w net.netfilter.nf_conntrack_max=${CONN_MAX} net.netfilter.nf_conntrack_udp_timeout=30 net.netfilter.nf_conntrack_udp_timeout_stream=60 >/dev/null 2>&1 || true'
ExecStop=/bin/sh -c 'iptables -t nat -D PREROUTING -p udp -m addrtype --dst-type LOCAL --dport 20000:50000 -j REDIRECT --to-ports ${LISTEN_PORT} 2>/dev/null || true; ip6tables -t nat -D PREROUTING -p udp -m addrtype --dst-type LOCAL --dport 20000:50000 -j REDIRECT --to-ports ${LISTEN_PORT} 2>/dev/null || true'
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload && systemctl enable --now hy2-port-hopping.service
    systemctl enable --now hysteria-server >/dev/null 2>&1 || true
    systemctl restart hysteria-server || true
    sleep 2
    if ! systemctl is-active --quiet hysteria-server; then
        echo "[错误] hysteria-server 启动失败，最近日志如下：" >&2
        journalctl -u hysteria-server -n 20 --no-pager >&2 || true
        exit 1
    fi
fi

# 每周日 04:00 平滑重启 x-ui 释放内存缓存
if command -v crontab >/dev/null 2>&1; then
    ( (crontab -l 2>/dev/null | grep -v "systemctl restart x-ui") || true; echo "0 4 * * 0 systemctl restart x-ui" ) | crontab - 2>/dev/null || true
fi
systemctl enable --now x-ui >/dev/null 2>&1 || true
systemctl restart x-ui || true
sleep 2
if ! systemctl is-active --quiet x-ui; then
    echo "[错误] x-ui 服务重启后未能保持运行，正在输出日志并自动回滚数据库..." >&2
    journalctl -u x-ui -n 25 --no-pager >&2 || true
    if [ -n "${_db_bak:-}" ] && [ -f "$_db_bak" ]; then
        cp -f "$_db_bak" /etc/x-ui/x-ui.db
        chmod 600 /etc/x-ui/x-ui.db 2>/dev/null || true
        systemctl restart x-ui 2>/dev/null || true
        echo "[恢复] 已自动还原备份数据库 ${_db_bak} 并尝试恢复 x-ui 服务。" >&2
    fi
    XUI_STOPPED_BY_SCRIPT=0
    exit 1
fi
XUI_STOPPED_BY_SCRIPT=0

PANEL_PORT=$(python3 -c "import sqlite3; r=sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"SELECT value FROM settings WHERE key='webPort' LIMIT 1\").fetchone(); print(r[0].strip() if r and r[0] else '54321')" 2>/dev/null | tr -dc '0-9' || true)
PANEL_PORT="${PANEL_PORT:-54321}"
PANEL_PATH=$(python3 -c "import sqlite3; r=sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"SELECT value FROM settings WHERE key='webBasePath' LIMIT 1\").fetchone(); print(r[0].strip().strip('/') if r and r[0] else '')" 2>/dev/null || true)
PANEL_SCHEME=$(python3 -c "import sqlite3; r=sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"SELECT value FROM settings WHERE key='webCertFile' LIMIT 1\").fetchone(); print('https' if r and r[0] and r[0].strip() else 'http')" 2>/dev/null || echo "http")
PANEL_USER=$(python3 -c "import sqlite3; r=sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"SELECT username FROM users LIMIT 1\").fetchone(); print(r[0].strip() if r and r[0] else 'admin')" 2>/dev/null || echo "admin")
PANEL_USER="${PANEL_USER:-admin}"
SSH_PORT_NOW=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2; exit}' )
SSH_PORT_NOW="${SSH_PORT_NOW:-22}"
SSH_P_FLAG=""
[ "$SSH_PORT_NOW" != "22" ] && SSH_P_FLAG="-p ${SSH_PORT_NOW} "

echo ""
printf "${GREEN}==================================================================${R}\n"
printf "  ${GREEN}部署完成！服务状态验收：${R}\n"
printf "  ${SKY}- x-ui          :${R} ${GREEN}%s${R}\n" "$(systemctl is-active x-ui 2>/dev/null || true)"
[ "$MODE" = "3" ] && printf "  ${SKY}- hysteria      :${R} ${GREEN}%s${R}\n" "$(systemctl is-active hysteria-server 2>/dev/null || true)"
printf "  ${SKY}- Xray 内核     :${R} ${PINK}%s${R}\n" "$($XRAY_BIN version | head -n 1 || true)"
printf "${YELLOW}==================================================================${R}\n"
printf "  ${YELLOW}【3x-ui 面板安全访问指南】${R} ${ORANGE}(已锁死 127.0.0.1:%s，公网直连会拒绝访问属正常！)${R}\n" "${PANEL_PORT}"
printf "${YELLOW}==================================================================${R}\n"
printf "  ${WHITE}第 1 步：${R}在${ORANGE}【自己电脑】${R}按 Win+R 输 cmd 回车（Mac 开终端，${ORANGE}千万别在 FinalShell/VPS 里敲！${R}），复制运行：\n\n"
printf "  ${GREEN}ssh %s-L %s:127.0.0.1:%s root@%s${R}\n\n" "${SSH_P_FLAG}" "${PANEL_PORT}" "${PANEL_PORT}" "${SERVER_IP}"
printf "  ${DIM}（提示：输入 VPS root 密码时屏幕不显示字符属正常，输完回车；登录成功后黑框窗口【不要关闭】！）${R}\n"
printf "  ${WHITE}第 2 步：${R}打开自己电脑浏览器访问下方本地地址：\n"
printf "  ${CYAN}%s://127.0.0.1:%s/%s${R}\n" "${PANEL_SCHEME}" "${PANEL_PORT}" "${PANEL_PATH}"
if [ -n "${FRESH_XUI_PASS:-}" ]; then
    printf "  ${WHITE}面板账号：${R}${CYAN}%s${R}    ${WHITE}初始密码：${R}${GREEN}%s${R}\n" "${PANEL_USER}" "${FRESH_XUI_PASS}"
    printf "  ${ORANGE}PS：请立刻截图或复制上方【面板账号、初始密码、SSH 隧道命令与本地地址】到备忘录保存！${R}\n"
    printf "  ${ORANGE}    3x-ui 密码采用不可逆加密存库，窗口关闭后无法再次查回明文！${R}\n"
    unset FRESH_XUI_PASS
else
    printf "  ${WHITE}面板账号：${R}${CYAN}%s${R}  ${DIM}（沿用原面板密码；密码不可逆加密存库，无法反查明文）${R}\n" "${PANEL_USER}"
    printf "  ${ORANGE}PS：请将上方【SSH 隧道命令与本地网址】保存到备忘录；日后随时可跑模式 [6] 只读复查。${R}\n"
fi
printf "  ${WHITE}第 3 步：${R}浏览器若提示“不是私密连接”，点${GREEN}「高级」->「继续前往」${R}（本地自签证书正常现象）。\n"
printf "  ${DIM}（忘记密码时，在 VPS 终端运行一键重设：/usr/local/x-ui/x-ui setting -username %s -password 你的新密码 && systemctl restart x-ui）${R}\n" "${PANEL_USER}"
if [ -n "${SETUP_RESULT_FILE:-}" ] && [ -f "$SETUP_RESULT_FILE" ]; then
    if grep -q "^REUSED_EXISTING=1" "$SETUP_RESULT_FILE"; then
        printf "${DIM}------------------------------------------------------------------${R}\n"
        printf "  ${ORANGE}[提示] 检测到端口 %s 已存在入站节点，已复用原节点凭据并同步更新路由规则。${R}\n" "${LISTEN_PORT}"
    fi
    if grep -q "RESULT_TYPE=RESIDENTIAL_SS" "$SETUP_RESULT_FILE"; then
        printf "${DIM}------------------------------------------------------------------${R}\n"
        printf "  ${PINK}【家宽落地 SS-2022 中转凭据】${R}${DIM}（请复制到前置优化机脚本中）：${R}\n"
        grep -E "^SS_(IP|PORT|PASS)=" "$SETUP_RESULT_FILE" | sed 's/^/  /'
    elif grep -q "RESULT_TYPE=LINK" "$SETUP_RESULT_FILE"; then
        printf "${DIM}------------------------------------------------------------------${R}\n"
        LINK_COUNT=$(grep -c "^SHARE_LINK_ITEM=" "$SETUP_RESULT_FILE" 2>/dev/null || echo 0)
        if [ "$LINK_COUNT" -le 1 ]; then
            printf "  ${GREEN}【客户端导入链接】${R}${DIM}（请先关掉客户端顶部总开关再测速！）：${R}\n"
            SHARE_URL=$(grep "^SHARE_LINK=" "$SETUP_RESULT_FILE" | cut -d'=' -f2- || true)
            [ -z "$SHARE_URL" ] && SHARE_URL=$(grep "^SHARE_LINK_ITEM=" "$SETUP_RESULT_FILE" | head -n 1 | cut -f2- || true)
            printf "  ${WHITE}%s${R}\n" "${SHARE_URL}"
            if command -v qrencode >/dev/null 2>&1 && [ -n "$SHARE_URL" ]; then
                printf "  ${CYAN}【手机扫码导入（Shadowrocket / v2rayNG / Stash）】：${R}\n"
                qrencode -t ANSIUTF8 -m 1 "$SHARE_URL" || true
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
            done < <(grep "^SHARE_LINK_ITEM=" "$SETUP_RESULT_FILE")
        fi
    fi
    if grep -q "^CLASH_YAML_ITEM=" "$SETUP_RESULT_FILE"; then
        printf "\n  ${CYAN}【Clash / Mihomo 节点配置（单行片段，可贴入已有配置 proxies）】：${R}\n"
        _mihomo_lines=()
        while IFS=$'\t' read -r _cem _cy; do
            [ -z "$_cy" ] && continue
            printf "  ${WHITE}%s${R}\n" "$_cy"
            _mihomo_lines+=("$_cy")
        done < <(grep "^CLASH_YAML_ITEM=" "$SETUP_RESULT_FILE")
        emit_mihomo_base_yaml "mihomo-config.yaml" "${_mihomo_lines[@]}"
    fi
    if grep -q "^LOON_ITEM=" "$SETUP_RESULT_FILE"; then
        printf "\n  ${CYAN}【Loon 原生节点配置（已适配 Xray v26 REALITY，直接贴入 [Proxy]）】：${R}\n"
        while IFS=$'\t' read -r _lem _ly; do
            [ -z "$_ly" ] && continue
            printf "  ${WHITE}%s${R}\n" "$_ly"
        done < <(grep "^LOON_ITEM=" "$SETUP_RESULT_FILE")
    fi
    rm -f "$SETUP_RESULT_FILE"
fi
if [ "$MODE" = "2" ]; then
    printf "${YELLOW}------------------------------------------------------------------${R}\n"
    printf "  ${YELLOW}【Cloudflare 后台 4 步检查清单 & 防坑必看】：${R}\n"
    printf "  ${GREEN}1.${R} DNS 添加 A 记录: ${CYAN}%s${R} -> ${CYAN}%s${R}（${ORANGE}务必开启小黄云 Proxied${R}）\n" "${CF_DOMAIN}" "${SERVER_IP}"
    printf "  ${GREEN}2.${R} SSL/TLS 加密模式必须选: ${GREEN}Full（完全）${R}（勿选 Flexible 或 Full Strict，防 525/526）\n"
    printf "  ${GREEN}3.${R} 云厂商安全组放行: ${CYAN}TCP %s${R}（CF 免费 HTTPS 端口仅支持 443/2053/2083/2087/2096/8443）\n" "${LISTEN_PORT}"
    printf "  ${GREEN}4.${R} ${ORANGE}国内防超时优选技巧：${R}若直连自己域名超时（CF 免费段 IP 国内常丢包），在客户端编辑节点，\n"
    printf "     ${WHITE}仅把「地址(Address)」改为 CF 优选域名（如 www.visa.com.hk）或优选 IP${R}，\n"
    printf "     ${WHITE}Host 与 SNI 保持 %s 不变${R}；测试前请${ORANGE}先关掉客户端总开关并用 4G/5G 测速${R}！\n" "${CF_DOMAIN}"
fi
if [ -n "${HY2_LINKS_FILE:-}" ] && [ -s "$HY2_LINKS_FILE" ] && [ "${CLIENT_COUNT:-1}" -gt 1 ]; then
    printf "${DIM}------------------------------------------------------------------${R}\n"
    printf "  ${PINK}【本次批量生成 %s 个 Hysteria 2 客户链接】：${R}\n" "${CLIENT_COUNT}"
    IDX_H=0
    while IFS=$'\t' read -r _hl _hu; do
        [ -z "$_hu" ] && continue
        IDX_H=$((IDX_H + 1))
        printf "  ${CYAN}[%d] %s${R}\n  ${WHITE}%s${R}\n" "$IDX_H" "$_hl" "$_hu"
    done < "$HY2_LINKS_FILE"
    rm -f "$HY2_LINKS_FILE"
elif [ -n "$HY2_LINK" ]; then
    [ -n "${HY2_LINKS_FILE:-}" ] && rm -f "$HY2_LINKS_FILE"
    printf "${DIM}------------------------------------------------------------------${R}\n"
    printf "  ${PINK}【Hysteria 2 导入链接】：${R}\n"
    printf "  ${WHITE}%s${R}\n" "${HY2_LINK}"
    if command -v qrencode >/dev/null 2>&1; then
        printf "  ${CYAN}【手机扫码导入（Shadowrocket / v2rayNG / Stash）】：${R}\n"
        qrencode -t ANSIUTF8 -m 1 "$HY2_LINK" || true
    fi
fi
if [ -n "${HY2_CLASH_FILE:-}" ] && [ -s "$HY2_CLASH_FILE" ]; then
    printf "\n  ${CYAN}【Clash / Mihomo 节点配置（单行片段，可贴入已有配置 proxies）】：${R}\n"
    _hy2_mihomo_lines=()
    while IFS= read -r _hcy; do
        [ -z "$_hcy" ] && continue
        printf "  ${WHITE}%s${R}\n" "$_hcy"
        _hy2_mihomo_lines+=("$_hcy")
    done < "$HY2_CLASH_FILE"
    emit_mihomo_base_yaml "mihomo-hy2-config.yaml" "${_hy2_mihomo_lines[@]}"
    rm -f "$HY2_CLASH_FILE"
fi
echo -e "${CYAN}══════════════════════════════════════════════════════════════════"
echo -e "  本脚本由 猫e/acc (CatEacc) 维护提供"
echo -e "  GitHub : https://github.com/CatEacc/vps-xray-runbook"
echo -e "  TG 频道: https://t.me/CatCryptoMaster"
echo -e "══════════════════════════════════════════════════════════════════${NC}"
