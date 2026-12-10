# REALITY 9 大地区纯源站 (Direct) 优选 SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-11 00:00 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **35** 站 ｜ **PASS: 35** ｜ **WARN: 0**（全部零 CF / Akamai / Fastly / CloudFront 纯源站）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 105 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 554 ms | OK |
| `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 300 ms | OK |
| `archlinux.org` | Arch Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 912 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 88 ms | OK |
| `www.washington.edu` | 华盛顿大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 216 ms | OK |
| `www.ufl.edu` | 佛罗里达大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 233 ms | OK |
| `www.virginia.edu` | 弗吉尼亚大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 355 ms | OK |
| `mirror.xtom.com` | 美国 xTom 开源镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 298 ms | OK |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 196 ms | OK |
| `www.torontomu.ca` | 多伦多都会大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 107 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 871 ms | OK |
| `www.nii.ac.jp` | 日本国立信息学研究所 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1423 ms | OK |
| `www.ynu.ac.jp` | 横滨国立大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1721 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `lib.hku.hk` | 香港大学图书馆 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1085 ms | OK |
| `www.hkapa.edu` | 香港演艺学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 533 ms | OK |
| `mirror.xtom.com.hk` | 香港 xTom 开源镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 488 ms | OK |
| `mirror.hk.leaseweb.net` | 香港 Leaseweb 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 837 ms | OK |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `mirror.sg.leaseweb.net` | 新加坡 Leaseweb 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 730 ms | OK |
| `mirror.freedif.org` | 新加坡 FreeDif 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 562 ms | OK |
| `mirror.sg.gs` | 新加坡 SG.GS 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 4774 ms | OK |
| `mirror.xtom.sg` | 新加坡 xTom 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 595 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 870 ms | OK |
| `www.pccu.edu.tw` | 台湾中国文化大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 681 ms | OK |
| `www.ncu.edu.tw` | 台湾中央大学 | **PASS** | TLSv1.3 | h2 | 403 | Direct | 1484 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.ruliweb.com` | 韩国 Ruliweb 门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 365 ms | OK |
| `ftp.kaist.ac.kr` | 韩国 KAIST 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1104 ms | OK |
| `www.cafe24.com` | 韩国 Cafe24 平台 | **PASS** | TLSv1.3 | h2 | 405 | Direct | 1401 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 393 ms | OK |
| `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 838 ms | OK |
| `www.kth.se` | 瑞典皇家理工学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 595 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.st-andrews.ac.uk` | 英国圣安德鲁斯大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 773 ms | OK |
| `www.kcl.ac.uk` | 伦敦国王学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 803 ms | OK |
| `www.lse.ac.uk` | 伦敦政治经济学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 806 ms | OK |
| `www.nottingham.ac.uk` | 英国诺丁汉大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 915 ms | OK |
