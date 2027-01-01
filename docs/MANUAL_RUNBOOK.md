# Xray-core & 3x-ui 底层手动运维手册（阶段零 ～ 阶段八）

> 本文档为 [`CatEacc/vps-xray-runbook`](../README.md) 的完整底层原理解析与纯手动配置参考。如果你只想快速部署，直接返回主页运行一键脚本 `setup.sh` 或 `pure.sh` 即可。

---

## 阶段零：顶层架构决策 —— 机房机器（DC） vs 家宽机器（Residential）

在动手部署前，建议先明确机器属于**机房商业 VPS** 还是**原生住宅家宽 VPS**，二者的网络环境与 ISP 策略差异很大。

### 1. 机房机 vs 家宽机 核心属性对比

| 维度 / 特征 | 机房商业机器（DC / Cloud VPS）<br>*(例：DMIT / AWS / RackNerd / BandwagonHOST)* | 原生家庭宽带机器（Residential VPS）<br>*(例：AT&T / Verizon / HiNet 等住宅 ISP)* |
| :--- | :--- | :--- |
| **IP 纯净度与风控** | 机房 ASN（Hosting/DataCenter），较易触发流媒体 / AI 服务 / 银行风控或验证码。 | **原生住宅 ISP**，流媒体与风控信任度极高。 |
| **国际线路质量** | 可选 CN2 GIA / 9929 / CMIN2 / BGP 优质骨干网，晚高峰低延迟、低丢包。 | 普通民用国际互联，晚高峰跨洋丢包率可能达 20%~40%，无回国线路优化。 |
| **入站 80 / 443 端口** | **通常完全开放**，具备标准 Web 承载能力。 | [注意] **多数民用 ISP 阻断或受限**（屏蔽 80，部分光猫防火墙拦截 443）。 |
| **端口选型建议** | 有独立 IP 且 443 空闲时**优先推荐 `443`**（最贴近常规 HTTPS 行为）；若 443 被占或为 NAT 机，自定义端口（如 `8443` / `2053` / 高位端口）同样可行。 | **避开 80 / 443**，推荐使用 **10000～60000 的随机高位端口**。 |
| **在架构中的最佳定位** | **【前置迎宾机 / 链式中转站】**<br>利用优质回国线路承载 REALITY / XHTTP / Hy2 吞吐。 | **【后端纯净落地机 / 住宅出口】**<br>仅放行前置中转机连入，不向公网裸露。 |

---

### 2. 【机房机器】标准执行思路

* **核心目标**：发挥 BGP / 优化线路速度，通过标准 HTTPS 伪装（REALITY / XHTTP）或 CDN 隐藏源站。
* **执行步骤**：
  1. **系统底层优化**：1GB Swap 气囊、`net.mptcp.enabled = 0`、BBR + 按内存分档读写缓冲区、IPv4 优先。
  2. **外部安全组**：AWS / 阿里云 / 腾讯云等需在控制台安全组放行对应 TCP 端口（使用 Hy2 端口跳跃时另放行对应 UDP 端口段）。
  3. **协议配置**：
     * **方案 1（纯 TCP/H2 稳态）**：**VLESS + REALITY**（推荐 `raw + xtls-rprx-vision` 或 `xhttp`），优先推荐 `443` 端口（亦可自定义）；
     * **方案 2（CDN 隐身 / 晚高峰兜底）**：**VLESS + XHTTP + TLS**（监听 `2053` 等 CF 支持端口），套 Cloudflare Anycast；
     * **方案 3（弱网抗丢包）**：**Hysteria 2** + `20000-50000` 端口跳跃（若同机已跑 TCP 443 REALITY，建议 Hy2 错开监听如 UDP `8443`）。
  4. **管理安全**：面板锁死 `127.0.0.1`，通过 `~/.ssh/config` 本地端口转发（`LocalForward`）访问。

---

### 3. 【家宽机器】标准执行思路

* **核心目标**：保护原生住宅 IP 纯净度，绕开民用 ISP 端口限制，作为后端纯净落地出口。
* **执行步骤**：
  1. **系统底层优化**：同机房机（Swap、BBR、日志收敛、`net.mptcp.enabled = 0`）。
  2. **端口选型**：避开 `80` / `443`（AT&T / Spectrum / Cox 等民用 ISP 普遍拦截），选用 **10000～60000 随机高位端口**（如 `20001`、`30001`、`40001`）。
  3. **定位为后端落地**：在落地机部署 **Shadowsocks-2022 (`2022-blake3-aes-256-gcm`)** 或 VLESS，配合 `nftables` 仅放行前置中转机 IP 连入。
  4. **驻地真家宽（家用光猫 `/26` 合租 + Windows Hyper-V 母鸡）专项加固**（详见阶段四第 3 节）：
     * 出口拒 `UDP 443`（QUIC）保护光猫 `8,192` 状态表防首包 `1000ms` 重传；关闭 Hyper-V 虚拟网卡有缺陷的 `GRO` 合包；按需屏蔽 `hv_balloon` 防母鸡抽内存。

---

## 阶段一：系统底层、内存保命与高并发内核

