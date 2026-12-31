<div align="center">

# vps-xray-runbook

**简体中文** · [English](docs/README_EN.md)

[![Release](docs/badges/release.svg)](https://github.com/CatEacc/vps-xray-runbook/releases)
[![Xray-core](docs/badges/xray-core.svg)](https://github.com/XTLS/Xray-core/releases)
[![3x-ui](docs/badges/3x-ui.svg)](https://github.com/MHSanaei/3x-ui/releases)
[![CI](docs/badges/ci.svg)](https://github.com/CatEacc/vps-xray-runbook/actions)
[![License](docs/badges/license.svg)](LICENSE)
[![Telegram](docs/badges/telegram.svg)](https://t.me/CatCryptoMaster)
[![Portal](docs/badges/portal.svg)](https://cateacc.github.io/)

<p>
  <b>中文</b> ·
  <a href="docs/README_EN.md"><b>English</b></a> ·
  <a href="docs/README_RU.md"><b>Русский</b></a> ·
  <a href="https://github.com/CatEacc/vps-xray-runbook/wiki"><b>5 分钟教程</b></a> ·
  <a href="SNI_STATUS.md"><b>48 站 SNI 看板</b></a> ·
  <a href="docs/MANUAL_RUNBOOK.md"><b>底层手册</b></a> ·
  <a href="https://cateacc.github.io/"><b>开源门户</b></a>
</p>

</div>

买完海外 VPS 后，把下面命令粘进 SSH 终端跑一遍，就能一键搭好自己的独享高速节点。

提供两条路线：**无面板纯原生版（`pure.sh`，常驻 ~25MB，新手首选）** 与 **3x-ui 网页面板版（`setup.sh`，默认锁死 `127.0.0.1` 仅 SSH 隧道访问）**。

> **环境要求**：`pure.sh` 支持 Debian / Ubuntu / Alpine，`setup.sh` 支持 Debian / Ubuntu；均需 `root` 权限，支持 `amd64` / `arm64` 架构。

![Xray & 3x-ui 交互菜单实拍](docs/xray_menu.png)

# 纯新手 3 步直接上网（不用懂技术）

### 第 1 步：复制下面一条命令，粘进 SSH 终端回车

绝大多数人 / 512M 以下小鸡，直接用这条（无面板纯原生，最省内存、不容易出岔子）：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)
```

需要网页后台点鼠标管理多用户的，用这条（Debian / Ubuntu，3x-ui 面板版）：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)
```

如果你用 `Claude Code` / `Codex` / `Antigravity`，也可以直接让 AI 帮你配：

```bash
npx skills add CatEacc/vps-xray-runbook
```

> 还没买 VPS？自建机房推荐（含 AFF 官网同价）：[搬瓦工 BandwagonHost（优惠码 `BWHCGLUKKB` 立减 6.77%）](https://bandwagonhost.com/aff.php?aff=86554) · [DMIT 美西 / 亚太三网优化](https://www.dmit.io/aff.php?aff=27495)
>
> 实在看不懂？联系 [@yuanshenSHBot](https://t.me/yuanshenSHBot) 购买优化线路/家宽，或支付 5U（35 人民币）提供技术支持。

### 第 2 步：全程一路按回车，进阶项按需开启

- 脚本跑起来后会出现中文菜单和几个 `[y/N]` 提问，**新手或看不懂的选项一律直接按回车用默认值即可**。
- **抗量子签名 `mldsa65`**：使用**最新版 v2rayN / v2rayNG** 可放心输 `y` 开启；开启后链接会附带较长的后量子公钥并自动跳过终端二维码，直接整段复制导入即可（老版本客户端或想直接扫码的保持默认回车）。
- **绑定后端家宽落地**：仅在你已有额外家宽/住宅代理需要中转时才输 `y`，普通直连自用直接回车跳过（选 `y` 但留空不填会导致节点不通）。

### 第 3 步：屏幕弹出 `vless://` 链接和二维码 = 已经搭好了

- **弹出二维码不是报错！** 这代表你的 VPS 节点已经安装成功并正在运行。
- 复制整条 `vless://...` 链接（或直接用手机扫码），打开 [**30 秒四端极速上手页（自动识别 Win / Mac / iPhone / Android）**](https://cateacc.github.io/start.html)，照着红框下载正版客户端（`v2rayN` / `FlClash` / `Shadowrocket`）粘贴进去就能上网。
- **重要避坑**：**不要去百度或第三方下载站搜客户端**（容易下到缺运行库报错或夹带私货的套壳魔改包），客户端一律从上面指南里的 GitHub 官方链接下载。

# 核心特点

- **双路线全覆盖**：25MB 纯 JSON 无面板版与 3x-ui 可视化面板版按需二选一，100% 明文 Shell + Python 可审计。
- **主流防封协议一站齐**：一键部署 `VLESS-REALITY (Vision/XHTTP)`、`VLESS Encryption` 后量子零 TLS、`Shadowsocks 2022`、`Hysteria 2`（端口跳跃）与 `CF CDN` 四段企业 IP 优选。
- **内置 48 站非 CF 优选 SNI**：9 大地区自动测速 + 四重复检，拒绝偷国内 CDN 与 Cloudflare 域名，支持偷自有域名回落。
- **默认安全与防 OOM**：面板默认锁死 `127.0.0.1`，双层封禁出站 `TCP 25` 并拦截 BT，自动加载独立 `nftables` 表防护 `CVE-2026-157840`（ConfusedTCP），按物理内存分档配置 `BBR + fq`。
- **救砖与链式分流**：内置被墙机 `Argo` 救活、`WARP` 免费解锁、同端口 1-50 多用户住宅代理分流与自有域名 HTTPS 订阅。
- **全端交付与 AI 代配**：装完直接输出通用链接 / 二维码 / Clash YAML / Loon 配置，原生支持 `Claude Code` / `Codex` AI Agent Skill 一句话部署。

# 文档与运维手册

- **5 分钟纯小白图文教程**：[GitHub Wiki 逐屏保姆教程与 CF 排障](https://github.com/CatEacc/vps-xray-runbook/wiki)
- **底层手动运维手册**：[完整架构原理与生产排障手册](docs/MANUAL_RUNBOOK.md)（SQLite WAL / 后量子 / 四端防漏排障）
- **30 秒四端极速上手页**：[自动识别 Win / Mac / iPhone / Android 照红框点](https://cateacc.github.io/start.html)
- **在线工具与实时看板**：[100 分网络防泄漏在线自检](https://cateacc.github.io/check.html) · [48 站非 CF 优选 SNI 看板](SNI_STATUS.md) · [开源总门户](https://cateacc.github.io/)
- **姊妹仓库（256M 小鸡极致轻量）**：[vps-singbox-runbook（sing-box v1.14+ 无面板一键脚本）](https://github.com/CatEacc/vps-singbox-runbook)
- **多语言文档**：[English](docs/README_EN.md) · [Русский](docs/README_RU.md)
- **原生双 ISP 家宽**：美国 ATT / Verizon / 台湾 HiNet 合租或独享按需定制，私信看实测与报价 https://t.me/yuanshenSHBot

# 帮助

```text
常用脚本与无交互参数:

  pure.sh                       无面板纯原生 Xray 交互菜单
  setup.sh                      3x-ui 面板版交互菜单 (默认锁 127.0.0.1)
  scripts/argo-rescue.sh        被墙机 / NAT 机 Cloudflare Argo 救活
  scripts/warp-unlock.sh        Cloudflare WARP 免费解锁 (127.0.0.1:40000)
  scripts/domain-sub.sh         自有域名 ACME HTTPS 聚合订阅托管

无交互极速部署:
  AUTO_YES=1 MODE=1 SUBMODE=2 PORT=443 bash <(curl -fsSL .../pure.sh)   # REALITY Vision
  AUTO_YES=1 MODE=1 SUBMODE=4 PORT=443 bash <(curl -fsSL .../pure.sh)   # VLESS Encryption 后量子

AI Agent Skill:
  npx skills add CatEacc/vps-xray-runbook
```

# 社区与许可

- **问题反馈**：[提交 GitHub Issue](https://github.com/CatEacc/vps-xray-runbook/issues)
- **Telegram**：[公告频道](https://t.me/CatCryptoMaster) · [交流群组](https://t.me/loorigroup)
- **开源协议**：本项目基于 [MIT License](LICENSE) 开源。
