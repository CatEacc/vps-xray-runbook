# 介绍

最好用的 Xray & 3x-ui 一键安装脚本 & 管理脚本

# 特点

- 快速安装 (15 秒完成)
- 无敌好用
- 零学习成本
- 简化所有流程
- 自动化 TLS (Caddy 自动签证书)
- 屏蔽 BT
- 默认双层封禁出站 TCP 25
- 面板默认锁死本地 127.0.0.1
- 无面板模式仅占 25MB 内存
- 纯明文 Shell + Python 可审计
- 支持所有主流防封协议
- 一键添加 VLESS-REALITY (默认)
- 一键添加 Shadowsocks 2022
- 一键添加 VLESS-(WS/XHTTP)-TLS
- 一键添加 VLESS Encryption (后量子零 TLS)
- 一键添加 Hysteria 2 (端口跳跃)
- 一键添加 CF CDN 四段企业 IP 优选
- 一键添加同端口 1-50 多用户住宅代理分流
- 一键启用 BBR + fq 与小内存防 OOM
- 一键更改伪装域名 (内置 48 站非 CF 优选 SNI)
- 一键偷自己域名回落 8443
- 一键被墙机 Argo 救活 / WARP 免费解锁
- 一键生成自有域名 HTTPS 订阅
- 一键输出通用链接 / 二维码 / Clash YAML
- 支持 Claude Code / Codex 一键自动部署
- 还有更多...

# 设计理念

设计理念为：**不坑人、不暴露、不偷烂域名**

市面上大多数脚本为了图省事，默认把面板直接暴露在公网、偷被全网扫烂的免费 CDN，或者不管小内存无脑套大缓冲导致 OOM。

本脚本按生产环境基线编写：把容易踩的坑全部在安装时默认堵死，同时提供极简无面板版（`pure.sh`）和可视化面板版（`setup.sh`），装完直接输出可用节点与客户端配置。

# 文档

门户与在线防漏自检：https://cateacc.github.io/

5 分钟图文教程：[GitHub Wiki 保姆教程与 CF 排障手册](https://github.com/CatEacc/vps-xray-runbook/wiki) · [docs/BEGINNER_GUIDE.md](docs/BEGINNER_GUIDE.md) · [48 站 SNI 看板](SNI_STATUS.md) · [底层手搓手册](docs/MANUAL_RUNBOOK.md) · [English](docs/README_EN.md) · [Русский](docs/README_RU.md)

原生双 ISP 家宽（美国 ATT / Verizon / 台湾 HiNet，合租/独享按需定制，私信看实测与报价）：https://t.me/yuanshenSHBot

# 安装

无面板纯原生 JSON（推荐，常驻 ~25MB）：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)
```

3x-ui 面板版（默认锁死 127.0.0.1，仅 SSH 隧道访问）：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)
```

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

自建机房参考 (含 AFF 官网同价):
  BandwagonHost (搬瓦工): https://bandwagonhost.com/aff.php?aff=86554
  DMIT (美西/亚太优化):   https://www.dmit.io/aff.php?aff=27495

反馈问题: https://github.com/CatEacc/vps-xray-runbook/issues
频道 / 群: https://t.me/CatCryptoMaster · https://t.me/loorigroup
```