### 1. 基础环境、原子钟对时、Swap 保命与日志限额
```bash
# 1. 软件更新与依赖安装
export DEBIAN_FRONTEND=noninteractive
apt update -y && apt upgrade -y && apt install -y curl wget unzip chrony iptables nftables iptables-persistent sqlite3 fail2ban python3 python3-systemd

# 2. 原子钟同步（解决 REALITY maxTimeDiff / Hy2 握手时间差导致的拒连）
systemctl enable --now chrony 2>/dev/null || true
chronyc makestep 2>/dev/null || true
timedatectl set-timezone Asia/Shanghai 2>/dev/null || true
systemctl restart cron 2>/dev/null || true

# 3. 创建 1GB Swap（512M / 1G 小内存防 OOM 气囊；仅当 swapon 成功才写入 fstab 并带 nofail 防启动卡死）
if [ ! -f /swapfile ]; then
    fallocate -l 1G /swapfile 2>/dev/null || dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none
    chmod 600 /swapfile && mkswap /swapfile
    swapon /swapfile 2>/dev/null || { rm -f /swapfile; dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none; chmod 600 /swapfile; mkswap /swapfile; swapon /swapfile 2>/dev/null || rm -f /swapfile; }
fi
if swapon --show=NAME --noheadings 2>/dev/null | grep -qx "/swapfile"; then
    grep -q "/swapfile" /etc/fstab || echo "/swapfile none swap sw,nofail 0 0" >> /etc/fstab
    if [ -f /swap.img ] && [ "$(stat -c%s /swap.img 2>/dev/null || echo 1073741824)" -lt 943718400 ]; then
        swapoff /swap.img 2>/dev/null || true
        sed -i '\|/swap\.img|d' /etc/fstab
        rm -f /swap.img
    fi
fi

# 3.5 主机层默认永久封禁出站 TCP 25（独立 smtp_guard 表，防恶意发信拖黑 IP，不影响 465/587/993）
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
nft -f /etc/nftables.d/smtp-guard.nft 2>/dev/null || true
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
systemctl daemon-reload && systemctl enable --now smtp-guard.service 2>/dev/null || true

# 3.6 CVE-2026-157840 (ConfusedTCP)：双栈主机零重启独立 nftables 表拦截伪造 127.0.0.6 的外部 ICMPv4 报文（内核 < 7.4 且未全局禁 IPv6 时启用）
if [ "$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null || echo 0)" != "1" ]; then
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
    nft -f /etc/nftables.d/confused-tcp-guard.nft 2>/dev/null || true
    cat << 'EOF' > /etc/systemd/system/confused-tcp-guard.service
[Unit]
Description=CVE-2026-157840 ConfusedTCP nftables Guard
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /etc/nftables.d/confused-tcp-guard.nft
ExecStop=/usr/sbin/nft delete table ip confused_tcp_guard

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload && systemctl enable --now confused-tcp-guard.service 2>/dev/null || true
fi

# 4. 日志上限与内存映射收敛（使用 drop-in 独立文件，不覆盖系统原厂 journald.conf）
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

# 4.1 配置 3x-ui 日志自动轮转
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

# 4.5 关闭后台 apt-daily / unattended-upgrades 防 512M/1G 小鸡突发内存尖峰 OOM
# 注意：关闭自动安全更新后，建议定期手动执行 apt update && apt upgrade 打安全补丁
systemctl disable --now apt-daily.timer apt-daily-upgrade.timer unattended-upgrades.service 2>/dev/null || true
apt-get clean >/dev/null 2>&1 || true

# 5. IPv4 出站优先 + DNS 1秒快速故障切换
if [ -f /etc/gai.conf ]; then
    sed -i '/^precedence ::ffff:0:0\/96\s\+100/d' /etc/gai.conf
    echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf
fi
if [ ! -L /etc/resolv.conf ] && [ -f /etc/resolv.conf ]; then
    sed -i '/^options /d' /etc/resolv.conf
    if [ -z "$(ip -6 addr show scope global 2>/dev/null | grep inet6 || true)" ]; then
        sed -i '/^nameserver .*:/d' /etc/resolv.conf
    fi
    echo "options timeout:1 attempts:2" >> /etc/resolv.conf
elif systemctl is-active --quiet systemd-resolved 2>/dev/null; then
    mkdir -p /etc/systemd/resolved.conf.d
    printf "[Resolve]\nDNS=1.1.1.1 8.8.8.8\nFallbackDNS=1.0.0.1 9.9.9.9\n" > /etc/systemd/resolved.conf.d/99-fast-dns.conf
    systemctl restart systemd-resolved 2>/dev/null || true
fi

# 6. 开启 SSH 公钥登录（切勿盲目凭 [ -s authorized_keys ] 关密码：AWS/Oracle/GCP cloud-init 自带 exit 142 占位公钥会锁死 root！）
# 如需关闭密码登录，请先确认存在无 command= 前缀的真实公钥且新开终端实测密钥可登进 root 后再手动改 PasswordAuthentication no
mkdir -p /run/sshd
sed -i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null || true
grep -q "^PubkeyAuthentication yes" /etc/ssh/sshd_config || echo "PubkeyAuthentication yes" >> /etc/ssh/sshd_config
sshd -t 2>/dev/null && (systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || true)

# 6.5 部署 Fail2ban（动态探测 SSH 端口 + normal 模式 + 自动放行当前 SSH 来源 IP 防误锁）
apt install -y fail2ban iptables nftables python3-systemd >/dev/null 2>&1 || true
SSH_PORTS=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2}' | paste -sd, - )
SSH_PORTS="${SSH_PORTS:-22}"
F2B_IGNOREIP="127.0.0.1/8 ::1"
ADMIN_SSH_IP=$(printf "%s" "${SSH_CLIENT:-${SSH_CONNECTION:-}}" | awk '{print $1}')
if printf "%s" "$ADMIN_SSH_IP" | grep -Eq '^[0-9a-fA-F:.]+$'; then
    F2B_IGNOREIP="${F2B_IGNOREIP} ${ADMIN_SSH_IP}"
fi
cat << EOF > /etc/fail2ban/jail.local
[DEFAULT]
ignoreip = $F2B_IGNOREIP
bantime = 3600
bantime.increment = true
bantime.factor = 2
bantime.maxtime = 2592000
findtime = 600
maxretry = 5
backend = systemd

[sshd]
enabled = true
port = $SSH_PORTS
mode = normal
EOF
systemctl enable --now fail2ban && systemctl restart fail2ban
[ -n "$ADMIN_SSH_IP" ] && fail2ban-client set sshd unbanip "$ADMIN_SSH_IP" >/dev/null 2>&1 || true
```

### 2. 高并发网络内核栈（按内存分档热加载，0 宕机）
```bash
# 开机预加载 BBR 与连接跟踪内核模块
mkdir -p /etc/modules-load.d
printf "tcp_bbr\nnf_conntrack\n" > /etc/modules-load.d/99-proxy.conf
modprobe tcp_bbr 2>/dev/null || true
modprobe nf_conntrack 2>/dev/null || true

# 按物理内存自动分三档计算网络缓冲区（<=700M 防 OOM，1G 均衡，2G+ 高吞吐）
MEM_MB=$(LC_ALL=C free -m | awk '/Mem:/ {print $2}')
if [ "${MEM_MB:-1000}" -le 700 ]; then
    RMEM_MAX=16777216; TCP_MAX=8388608; DEF_BUF=262144; CONN_MAX=65536
elif [ "${MEM_MB:-1000}" -lt 1500 ]; then
    RMEM_MAX=33554432; TCP_MAX=16777216; DEF_BUF=524288; CONN_MAX=65536
else
    RMEM_MAX=67108864; TCP_MAX=33554432; DEF_BUF=1048576; CONN_MAX=131072
fi

# 文件名必须用 99-zzz-* 字典序垫底，防止重启时被系统自带的 /usr/lib/sysctl.d/99-sysctl.conf 覆盖
rm -f /etc/sysctl.d/99-network-tuning.conf /etc/sysctl.d/99-proxy-tuning.conf* /etc/sysctl.d/99-bbr-network.conf
cat << EOF > /etc/sysctl.d/99-zzz-proxy-tuning.conf
# [拥塞控制] 公平队列调度 (FQ) + Google BBR
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr

# [安全防御] 禁用 Linux 内核 MPTCP（Project X v26.10.31 安全更新：防范 IPv4 MPTCP 提权攻击面，建议同步更新宿主机内核）
-net.mptcp.enabled = 0

# [队列扩容]
net.core.somaxconn = 32768
net.core.netdev_max_backlog = 16384
net.ipv4.tcp_max_syn_backlog = 16384

# [出站端口扩充与 TIME_WAIT 复用（提升中转出站并发）]
net.ipv4.ip_local_port_range = 10000 65535
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_intvl = 30
net.ipv4.tcp_keepalive_probes = 3
net.ipv4.tcp_max_tw_buckets = 262144

# [跨洋链路优化] 关闭空闲慢启动、开启 PMTU 探测、禁用劣化缓存、关闭 ECN
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.tcp_ecn = 0

# [按内存分档缓冲区]
net.core.rmem_max = $RMEM_MAX
net.core.wmem_max = $RMEM_MAX
net.core.rmem_default = $DEF_BUF
net.core.wmem_default = $DEF_BUF
net.ipv4.udp_rmem_min = 16384
net.ipv4.udp_wmem_min = 16384
net.ipv4.tcp_rmem = 4096 87380 $TCP_MAX
net.ipv4.tcp_wmem = 4096 65536 $TCP_MAX

# [握手与低延迟]
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_notsent_lowat = 16384
net.ipv4.tcp_adv_win_scale = 1

# [连接跟踪防满表]
-net.netfilter.nf_conntrack_max = $CONN_MAX
-net.netfilter.nf_conntrack_udp_timeout = 30
-net.netfilter.nf_conntrack_udp_timeout_stream = 60

# [流量转发、句柄上限与 Swap 策略]
net.ipv4.ip_forward = 1
fs.file-max = 2097152
vm.swappiness = 10
EOF

grep -vE '^\s*#|^\s*$' /etc/sysctl.d/99-zzz-proxy-tuning.conf | sed 's/^-//' | while IFS='=' read -r k v; do
    sysctl -w "$(echo "$k" | xargs)=$(echo "$v" | xargs)" >/dev/null 2>&1 || true
done

sysctl net.ipv4.tcp_congestion_control net.mptcp.enabled

# 解锁单进程 100 万句柄 + 崩溃无限自愈 + OOM 保护 + 启动前原子清理 3x-ui 历史监控缓存
cat << 'EOF' > /etc/security/limits.d/99-nofile.conf
* soft nofile 1048576
* hard nofile 1048576
root soft nofile 1048576
root hard nofile 1048576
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
```

