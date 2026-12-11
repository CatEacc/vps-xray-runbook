# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-12 04:17 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **35** 站 ｜ **PASS: 26** ｜ **WARN: 9**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 34 ms | OK |
| `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 50 ms | OK |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 46 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 264 ms | OK |
| `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 306 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 38 ms | OK |
| `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 113 ms | OK |
| `www.ebay.com` | eBay 电商官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 115 ms | OK |
| `www.airbnb.com` | Airbnb 爱彼迎 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 51 ms | OK |
| `www.nvidia.com` | NVIDIA 英伟达官网 | **WARN** | TLSv1.3 | h2 | 307 | Akamai | 45 ms | 跳转(307) |
| `www.amd.com` | AMD 芯片官网 | **WARN** | TLSv1.3 | h2 | 301 | Akamai | 90 ms | 跳转(301) |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 45 ms | OK |
| `www.aircanada.com` | 加拿大航空官网 | **WARN** | TLSv1.3 | h2 | 301 | Akamai | 92 ms | 跳转(301) |
| `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 157 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.nintendo.co.jp` | 任天堂日本官网 | **WARN** | TLSv1.3 | h2 | 301 | Akamai | 138 ms | 跳转(301) |
| `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 238 ms | OK |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 805 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.hkex.com.hk` | 香港交易所官网 | **WARN** | TLSv1.3 | h2 | 302 | Akamai | 519 ms | 跳转(302) |
| `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 246 ms | OK |
| `www.cathaypacific.com` | 国泰航空官网 | **WARN** | TLSv1.3 | h2 | 301 | Akamai | 84 ms | 跳转(301) |
| `www.mtr.com.hk` | 香港港铁官网 | **WARN** | TLSv1.3 | h2 | 301 | Akamai | 170 ms | 跳转(301) |
| `www.ust.hk` | 香港科技大学 | **WARN** | TLSv1.3 | h2 | 308 | Direct | 437 ms | 跳转(308) |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 297 ms | OK |
| `www.singaporeair.com` | 新加坡航空官网 | **WARN** | TLSv1.3 | h2 | 301 | Akamai | 184 ms | 跳转(301) |
| `mirror.xtom.sg` | 新加坡 xTom 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 550 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 730 ms | OK |
| `www.pccu.edu.tw` | 台湾中国文化大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 789 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.naver.com` | 韩国最大门户 Naver | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 454 ms | OK |
| `ftp.kaist.ac.kr` | 韩国 KAIST 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1347 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.bosch.com` | 德国博世官网 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 163 ms | OK |
| `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 302 ms | OK |
| `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 285 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.bbc.com` | BBC 官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 120 ms | OK |
| `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 203 ms | OK |
| `www.arm.com` | 英国 ARM 芯片官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 146 ms | OK |
