# REALITY 9 大地区纯源站 (Direct) 优选 SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-10 17:38 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **35** 站 ｜ **PASS: 35** ｜ **WARN: 0**（全部零 CF / Akamai / Fastly / CloudFront 纯源站）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 211 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 474 ms | OK |
| `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 311 ms | OK |
| `archlinux.org` | Arch Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1095 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 47 ms | OK |
| `www.washington.edu` | 华盛顿大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 468 ms | OK |
| `www.ufl.edu` | 佛罗里达大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 153 ms | OK |
| `www.virginia.edu` | 弗吉尼亚大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 235 ms | OK |
| `mirror.xtom.com` | 美国 xTom 开源镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 237 ms | OK |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 142 ms | OK |
| `www.torontomu.ca` | 多伦多都会大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 66 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 887 ms | OK |
| `www.nii.ac.jp` | 日本国立信息学研究所 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1314 ms | OK |
| `www.ynu.ac.jp` | 横滨国立大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1618 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `lib.hku.hk` | 香港大学图书馆 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1028 ms | OK |
| `www.hkapa.edu` | 香港演艺学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 439 ms | OK |
| `mirror.xtom.com.hk` | 香港 xTom 开源镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 474 ms | OK |
| `mirror.hk.leaseweb.net` | 香港 Leaseweb 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 779 ms | OK |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `mirror.sg.leaseweb.net` | 新加坡 Leaseweb 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 696 ms | OK |
| `mirror.freedif.org` | 新加坡 FreeDif 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1083 ms | OK |
| `mirror.sg.gs` | 新加坡 SG.GS 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 2143 ms | OK |
| `mirror.xtom.sg` | 新加坡 xTom 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 619 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 909 ms | OK |
| `www.pccu.edu.tw` | 台湾中国文化大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 889 ms | OK |
| `www.ncu.edu.tw` | 台湾中央大学 | **PASS** | TLSv1.3 | h2 | 403 | Direct | 1643 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.ruliweb.com` | 韩国 Ruliweb 门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 437 ms | OK |
| `ftp.kaist.ac.kr` | 韩国 KAIST 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1217 ms | OK |
| `www.cafe24.com` | 韩国 Cafe24 平台 | **PASS** | TLSv1.3 | h2 | 405 | Direct | 1425 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 292 ms | OK |
| `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 873 ms | OK |
| `www.kth.se` | 瑞典皇家理工学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 592 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.st-andrews.ac.uk` | 英国圣安德鲁斯大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 266 ms | OK |
| `www.kcl.ac.uk` | 伦敦国王学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 674 ms | OK |
| `www.lse.ac.uk` | 伦敦政治经济学院 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 728 ms | OK |
| `www.nottingham.ac.uk` | 英国诺丁汉大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 639 ms | OK |