---

## 阶段二：3x-ui（v3.13.0）部署与 Xray 最新内核（v26.12.31）锁定

> **为何升级至 Xray v26.12.31 + 3x-ui v3.13.0**：
> - **`v26.10.21` / `v26.10.31`**：移除问题中间证书对应根证书，并默认关闭 MPTCP 防护 Linux IPv4 MPTCP 攻击面；
> - **`v26.11.9`**：默认 uTLS 指纹升级至 **Chrome 155+**；
> - **`v26.12.31` + `3x-ui v3.13.0`**：移除旧版 Shadowsocks / SOCKS / HTTP 出站 `servers` 数组写法（统一扁平格式），并修复 `3x-ui v3.12.0` 重启死锁（支持先测新配置再停旧内核、失败自动回滚）。

### 3. 一键安装 3x-ui v3.13.0 并锁定 Xray v26.12.31
```bash
# 1. 安装 3x-ui v3.13.0
bash <(curl -Ls https://raw.githubusercontent.com/MHSanaei/3x-ui/v3.13.0/install.sh) v3.13.0

# 2. 锁定 Xray v26.12.31（先下载、校验 SHA256 与 version，验证通过后再停服原子替换，失败可自动恢复）
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then
    XRAY_ARCH="64"; XRAY_BIN="/usr/local/x-ui/bin/xray-linux-amd64"
else
    XRAY_ARCH="arm64-v8a"; XRAY_BIN="/usr/local/x-ui/bin/xray-linux-arm64"
fi
mkdir -p /tmp/xray-install
XRAY_ZIP_URL="https://github.com/XTLS/Xray-core/releases/download/v26.12.31/Xray-linux-${XRAY_ARCH}.zip"
curl -fsSL -o /tmp/xray-install/xray.zip "$XRAY_ZIP_URL" || exit 1
if command -v sha256sum >/dev/null 2>&1 && curl -fsSL -o /tmp/xray-install/xray.zip.dgst "${XRAY_ZIP_URL}.dgst"; then
    EXPECTED_SHA=$(awk -F'= ' '/^SHA2-256=/{print $2; exit}' /tmp/xray-install/xray.zip.dgst | tr -d '\r\n ')
    ACTUAL_SHA=$(sha256sum /tmp/xray-install/xray.zip | awk '{print $1}')
    [ -n "$EXPECTED_SHA" ] && [ "$EXPECTED_SHA" = "$ACTUAL_SHA" ] || { echo "Xray SHA256 校验失败" >&2; exit 1; }
fi
python3 -m zipfile -e /tmp/xray-install/xray.zip /tmp/xray-install/ || exit 1
chmod +x /tmp/xray-install/xray
/tmp/xray-install/xray version | grep -q "26.12.31" || { echo "Xray 版本校验失败" >&2; exit 1; }
systemctl stop x-ui
cp -f /tmp/xray-install/xray "${XRAY_BIN}.new" && chmod +x "${XRAY_BIN}.new" && mv -f "${XRAY_BIN}.new" "$XRAY_BIN" || { systemctl start x-ui; exit 1; }
cp -f /tmp/xray-install/geoip.dat /usr/local/x-ui/bin/geoip.dat 2>/dev/null || true
cp -f /tmp/xray-install/geosite.dat /usr/local/x-ui/bin/geosite.dat 2>/dev/null || true
rm -rf /tmp/xray-install
# 3. 10 年期 127.0.0.1 本地面板证书（仅在缺失时生成）
mkdir -p /etc/x-ui
if [ ! -f /etc/x-ui/panel_local.key ] || [ ! -f /etc/x-ui/panel_local.crt ]; then
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -days 3650 -nodes \
      -keyout /etc/x-ui/panel_local.key -out /etc/x-ui/panel_local.crt \
      -subj "/CN=127.0.0.1" -addext "subjectAltName=IP:127.0.0.1" 2>/dev/null
fi
chmod 700 /etc/x-ui && chmod 600 /etc/x-ui/panel_local.key && chmod 644 /etc/x-ui/panel_local.crt

# 4. 离线修改 x-ui.db（务必保持 x-ui 停止状态防锁竞争，改前先备份）：注入 connIdle、置顶防私网/BT/TCP 25/回国流量与面板锁死 127.0.0.1
systemctl stop x-ui
[ -s /etc/x-ui/x-ui.db ] && cp -a /etc/x-ui/x-ui.db "/etc/x-ui/x-ui.db.bak.$(date +%s)"
XRAY_BUF=$([ "$(LC_ALL=C free -m | awk '/^Mem:/ {print $2}')" -le 700 ] && echo 32 || echo 64) python3 - << 'EOF'
import sqlite3, json, os

db_path = '/etc/x-ui/x-ui.db'
conn = sqlite3.connect(db_path)
c = conn.cursor()

row = c.execute("SELECT value FROM settings WHERE key='xrayTemplateConfig'").fetchone()
if row and row[0]:
    cfg = json.loads(row[0])
else:
    try:
        cfg = json.load(open('/usr/local/x-ui/bin/config.json'))
    except Exception:
        cfg = {}

cfg['log'] = {
    "access": "none",
    "dnsLog": False,
    "error": "",
    "loglevel": "warning",
    "maskAddress": ""
}

# 仅保留 3x-ui 内部 gRPC API 入站（port 62789）
cfg['inbounds'] = [{
    "listen": "127.0.0.1",
    "port": 62789,
    "protocol": "dokodemo-door",
    "settings": {"address": "127.0.0.1"},
    "tag": "api"
}]

lvl0 = cfg.setdefault('policy', {}).setdefault('levels', {}).setdefault('0', {})
lvl0.pop('udpTimeout', None)
lvl0.update({
    'handshake': 4, 'connIdle': 120, 'uplinkOnly': 2, 'downlinkOnly': 5,
    'bufferSize': int(os.environ.get('XRAY_BUF', '64')),
    'statsUserUplink': True, 'statsUserDownlink': True, 'statsUserOnline': True
})

outbounds = cfg.setdefault('outbounds', [])
if not outbounds:
    outbounds.append({"protocol": "freedom", "settings": {"domainStrategy": "UseIPv4"}, "tag": "direct"})
else:
    for ob in outbounds:
        if ob.get('protocol') == 'freedom':
            ob.setdefault('settings', {})['domainStrategy'] = 'UseIPv4'
if not any(ob.get('tag') == 'blocked' for ob in outbounds):
    outbounds.append({"protocol": "blackhole", "settings": {}, "tag": "blocked"})

old_rules = cfg.setdefault('routing', {}).setdefault('rules', [])
custom_rules = [
    r for r in old_rules
    if not (r.get('outboundTag') == 'api' and r.get('inboundTag') == ['api'])
    and not (r.get('outboundTag') == 'blocked' and bool(r.get('ip')) and set(r['ip']) <= {'geoip:private', 'geoip:cn'} and not r.get('domain') and not r.get('port') and not r.get('network') and not r.get('protocol') and not r.get('inboundTag') and not r.get('user'))
    and not (r.get('outboundTag') == 'blocked' and r.get('protocol') == ['bittorrent'] and not r.get('ip') and not r.get('domain') and not r.get('port'))
    and not (r.get('outboundTag') == 'blocked' and str(r.get('port', '')) == '25' and not r.get('ip') and not r.get('domain') and not r.get('protocol'))
    and not (r.get('outboundTag') == 'direct' and r.get('domain') in (['geosite:google'], ['domain:dl.google.com', 'domain:gvt1.com', 'domain:gvt2.com']) and not r.get('ip') and not r.get('inboundTag') and not r.get('user'))
]

# IPOnDemand：命中 IP 规则时按需解析；仅在非中转直连机上于 geoip:cn 前置放行 Google Play 下载域，避免中转机流量绕过家宽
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

for inb_id, sniff_raw, stream_raw in c.execute("SELECT id, sniffing, stream_settings FROM inbounds").fetchall():
    sn = json.loads(sniff_raw or '{}')
    sn.update({'enabled': True, 'destOverride': ['http', 'tls', 'quic', 'fakedns'], 'metadataOnly': False, 'routeOnly': True})
    c.execute("UPDATE inbounds SET sniffing=? WHERE id=?", (json.dumps(sn), inb_id))
    st = json.loads(stream_raw or '{}')
    so = st.setdefault('sockopt', {})
    so['tcpKeepAliveIdle'] = 120
    so['tcpKeepAliveInterval'] = 20
    if st.get('security') == 'reality' and isinstance(st.get('realitySettings'), dict):
        if not st['realitySettings'].get('minClientVer'):
            st['realitySettings']['minClientVer'] = '1.0.0'
    c.execute("UPDATE inbounds SET stream_settings=? WHERE id=?", (json.dumps(st, indent=2), inb_id))

for k, v in [
    ('xrayTemplateConfig', json.dumps(cfg, indent=2)),
    ('webListen', '127.0.0.1'),
    ('webCertFile', '/etc/x-ui/panel_local.crt'),
    ('webKeyFile', '/etc/x-ui/panel_local.key'),
    ('subListen', '127.0.0.1'),
    ('subEnable', 'false'),
]:
    c.execute("DELETE FROM settings WHERE key=?", (k,))
    c.execute("INSERT INTO settings (key, value) VALUES (?, ?)", (k, v))

conn.commit()
conn.execute("VACUUM")
conn.close()
EOF

# 5. 清理裸 IP 证书续签任务 + 配置 [3x-ipl] Fail2ban（显式关闭 bantime.increment 避免误伤正常用户）
rm -rf /root/cert/ip /root/.acme.sh/[0-9]*.[0-9]*.[0-9]*.[0-9]* /var/log/x-ui/access.log 2>/dev/null || true
(crontab -l 2>/dev/null | grep -v "/root/cert/ip" || true) | crontab - 2>/dev/null || true
chmod 700 /etc/x-ui
mkdir -p /var/log/x-ui /etc/fail2ban/filter.d /etc/fail2ban/action.d /etc/fail2ban/jail.d
touch /var/log/x-ui/3xipl.log /var/log/x-ui/3xipl-banned.log
SSH_PORTS=$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2}' | paste -sd, - )
SSH_PORTS=${SSH_PORTS:-22}
PANEL_PORT=$(python3 -c "import sqlite3; r=sqlite3.connect('/etc/x-ui/x-ui.db').execute(\"SELECT value FROM settings WHERE key='webPort' LIMIT 1\").fetchone(); print(r[0].strip() if r and r[0] else '')" 2>/dev/null | tr -dc '0-9')
EXEMPT_PORTS="${SSH_PORTS}${PANEL_PORT:+,$PANEL_PORT}"
cat << 'EOF' > /etc/fail2ban/filter.d/3x-ipl.conf
[Definition]
datepattern = ^%%Y/%%m/%%d %%H:%%M:%%S
failregex   = \[LIMIT_IP\]\s*Email\s*=\s*<F-USER>.+</F-USER>\s*\|\|\s*Disconnecting OLD IP\s*=\s*<ADDR>\s*\|\|\s*Timestamp\s*=\s*\d+
ignoreregex =
EOF
cat << 'EOF' > /etc/fail2ban/action.d/3x-ipl.conf
[INCLUDES]
before = iptables-allports.conf

[Definition]
actionstart = <iptables> -N f2b-<name>
              <iptables> -A f2b-<name> -j <returntype>
              <iptables> -I <chain> -j f2b-<name>
actionstop = <iptables> -D <chain> -j f2b-<name>
             <actionflush>
             <iptables> -X f2b-<name>
actioncheck = <iptables> -n -L <chain> | grep -q 'f2b-<name>[ \t]'
actionban = <iptables> -I f2b-<name> 1 -s <ip> -p tcp -m multiport ! --dports <exemptports> -j <blocktype>
            <iptables> -I f2b-<name> 1 -s <ip> -p udp -m multiport ! --dports <exemptports> -j <blocktype>
            echo "$(date +"%%Y/%%m/%%d %%H:%%M:%%S")   BAN   [Email] = <F-USER> [IP] = <ip> banned for <bantime> seconds." >> /var/log/x-ui/3xipl-banned.log
actionunban = <iptables> -D f2b-<name> -s <ip> -p tcp -m multiport ! --dports <exemptports> -j <blocktype>
              <iptables> -D f2b-<name> -s <ip> -p udp -m multiport ! --dports <exemptports> -j <blocktype>
              echo "$(date +"%%Y/%%m/%%d %%H:%%M:%%S")   UNBAN   [Email] = <F-USER> [IP] = <ip> unbanned." >> /var/log/x-ui/3xipl-banned.log
[Init]
name = default
chain = INPUT
EOF
printf "exemptports = %s\n" "$EXEMPT_PORTS" >> /etc/fail2ban/action.d/3x-ipl.conf
cat << 'EOF' > /etc/fail2ban/jail.d/3x-ipl.conf
[3x-ipl]
enabled=true
backend=auto
filter=3x-ipl
action=3x-ipl
logpath=/var/log/x-ui/3xipl.log
maxretry=1
findtime=32
bantime=30m
bantime.increment=false
EOF
systemctl restart fail2ban 2>/dev/null || true
systemctl restart x-ui
```

