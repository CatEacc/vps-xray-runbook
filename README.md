<div align="center">

<a href="BEGINNER_GUIDE.md"><img src="cta_guide.svg" alt="vps-xray-runbook · 5 分钟保姆教程 · 开始学习" width="100%" /></a>

<br />

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-xray-runbook?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-xray-runbook/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-xray-runbook?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-xray-runbook/stargazers)
[![Xray-core](https://img.shields.io/badge/Xray--core-v26.11.9-3b82f6?style=flat-square)](https://github.com/XTLS/Xray-core/releases)
[![3x-ui](https://img.shields.io/badge/3x--ui-v3.12.0-10b981?style=flat-square)](https://github.com/MHSanaei/3x-ui/releases)
[![CI Check](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-xray-runbook/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-xray-runbook/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](LICENSE)
[![Telegram](https://img.shields.io/badge/Telegram-%E7%8C%ABe%2Facc-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/CatCryptoMaster)
[![原生家宽咨询](https://img.shields.io/badge/%E5%8E%9F%E7%94%9F%E5%AE%B6%E5%AE%BD%E5%92%A8%E8%AF%A2-%40yuanshenSHBot-10b981?style=flat-square&logo=telegram&logoColor=white)](https://t.me/yuanshenSHBot)
[![RepoAlerts](https://repoalerts.com/badge/CatEacc/vps-xray-runbook.svg)](https://repoalerts.com/repo/CatEacc/vps-xray-runbook?ref=badge)

<p>
  <b>中文</b> ·
  <a href="README_EN.md"><b>English</b></a> ·
  <a href="README_RU.md"><b>Русский</b></a> ·
  <a href="skills/cateacc-xray/SKILL.md"><b>AI Agent Skill</b></a> ·
  <a href="BEGINNER_GUIDE.md"><b>5 分钟图文教程</b></a> ·
  <a href="SNI_STATUS.md"><b>48 站非 CF 优选 SNI 看板</b></a> ·
  <a href="docs/MANUAL_RUNBOOK.md"><b>底层手搓手册</b></a> ·
  <a href="https://cateacc.github.io/"><b>总门户</b></a>
</p>

</div>

<p align="center">
  <strong>面板锁本地 · 拒偷免费 CF · 15 秒配出独享防封线路</strong>
</p>

**租一台自己的海外服务器，15 秒配出一条独享、稳定、防封锁、不漏流的干净线路**——手机、电脑、软路由通用。支持一行命令手动安装，也支持直接丢给 **Claude Code / Codex / Antigravity** 自动帮你配好。

<p align="center">
  <img src="demo_xray.gif" alt="vps-xray-runbook 一行命令 15 秒自动测速 48 站 SNI 并输出节点实录" width="90%" />
</p>

---

## 配好之后你有什么

- **一条只属于你的干净线路**：不和陌生人挤公共机场，电脑、手机、软路由直接导入 `vless://` / `hysteria2://` 链接、二维码或 Clash/Mihomo YAML 就能用。
- **开箱即防封、防拖黑 IP**：自动从 **48 站非 CF 优选 SNI 池**（严禁免费 Cloudflare / CloudFront，精选纯源站 + 付费企业 CDN 低延迟大厂）现场测速挑最低延迟域名，并支持 **`[5] REALITY 偷自己域名`**（Caddy 自动签 Let's Encrypt TLS 1.3 证书回落 `127.0.0.1:8443` + `h1/h2` 隐藏头 + `nftables` 封锁外网 8443）；方案 2 内置 **4 个独立 CF 企业 IP 段优选**（`104.18.*` / `172.64.*` / `162.159.*` / `104.16.*`）并一次吐出 3 条跨段备用链接供本地测速切换；默认双层封禁出站 `TCP 25`、Fail2Ban 自动加白当前管理员 SSH IP 防自锁。
- **两种形态任选，不挑机器**：需要可视化流量限额与多客户管理用 **`setup.sh`（3x-ui 面板默认锁死 `127.0.0.1`）**；追求极致轻量或 Alpine / LXC 小鸡用 **`pure.sh`（无面板纯 JSON，常驻仅 ~25MB，支持后量子 `VLESS Encryption`）**。
- **100% 明文可审计**：纯 Shell + Python 源码，不拉取任何闭源面板或二进制，密码与密钥全在本机现场随机生成，每次更新均过 GitHub Actions CI 校验。

---

## 三步用起来

### 第 1 步：准备一台海外服务器（已有 VPS 直接看第 2 步）

随便一台干净的 **Debian 12**（最推荐）、**Ubuntu 24.04** 或 **Alpine Linux** 服务器都能跑。如果还没买服务器，下面两家是我长期自用、晚高峰实测稳定的主力机房（绝不推灵车）：

<table>
  <thead>
    <tr>
      <th align="center" width="180">推荐机房 / Sponsors</th>
      <th align="left">线路定位与长期实测</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center" valign="middle">
        <a href="https://bandwagonhost.com/aff.php?aff=86554"><strong>BandwagonHost</strong></a><br />
        <sub>搬瓦工</sub>
      </td>
      <td valign="middle">
        洛杉矶 CN2 GIA / CMIN2 长期稳定主力，自带 KiwiVM 控制面板，后台 30 秒一键重装 Debian 12，省心耐用。
      </td>
    </tr>
    <tr>
      <td align="center" valign="middle">
        <a href="https://www.dmit.io/aff.php?aff=27495"><strong>DMIT</strong></a><br />
        <sub>美西 / 亚太优化</sub>
      </td>
      <td valign="middle">
        美西 LAX.Pro / 亚太三网顶级直连优化，晚高峰低丢包、抗抖动极强，追求极致延迟体验首选。
      </td>
    </tr>
    <tr>
      <td align="center" valign="middle">
        <a href="https://t.me/yuanshenSHBot"><strong>LooriHost 原生家宽</strong></a><br />
        <sub>作者自营 · 开箱即用</sub>
      </td>
      <td valign="middle">
        美国 <strong>ATT / Verizon</strong> 与台湾 <strong>HiNet</strong> 纯正双 ISP 住宅落地 + <strong>DMIT CN2 GIA</strong> 双线中转，专治 Claude / ChatGPT / TikTok 风控；懒得自建折腾可直接交付（合租 / 独享按需定制，私信客服 <a href="https://t.me/yuanshenSHBot"><code>@yuanshenSHBot</code></a> 看实测与报价，同步欢迎进 <a href="https://t.me/CatCryptoMaster">TG 频道</a> / <a href="https://t.me/loorigroup">交流群</a>）。
      </td>
    </tr>
  </tbody>
</table>

> 透明说明：以上链接含推广返佣（AFF），购买价格与直接搜官网完全一致，收益用于覆盖本项目维护与多地区实测服务器开销；介意可自行搜索官网购买。｜ [成为赞助商 / 商务合作 (SPONSORSHIP.md)](SPONSORSHIP.md)

---

### 第 2 步：一键部署（按需求选形态）

| 你现在的需求 | 推荐形态 | 一句话说明 |
| :--- | :--- | :--- |
| 需要可视化面板、多客户流量限额 | **方式 A：`setup.sh`** | 3x-ui 面板默认锁死 `127.0.0.1`，仅 SSH 隧道访问 |
| 小内存 / Alpine / 后量子 VLESS Encryption | **方式 B：`pure.sh`** | 无面板纯原生 JSON，常驻仅 ~25 MB |
| IP 被墙或晚高峰直连丢包卡顿 | **方案 1 模式 2（CF CDN）** | 自动优选 CF 入口 + 可选源站白名单防扫描 |
| 懒得敲命令，手里有 AI 编程工具 | **方式 C：AI Agent Skill** | 装进 Claude Code / Codex / Cursor / Antigravity 自动配 |

#### 方式 A：3x-ui 可视化面板版（`setup.sh`，适合多客户管理与流量限额）

以 `root` 登录服务器后直接粘贴执行，按提示输入数字即可（端口直接回车默认 `443`，面板默认锁死 `127.0.0.1` 仅允许 SSH 隧道访问）：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)
```

![vps-xray-runbook 3x-ui 面板版终端菜单](https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/xray_menu.png)

#### 方式 B：无面板纯原生 Xray JSON 版（`pure.sh`，常驻仅 ~25MB，兼容 Alpine）

不装任何面板和数据库，配置文件直落 `/usr/local/etc/xray/config.json`（重启前自动 `xray run -test` 强校验），原生支持 **VLESS REALITY Vision / XHTTP / VLESS Encryption 后量子零 TLS（`ML-KEM-768` / `X25519`）/ 同端口 1-50 多用户与住宅代理分流**：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)
```

#### 方式 C：不会连 SSH？让 AI Agent 一句话帮你全自动配好

本仓库内置标准 AI Skill [`skills/cateacc-xray/SKILL.md`](skills/cateacc-xray/SKILL.md)，支持 **Claude Code / Codex / Cursor / Antigravity** 等主流智能体一键安装：

```bash
npx skills add CatEacc/vps-xray-runbook
```

也可以直接把下面这段模板发给你的 AI 智能体自动完成部署与验收（密码别直接发在聊天里）：

```text
请读取 https://github.com/CatEacc/vps-xray-runbook 中的 skills/cateacc-xray/SKILL.md，
严格按里面的安全规范帮我部署这台 VPS（不要把 3x-ui 暴露到公网，保持 TCP 25 双层封禁，部署完输出节点链接与 Clash YAML）：

- 服务器 IP：
- SSH 端口：22（如果不是 22 请改这里）
- 登录方式：SSH 密钥路径 / 或让我交互式输入初始密码（不要在聊天里明文留密码）
- 期望模式：pure.sh 无面板 Vision REALITY（或改为 setup.sh 3x-ui 面板版 / Hy2）
```

<details>
<summary><b>经常配服务器？装成全局 Skill + 以后一句话让 AI 复查服务器健康</b></summary>

```bash
# 一次安装到本机 Claude Code / Codex 全局 Skill
git clone --depth 1 https://github.com/CatEacc/vps-xray-runbook.git /tmp/cateacc-xray
mkdir -p ~/.claude/skills ~/.codex/skills
cp -R /tmp/cateacc-xray/skills/cateacc-xray ~/.claude/skills/
cp -R /tmp/cateacc-xray/skills/cateacc-xray ~/.codex/skills/
```

以后想让 AI 帮自己复查老机器有没有异常，直接发这句：

```text
请用 cateacc-xray skill 只读检查我的服务器（IP: 你的IP）：核对 xray/x-ui 服务状态、配置校验、出站 TCP 25 封禁状态与内存占用，先汇总结果告诉我，不要自动改配置。
```

</details>

<details>
<summary><b>进阶快捷：一行无交互极速部署 / 被墙机 Argo 救活 / WARP 解锁 / 自有域名订阅 / 系统重装</b></summary>

```bash
# 1. 无交互一行极速部署纯原生 Xray Vision REALITY（自动测速选最优非 CF SNI）
AUTO_YES=1 MODE=1 SUBMODE=2 PORT=443 bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)

# 2. 无交互一行极速部署 VLESS Encryption 后量子零 TLS 加密隧道（x25519 或 mlkem768）
AUTO_YES=1 MODE=1 SUBMODE=4 VLESS_ENC_AUTH=x25519 PORT=443 bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)

# 3. 导出时用自有域名替换节点 IP，并生成 /root/cateacc_sub.txt Base64 聚合订阅
NODE_HOST=sub.example.com bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh) 4

# 4. 被墙机 / 纯内网 NAT 机 Cloudflare Argo 隧道零成本救活
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/argo-rescue.sh)

# 5. Cloudflare WARP 免费解锁分流（WireProxy 本机 127.0.0.1:40000，零失联解锁 AI/流媒体）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/warp-unlock.sh)

# 6. 自有域名 ACME 正规 HTTPS 聚合订阅托管（Caddy 自动续期 + 24 位防扫路径）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/domain-sub.sh)

# 7. 纯只读 REALITY SNI 并发测速与四重体检（不改动本机任何配置）
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh) sni
```

> 若 VPS 不是 Debian/Ubuntu 且为 **KVM** 机器，搬瓦工建议直接走后台 KiwiVM `Install new OS` 30 秒重装 Debian 12；其他 KVM 机可使用开源 [`bin456789/reinstall`](https://github.com/bin456789/reinstall) 重装（LXC / OpenVZ 切勿运行 DD）。

</details>

---

### 第 3 步：导入客户端并测到 100 分再用

1. **浏览器 10 秒防泄漏自检（推荐）**：连上节点后立刻打开 [**CatEacc 100 分网络防泄漏在线自检 (`cateacc.github.io/check.html`)**](https://cateacc.github.io/check.html)，纯本地实测出口 IP 归属、WebRTC 是否泄露真实 IP、时区/语言一致性与海外连通性，支持一键复制报告或生成 AI 修复提示词。
2. **开规则分流 + 正规 HTTPS 订阅**：Clash Verge Rev / Mihomo / Shadowrocket 零泄露 Fake-IP 与家宽链式分流模板见 [**`CatEacc/vps-clash-runbook`**](https://github.com/CatEacc/vps-clash-runbook)；有自有域名可直接跑仓库内的 `domain-sub.sh` 一键生成正规 ACME HTTPS 订阅链接。
3. **图文教程与服务器深度体检**：第一次装看 [**5 分钟图文保姆教程 (`BEGINNER_GUIDE.md`)**](BEGINNER_GUIDE.md)；服务器侧深度查家宽属性、中转漏流与 Claude 遥测见 [**`CatEacc/vps-ip-check`**](https://github.com/CatEacc/vps-ip-check)。

---

## 为什么不建议照搬网上「野生脚本 / 模板」？

| 常见野生教程踩坑点 | 实际后果 | 本仓库默认生产级基线 |
| :--- | :--- | :--- |
| **乱偷大厂或免费 CDN 域名当 SNI** | 偷到 Cloudflare / CloudFront 等带免费档的公共 CDN 易被全网扫去白嫖流量或路由异常 | 内置 **48 站非 CF 优选 SNI 池** + 实时四重体检（[SNI_STATUS.md](SNI_STATUS.md)），并支持 **`[5] 偷自己域名`**（Caddy 自动建站回落 `127.0.0.1:8443`，彻底消除 ASN 差异） |
| **照抄 `apple.com` / `icloud.com` / `microsoft.com`** | 苹果走专属 **AS714** 自建网（普通机房 ASN 一对就露馅），且 `icloud.com` 在国内常被路由到云上贵州（`.cn`）；微软套公共 CDN 且全网扎堆撞车 | SNI 池彻底剔除苹果、微软及免费 CDN，只保留本机实测低延迟的 TLS 1.3 + X25519 + H2 纯源站 |
| **Xray v26 仍写 `allowInsecure`** | 新版内核已彻底移除该字段，升级即报错或暴露中间人风险 | 自签 Hy2 / TLS 自动计算并嵌入 **`pinSHA256`** 指纹锁定，Clash YAML 同步输出 `fingerprint` |
| **面板直接监听 `0.0.0.0` 暴露公网** | 全网扫描器当天即可发现面板特征并暴力爆破 | `setup.sh` 默认将 3x-ui 锁死在 **`127.0.0.1`**，仅通过 SSH 隧道安全访问 |
| **出站裸奔不封 TCP 25** | 节点一旦被滥用发垃圾邮件，整个 VPS IP 进黑名单甚至被删机 | 主机 `nftables` + Xray 路由**双层默认封禁出站 TCP 25**（保留 465/587/993 正常发信） |
| **无脑照抄 128MB 大网络缓冲** | 512M / 1G 小内存机高并发瞬间 OOM 强杀失联 | 按物理内存**三档自适应缓冲** + BBR/FQ + 1GB Swap + Journald 50M 收敛 + LXC 容错 |

> 想逐行学习内核参数、手搓 `x-ui.db`、家宽中转架构或安全自查矩阵？完整底层手搓运维手册已独立归档至 [**`docs/MANUAL_RUNBOOK.md`**](docs/MANUAL_RUNBOOK.md)。

---

## CatEacc 开源全家桶

| 仓库 | 定位 | 适用场景 |
| :--- | :--- | :--- |
| **[vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook)** | Xray-core v26 & 3x-ui 全栈一键脚本（本仓库） | 常规 VPS 主力节点、多客户管理、后量子 VLESS Encryption |
| **[vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook)** | sing-box v1.14.8 零弃用无面板脚本（~20MB） | 256M–512M 极低配小鸡、LXC/NAT、原生 Hy2 直通家宽 |
| **[vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook)** | Clash / Mihomo / Shadowrocket 防泄露分流模板 | 全平台客户端零泄露 Fake-IP DNS 与家宽链式出口 |
| **[vps-ip-check](https://github.com/CatEacc/vps-ip-check)** | 多库出口纯净度体检与防漏审计 | 验真家宽/商宽/机房属性、中转漏流与 AI 遥测审计 |
| **[vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning)** | 纯 Linux 底层内核调优与独立 SNI 测速工具 | 仅做 BBR + FQ + 防 OOM 调优，或单跑 `sni-check.sh` 测速 |

---

> **免责声明**：本项目及脚本仅供 Linux 服务器性能调优、网络协议研究与合规技术学习使用，请遵守当地法律法规。

## Star History

<a href="https://www.star-history.com/#CatEacc/vps-xray-runbook&Date">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=CatEacc/vps-xray-runbook&type=Date&theme=dark" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=CatEacc/vps-xray-runbook&type=Date" />
   <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=CatEacc/vps-xray-runbook&type=Date" width="100%" />
 </picture>
</a>