> [注意] **核心排错备忘**：
> 1. **`exit status 23`**：`xrayTemplateConfig` 的 `inbounds` 只能保留 `127.0.0.1:62789` 的 `api` 入站（不能留空 `[]`，否则全员 Offline；也不能含业务入站，否则与数据库冲突）。
> 2. **为何境外服务端不建议封 `geosite:cn`**：v2fly `geosite:cn` 包含 `google@cn`（如 `dl.google.com`）与 `apple@cn`，封锁会导致 Google Play 卡“等待下载”。仅拦截 `ip: ["geoip:cn"]` + `domainStrategy: "IPOnDemand"` 即可在命中 IP 规则时按需解析拦截回国流量（注：`IPOnDemand` 会略微增加首次连接 DNS 解析开销，但可避免中转机被末尾 `inboundTag` 规则跳过 IP 拦截）。
> 3. **防 `system_metrics.gob` 内存膨胀**：在 `x-ui.service.d/limits.conf` 中用 `ExecStartPre=-/bin/rm -f /etc/x-ui/system_metrics.gob` 原子清理折线图缓存（不影响 `x-ui.db` 流量账本）。
> 4. **全入站 `sniffing.routeOnly: true`**：开启协议嗅探才能识别 BT 下载（保护住宅 IP 免受 DMCA 投诉），同时 `routeOnly: true` 保证不篡改目标 IP。
> 5. **关于 `access: "none"` 与 `3x-ipl` IP 限制**：上方默认关闭 Xray 访问日志以减少磁盘写入；若在 3x-ui 面板中启用了依赖访问日志的客户端 IP 限制（`3xipl.log`），请按实际 3x-ui 版本实测是否触发，必要时将 `cfg['log']['access']` 改为面板要求的日志路径。

---

## 阶段三：三大主力协议配置规范（对齐 Project X 官方推荐）

### 方案 1：`VLESS + REALITY`（`XHTTP + REALITY` 或 `raw + REALITY + Vision`）
* **定位**：无需自备域名与证书，复用真实目标站的 TLS 证书与握手特征，规避常见自签证书和主动探测风险；纯 TCP/H2 承载也可避开运营商 UDP QoS。
* **严格对齐 `XTLS/REALITY` 官方规范**：
  1. **两种推荐组合（严禁裸跑 TLS-in-TLS）**：
     * **组合 A（全客户端兼容、低延迟）**：`network: "raw"` + `security: "reality"` + **`flow: "xtls-rprx-vision"`**（抹平 TLS-in-TLS 特征，v2rayN / Shadowrocket / Mihomo / sing-box 全支持）；
     * **组合 B（最新 H2/XMUX 抗特征）**：`network: "xhttp"` + `security: "reality"`（`flow` 留空，`xhttpSettings` 保持极简 `path` + `mode: "auto"`，适配最新版 Xray-core 客户端）。
  2. **端口选型**：
     * 有独立 IP 且 443 空闲时**优先推荐 `443`**（最贴近常规 HTTPS 服务，有条件还可将 TCP/80 与 UDP/443 一并转发至同一目标站）；
     * 若 `443` 被占用、NAT 共享 IP、或家宽受 ISP 限制，**自由选用 `8443` / `2053` 或随机高位端口完全可行**（一键脚本支持回车默认 `443`，也可手填任意端口）。
  3. **目标网站（`target` / `serverNames`）选型标准**：
     * 最低标准：**国外网站、支持 TLSv1.3 与 H2、域名非跳转用**（如主域名 301 跳转 `www.`，则直接填 `www.`）；
     * 加分项：与 VPS 地理位置/IP 相近、支持 OCSP Stapling、**服务端禁回国流量**。
  4. **兼容性与进阶加固**：
     * **`minClientVer: "1.0.0"` 必配**：Xray `v26.7.11+` 起若 `minClientVer` 留空会默认要求客户端 `>= 26.3.27`，导致 Clash (Mihomo)、sing-box 与旧版 Shadowrocket 握手直接拿到真证书拒连；脚本已默认显式写入 `"minClientVer": "1.0.0"`；
     * 可选通过 `./xray mldsa65` 生成 `mldsa65Seed` / `mldsa65Verify` 进行抗量子额外签名；遵循官方建议不随意启用 `limitFallbackUpload/Download` 回落限速。

---

### 方案 2：Cloudflare CDN 优选（推荐 `VLESS + XHTTP + TLS`，默认 `2053` 端口）
* **定位**：晚高峰抗拥堵兜底、彻底隐藏源站真实 IP、挽救已被阻断但未封全端口的机器。
* **协议选型**：
  * **首选 `XHTTP`（`network: "xhttp"`）**：采用标准 HTTP/2 语义 + XMUX 多路复用与随机填充，全面取代传统 WebSocket（过 Cloudflare CDN 时推荐 `mode: "packet-up"` 兼顾 Shadowrocket / v2rayN 全端稳定性，链接附带 `fp=chrome`）。新版脚本模式 `[2]` 提供可选的 `ECH + XMUX` 开关（默认关闭 `[y/N]`），仅在确认全部终端已升级至新版 Xray-core 客户端后再按需开启；
  * **兼容备选 `WS`**：仅在需兼容不支持 XHTTP 的老旧/第三方客户端时使用。
* **小白 5 步保姆级 Cloudflare 后台配置教学**：
  1. **准备域名并托管到 Cloudflare**：将你自己的域名（任意后缀均可）NS 接入 Cloudflare。
  2. **添加 DNS 解析并开启小黄云（Proxied）**：
     * 进入 Cloudflare 后台 → **DNS → Records → Add record**：
     * Type 选 **`A`**，Name 填子域（例如 `cf`，对应完整域名 `cf.example.com`），IPv4 address 填你的 **VPS 真实 IP**，**Proxy status 必须打开橙色云朵（Proxied）**。
  3. **设置 SSL/TLS 加密模式（最容易出错！）**：
     * 进入 **SSL/TLS → Overview**，若当前为新版默认的「自动 SSL/TLS」，点击 **「配置 (Configure) → 自定义 SSL/TLS」** 后将加密模式设为 **`Full`（完全）**。
     * [注意] **不要选 `Flexible`**（会无限重定向或连不上）；**使用脚本自动生成的自签证书时也不要选 `Full (Strict)`**（否则 CF 回源校验不通过，直接报 `526`）。
     * 如需使用最高安全等级 **`Full (Strict)`**，请自行用 `acme.sh` 或 Cloudflare 后台 **SSL/TLS → Origin Server** 签发源站证书替换自签证书。
  4. **确认端口与网络开关**：
     * Cloudflare 免费版支持代理的 **HTTPS 回源端口**仅限：`443`、`2053`（脚本默认）、`2083`、`2087`、`2096`、`8443`；请确保云厂商安全组/防火墙已放行所选 TCP 端口。
     * 进入 **Network（网络）**，建议确认 **HTTP/2** 与 **HTTP/3 (with QUIC)** 为开启状态。
  5. **客户端导入与替换优选 IP / 优选域名**：
     * 直接扫描或导入脚本生成的 `vless://` 链接即可使用默认 CF 节点；
     * 如需提速，在客户端编辑该节点：**仅将「地址 (Address)」改为你的优选 IP 或优选域名**，**`Host` 和 `SNI` 必须保持为你在 Cloudflare 解析的域名（如 `cf.example.com`）不变**，端口保持 `2053`（或你所选 CF HTTPS 端口），且**绝不开启 `allowInsecure: true`**。
* **客户端导入示例**：
  ```text
  vless://<UUID>@<优选域名或IP>:2053?type=xhttp&mode=packet-up&security=tls&path=%2Fvless-xhttp&host=cf.example.com&sni=cf.example.com&fp=chrome#CF-XHTTP-优选
  ```
* **常见报错速查**：

  | 现象 / 状态码 | 常见原因 | 解决方法 |
  | :--- | :--- | :--- |
  | **`521 Web server is down`** | 云厂商安全组未放行端口，或 `x-ui` 服务未启动 | 控制台安全组放行 TCP `2053`（或自选端口），SSH 检查 `systemctl status x-ui` |
  | **`522 Connection timed out`** | 回源超时，常见于 VPS IP 已丢包严重或端口填错 | 检查 DNS `A` 记录 IP 是否填错、端口是否与脚本监听端口一致 |
  | **`525 SSL handshake failed`** | 源站未开启 TLS 或 CF SSL 模式选成 `Off` / `Flexible` | 将 Cloudflare **SSL/TLS** 改为 **`Full`** |
  | **`526 Invalid SSL certificate`** | 源站是脚本自签证书，但 CF 设成了 `Full (Strict)` | 将 Cloudflare **SSL/TLS** 改为 **`Full`**，或换用正规/CF Origin 证书 |
  | **导入后连不上 / 测速 `-1`** | 修改优选 IP 时误把 `Host` 或 `SNI` 也改成了 IP | 只改「地址 (Address)」，`Host` 与 `SNI` 必须填回你的域名 |

---

### 方案 3：`Hysteria 2` + `20000-50000` 端口跳跃
* **定位**：利用 QUIC 加密与 30,000 端口跳跃应对单 UDP 端口 QoS 限速。
* **同机端口错开原则（防主动探测矛盾）**：
  * Linux 允许 `TCP 443` 与 `UDP 443` 同时监听；但若同机 `TCP 443` 已跑 REALITY（返回目标大厂真证书），建议 **Hysteria 2 错开监听其他 UDP 端口（如 `UDP 8443`）**，再由 `20000-50000` 跳跃重定向至 `8443`——避免同一 IP 的 `443` 端口在 TCP 与 UDP 上返回两个互相矛盾的证书。
* **证书与拥塞控制规范**：
  * **有域名优先用 `acme.sh` 申请正规免费证书**（无需 `insecure=1` 与 `sniGuard: disable`；续期 `--reloadcmd` 记得给 `hysteria` 用户授读取权限）；
  * **无域名仅用自签证书时**：服务端配 `sniGuard: disable`，客户端必须同时携带 **`insecure=1` 与 `pinSHA256=<指纹>`**（以指纹锁定防中间人）；
  * **按线路选拥塞算法**：CN2 GIA / 9929 / CMIN2 精品线设 `ignoreClientBandwidth: true`（温和标准 QUIC BBR）；普通高丢包直连线可设 `false` 开启 Brutal。

---

## 阶段四：中国大陆优化机一键中转海外家宽落地架构

**链路**：国内客户端 -> **前置优化机（REALITY / XHTTP / Hy2）** -> **后端住宅家宽（Shadowsocks-2022 `2022-blake3-aes-256-gcm`）** -> **原生住宅宽带出口**。

1. **两步一键完成（直接使用顶部 `setup.sh` 方案 1）**：
   * **第 1 步（在家宽落地机上运行）**：选 `方案 1` -> 子菜单选 **`配置为后端家宽落地机（SS-2022）`**，脚本自动在随机高位端口创建 Shadowsocks-2022 入站、生成 32 字节服务器密钥与已启用的中转客户端，并直接输出 `服务器密码:客户端密码` 两段式凭据（适配 `3x-ui v3.12.0+` 防 `/locked` 锁定机制，可选自动挂载 `nftables` 源 IP 白名单）。
   * **第 2 步（在中国大陆优化机上运行）**：选 `方案 1`（或 `方案 3` Hy2） -> 询问是否中转后端家宽时选 `y`，直接粘贴 `ss://` 分享链接（或填家宽 SSH 账密全自动部署拉回凭据），脚本自动写入按入站隔离的 `out-res-<tag>` 出站、置顶 `geoip:cn/private/bt/port:25` 熔断规则并输出客户端导入链接。
2. **Hy2 走本地 SOCKS5 中转的省内存铁律**：
   * 若 Hy2 通过 `127.0.0.1:10855` 转发给本机 Xray，因 Xray 已加载 `geoip.dat`，512M/1G 小内存机器应删掉 Hy2 配置中的 `geoip.dat` 与 `reject(geoip:cn)`，可立省约 `110MB` 物理内存。
3. **驻地真家宽落地机（AT&T `Nokia BGW320` 光猫 `/26` 合租 + Windows Hyper-V 母鸡）抗跳 Ping 与防抽内存脚本**：
   * **根因**：家用光猫 `8,192` 状态表易被浏览器 `UDP 443`（QUIC）打满引发首包 `1000ms` SYN 重传；Hyper-V `hv_netvsc` 存在 `GRO` 合包异常；超售母鸡 `hv_balloon` 会周期抽走内存。
   * **一键加固脚本（仅拒出站 `UDP 443` 逼浏览器无感切 `TCP 443`，放行 DNS/语音通话，并给中转/面板端口加源 IP 白名单）**：
     ```bash
     export DEBIAN_FRONTEND=noninteractive
     apt-get update -y && apt-get install -y ethtool nftables
     DEFAULT_IF=$(ip route show default 2>/dev/null | awk '/default/ {print $5; exit}')
     DEFAULT_IF=${DEFAULT_IF:-eth0}
     /usr/sbin/ethtool -K "$DEFAULT_IF" gro off

     GUARDED_PORTS="30001, 54321"
     TRUSTED_RELAYS="127.0.0.0/8, 198.51.100.10, 203.0.113.20"
     mkdir -p /etc/nftables.d
     cat << EOF > /etc/nftables.d/att-guard.nft
     table inet att_guard
     delete table inet att_guard

     table inet att_guard {
         set trusted_relays_v4 {
             type ipv4_addr
             flags interval
             elements = { $TRUSTED_RELAYS }
         }
         set guarded_ports {
             type inet_service
             elements = { $GUARDED_PORTS }
         }
         chain input {
             type filter hook input priority filter; policy accept;
             iifname "lo" accept
             ct state established,related accept
             tcp dport 22 accept
             tcp dport @guarded_ports ip saddr @trusted_relays_v4 counter accept
             udp dport @guarded_ports ip saddr @trusted_relays_v4 counter accept
             tcp dport @guarded_ports counter drop
             udp dport @guarded_ports counter drop
         }
         chain output {
             type filter hook output priority filter; policy accept;
             oifname "lo" accept
             tcp dport 25 reject with tcp reset
             udp dport 443 counter reject
         }
     }
     EOF
     /usr/sbin/nft -c -f /etc/nftables.d/att-guard.nft

     cat << EOF > /etc/systemd/system/att-net-guard.service
     [Unit]
     Description=AT&T Gateway State-Table Relief, GRO Off, and Relay Port Whitelist
     After=network-online.target
     Wants=network-online.target
     [Service]
     Type=oneshot
     RemainAfterExit=yes
     ExecStart=-/usr/sbin/ethtool -K $DEFAULT_IF gro off
     ExecStart=/usr/sbin/nft -f /etc/nftables.d/att-guard.nft
     ExecStop=/usr/sbin/nft delete table inet att_guard
     [Install]
     WantedBy=multi-user.target
     EOF
     systemctl daemon-reload && systemctl enable --now att-net-guard.service

     # [仅当 lsmod | grep hv_balloon 非空导致内存缩水时执行]
     if lsmod | grep -q "^hv_balloon"; then
         cp -a /etc/default/grub /root/grub.default.bak
         printf "blacklist hv_balloon\n" > /etc/modprobe.d/blacklist-hv_balloon.conf
         grep -q "modprobe.blacklist=hv_balloon" /etc/default/grub || \
           sed -i 's/^GRUB_CMDLINE_LINUX="\(.*\)"/GRUB_CMDLINE_LINUX="\1 modprobe.blacklist=hv_balloon"/' /etc/default/grub
         update-initramfs -u && update-grub
     fi
     ```

---

## 阶段五：住宅 IP 验真、安全组、DDNS 与日常运维

### 1. 住宅家宽 IP 纯净度验真清单（示例 IP `12.34.56.78`）
1. **IPinfo 双字段**：同时满足 `asn.type = isp` 与 `company.type = isp`（警惕 `company.type = business` 商宽段）；
2. **IP2Location / ARIN RDAP**：`is_proxy = false` 且归属原生住宅池；
3. **PTR 反解（rDNS）**：为 `NONE` 或含 `.res.`，避开 `.biz.` 商宽段；
4. **风控与黑名单**：`Scamalytics = 0` 且主流 RBL 0 拉黑；
5. **Shodan `/24` 同段邻居暴露面审计**：抽查同 `/24` 网段内 8~10 个相邻 IP（`net:x.x.x.0/24`）。真住宅段绝大多数邻居为空白无开放端口；若刚“洗白”的高密度代理段在 `443` / `2096` / `8443` 密集扫出大厂 TLS 证书（典型的成片 REALITY 小鸡），后续极易整段连坐风控。自用真家宽落地机应避免公网 `443` 裸跑 REALITY，仅留高位端口并配合 `nftables` 源 IP 白名单。

### 2. 云厂商外部安全组与动态 IP DDNS
* AWS / 阿里 / 华为 / 腾讯等需在控制台安全组放行对应 TCP/UDP 端口。
* AWS Lightsail 等动态 IP 机器可配置 5 分钟 Cloudflare DDNS Cron（带本地 IP 缓存去重与 10s 超时，`chmod 700`）。

### 3. 5 秒健康验收命令
```bash
systemctl is-active x-ui chrony && ss -tulnp | grep -E '443|2053|8443'
```

---

## 阶段六：全平台客户端避坑速查

| 场景 / 报错 | 根本原因 | 正确应对方案 |
| :--- | :--- | :--- |
| **v2rayNG 测 Hy2 显示 `-1 ms`** | 列表默认测速为 TCPing，Hy2 为纯 UDP。 | 直接连接测试，或使用「测试全部配置真实连接」。 |
| **Hy2 刚通几秒断流（`no recent network activity`）** | 客户端漏配 `mport`，单 UDP 端口跑大流量触发运营商流控。 | 链接必须带 `&mport=20000-50000`。 |
| **Xray v26.2.6+ 拒连“不安全证书”** | 新版封杀无约束 `allowInsecure: true`。 | 使用正规 Let's Encrypt 证书，或通过 `pinSHA256` 锁定指纹。 |
| **XHTTP 节点在旧版 Clash / sing-box 无法导入** | 旧版 Mihomo 与 sing-box 对 XHTTP 适配有限。 | 优先用最新版 v2rayN / v2rayNG / Shadowrocket，或升级至支持 `network: xhttp` 的新版 Mihomo / FlClash（本仓库脚本已支持直接生成完整基础 `mihomo-config.yaml`）；追求全客户端零门槛通用请选 `raw + REALITY + Vision`。 |
| **iOS Loon 测 REALITY 显示 `failed`（电脑端正常）** | Loon 默认 `tls-profile=chrome` 指纹与 Xray v26.x REALITY 不兼容（`3x-ui#7142`）。 | 将 Loon 节点参数中的 `tls-profile=chrome` 改为 `tls-profile=chrome147`，或直接复制脚本末尾输出的 Loon 原生配置。 |
| **3x-ui v3.12+ 落地机 SS-2022 中转连不上（降级 3.11 就通）** | `3x-ui v3.12.0+`（`c3a32c83`）起，无启用客户端的 SS-2022 入站会被注入随机密钥 `/locked` 锁定，不再允许只用单段服务器密码连接（可用 `grep -n '"/locked"' /usr/local/x-ui/bin/config.json` 验真）。 | 在落地机 SS-2022 入站内新建一个不限流量、不过期的已启用客户端，中转机出站密码改为两段拼接 `入站服务器密码:客户端密码`（或直接用本仓库新版 `setup.sh` 自动生成）。 |
| **v2rayN 开 Tun 导致 CPU 100% / 断网** | 多网卡或系统代理叠加导致路由回环。 | 日常冲浪仅开系统代理；全局需求换用 WFP 驱动级 TUN 客户端。 |

---

## 阶段七：安全与运维自查清单

| 风险维度 | 常见隐患 | 本手册工程实践 |
| :--- | :--- | :--- |
| **1. 面板公网暴露** | 公网明文/裸端口开放 3x-ui | 面板锁死 `127.0.0.1` + 10 年本地证书，仅走 SSH `LocalForward` 访问 |
| **2. 服务端回国反向流量** | 境外 VPS 回连大陆 IP | 置顶 `IPOnDemand` + `geoip:cn` / `geoip:private` 熔断出站 |
| **3. 裸跑 TLS-in-TLS** | `raw + REALITY` 未开 Vision | 推荐 `raw + REALITY + xtls-rprx-vision` 或 `XHTTP + REALITY` |
| **4. 同端口多协议证书矛盾** | TCP 443 REALITY 与 UDP 443 Hy2 返回不同证书 | 同机部署时错开 Hy2 监听端口（如 UDP `8443` + 端口跳跃） |
| **5. Linux MPTCP 攻击面** | Go 1.24+ 默认开启 MPTCP | 系统 `net.mptcp.enabled = 0` + Xray `v26.11.9+`（当前锁定 `v26.12.31`）默认禁用双保险 |
| **6. 裸 IP 证书 CT 日志泄露** | 3x-ui 默认 `acme.sh` 签 6 天期裸 IP 证书 | 拔除裸 IP 续签，面板使用 `127.0.0.1` 本地自签证书 |
| **7. 入站未开嗅探漏放 BT** | 住宅 IP 下载 BT 触发 DMCA 投诉 | 全入站开启 `sniffing (enabled=true, routeOnly=true)` + 拦截 `bittorrent` |

---

## 阶段八：生产实战排障与客户端防漏避坑（2026-12 沉淀）

### 1. Xray v26.x 后量子握手与客户端兼容
- **后量子密钥交换**：`Xray v26.6.27+` 与 `v26.11.9` 原生支持 `X25519MLKEM768` 后量子握手；搭配支持后量子密钥交换的 REALITY SNI 时：
  - **Mihomo / FlClash / Clash Party**：必须在节点 `reality-opts:` 下显式添加 `support-x25519mlkem768: true`，否则握手会报 `REALITY authentication failed`（界面显示 Timeout）；新版 Mihomo 已原生支持 `VLESS + XHTTP + REALITY`（`network: xhttp` + `xhttp-opts`）。本仓库 `v1.5.2+` 的 `pure.sh` / `setup.sh` 已为 Vision 与 XHTTP 节点统一附带「桌面一键生成完整基础 `mihomo-config.yaml`」命令，避免直接导入 `vless://` 链接超时或二维码不识别。
  - **iOS / Mac Shadowrocket（小火箭）**：必须更新到 App Store 最新版；老版本连 `Xray v26.12.x` 时即使服务端已配 `minClientVer: "1.0.0"` 且 TCPing 有延迟，仍可能出现 REALITY 握手失败（报 `ERR_TUNNEL_CONNECTION_FAILED` 或打不开网页）。若存量终端暂无法升级客户端，服务端可先保留 `Xray v26.6.27`。
  - **iOS Loon**：节点参数 `tls-profile=chrome` 须改为 `tls-profile=chrome147`（或直接复制脚本输出的 Loon 原生单行配置）。
- **`xray x25519` 输出格式变更**：`Xray v26.11.9` 的公钥字段由旧版 `Public key:` 改为 `Password (PublicKey):`，编写自动化脚本提取公钥时须同时兼容两种字段名。
- **`allowInsecure` 彻底移除 & `blackhole` 弃用预警**：`Xray v26.11.9+` 已删除 `allowInsecure` 字段，配置中残留该字段会导致核心直接启动失败，自签证书须改用 `pcs`（`pinnedPeerCertSha256`）或切正规 ACME 证书 / REALITY；另 `v26.12.31` 起 `xray run -test` 已提示 `blackhole` 出站后续将迁移至 `freedom` + `firewall` 规则，升级大版本时需留意配置变更。

### 2. 3x-ui 命令行维护与 SQLite WAL 铁律
- **SQLite WAL 模式防损库**：`3x-ui` 默认开启 SQLite WAL 模式（存在 `/etc/x-ui/x-ui.db-wal` 与 `x-ui.db-shm`）。在服务运行期间直接覆盖或单拷主文件，可能漏掉尚未回写的已提交事务或触发 `database disk image is malformed`；**严禁在未完成回写前直接手动删除 `-wal` 文件**。
  - **正确顺序**：`systemctl stop x-ui` -> 用 SQLite 一致性接口备份（`sqlite3 /etc/x-ui/x-ui.db ".backup '/etc/x-ui/x-ui.db.bak.$(date +%s)'"` 或 Python `sqlite3.Connection.backup()`）-> 改库（若从备份覆盖恢复整库，覆盖前再一并清理旧 `-wal/-shm`）-> `systemctl start x-ui` -> 用 `ss -tulnp` 验真。
- **慎用内置流量自动重置（`reset`）**：部分版本的内置 `reset` 在清零流量时会同步顺延 `expiry_time`，对按固定周期计费的场景应使用独立定时脚本只清零 `up/down`。

### 3. REALITY SNI 选站红线与流控边界
- **严禁两类伪装域名**：
  1. **国内有 CDN 节点的域名**（如 `dl.google.com`、`www.microsoft.com`、`www.apple.com`），国内解析直落境内 IP 极易触发特征封禁；
  2. **套 Cloudflare CDN 的域名**，REALITY 会将探测流量转发至 `dest`，套 CF 站会导致 VPS 被全网扫成免费 CF 反代节点。
- **推荐做法**：优先选与 VPS 同地区、满足 `TLSv1.3 + ALPN h2 + X25519 + 非 CF + 非 301/302 跳转` 的目标站，存量机器可直接跑 `bash setup.sh` 选菜单 `[8]` 纯只读测速验真。
- **`Vision` vs `TCP Brutal`**：`xtls-rprx-vision` 是应用层防 TLS-in-TLS 探测流控，不负责提速；优质线路用原厂 `BBR + fq + Vision` 已足够，高丢包普通线路直接上同机共存的 **Hysteria 2 + 端口跳跃（`20000-50000`）**，无需折腾有内核依赖与风控风险的 TCP Brutal 模块。

### 4. 客户端防漏分流与四端高频避坑
- **Xray `IPIfNonMatch` 严禁在规则末尾写 `port: 0-65535`**：Xray 在 `IPIfNonMatch` 第一轮不解析 IP 时，若末尾存在无 `domain`/无 `ip` 的 `port: 0-65535` 会直接提前命中，导致第二轮 `geoip:cn` 对非 `geosite:cn` 国内域名彻底失效。去掉末尾 `0-65535` 后，未命中流量自然走 v2rayN 首出站 `proxy` 兜底，`geoip:cn` 才能正常工作。
- **v2rayN / v2rayNG 规则防断连细节**：
  - 私网直连 CIDR 须包含 `100.64.0.0/10`（CGNAT / Tailscale / 光猫）与组播段 `224.0.0.0/4`、`ff00::/8`，并将私网直连与国内公共 DNS IP（标准 `/32`、`/128` 掩码，兼容 TUN `sing-box` 转译）置于「屏蔽 QUIC (UDP 443)」之前；
  - WebRTC STUN 拦截除 `keyword:stun.` 外，须显式保留 `full:stun1~4.l.google.com`（数字在点号前不被 `keyword:stun.` 匹配）；
  - 将常见人机验证与支付域（`challenges.cloudflare.com`、`hcaptcha.com`、`arkoselabs.com`、`recaptcha.net`、`stripe.com`、`stripe.network`）显式划入代理组，防止验证死循环；
  - **Mac 版 v2rayN**：全新安装默认不含 `geoip.dat`，启用自定义规则前先切 `V4-全局` 连通，在「帮助 -> 检查更新」确认 `GeoFiles` 为 `On` 并点「检查更新」拉齐文件；开 TUN 弹出的 `sudo` 密码为本机开机锁屏密码。
- **手机端防漏最后 3 项检查**：
  - **iOS 小火箭**：进 `设置 -> UDP` 开启 **「禁用 STUN」**（网页音视频通话受影响时按需关回）；Safari 用户关闭系统 `设置 -> Apple 账户 -> iCloud -> 专用代理`，防止流量绕开小火箭；
  - **Android v2rayNG**：若自检提示 DNS 泄露或流量绕过代理，去手机 `系统设置 -> 网络与互联网 -> 私人 DNS` 设为 **关闭**；节点不支持 IPv6 时顺手在客户端关掉 IPv6 路由。
- **一站式配套工具**：
  - 四端 30 秒极速上手页：https://cateacc.github.io/start.html
  - 100 分网页防漏在线自检：https://cateacc.github.io/check.html
  - 家宽多库验真与四端防漏规则：[`CatEacc/vps-ip-check`](https://github.com/CatEacc/vps-ip-check)
  - AI 多号隔离与 Docker 物理断网锁：[`CatEacc/ZeroLeak`](https://github.com/CatEacc/ZeroLeak)

---

## 附录：本地 `~/.ssh/config` 安全运维模板

```ssh
Host my-relay
    HostName 198.51.100.10
    User root
    Port 22
    IdentityFile ~/.ssh/id_ed25519
    ProxyCommand ncat --proxy 127.0.0.1:10808 --proxy-type socks5 %h %p
    ServerAliveInterval 30
    ServerAliveCountMax 3
    LocalForward 54321 127.0.0.1:54321

Host my-residential-att
    HostName 12.34.56.78
    User root
    Port 22
    IdentityFile ~/.ssh/id_ed25519
    ProxyCommand ncat --proxy 127.0.0.1:10808 --proxy-type socks5 %h %p
    ServerAliveInterval 30
    ServerAliveCountMax 3
    LocalForward 54322 127.0.0.1:54322
```

---

> **免责声明**：本项目及脚本仅供 Linux 服务器性能调优、网络协议研究与合规技术学习使用，请遵守当地法律法规，勿用于任何违规用途。


---

