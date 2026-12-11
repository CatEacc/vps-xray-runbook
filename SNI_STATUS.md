# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-12 04:22 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **35** 站 ｜ **PASS: 34** ｜ **WARN: 1**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 58 ms | OK |
| `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 95 ms | OK |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 28 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 149 ms | OK |
| `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 313 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 69 ms | OK |
| `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 103 ms | OK |
| `www.ebay.com` | eBay 电商官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 126 ms | OK |
| `www.airbnb.com` | Airbnb 爱彼迎 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 47 ms | OK |
| `www.nvidia.com` | NVIDIA 英伟达官网 | **PASS** | TLSv1.3 | h2 | 307 | Akamai | 123 ms | OK |
| `www.amd.com` | AMD 芯片官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 43 ms | OK |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 41 ms | OK |
| `www.aircanada.com` | 加拿大航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 27 ms | OK |
| `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 120 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.nintendo.co.jp` | 任天堂日本官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 277 ms | OK |
| `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 164 ms | OK |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1140 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.hkex.com.hk` | 香港交易所官网 | **PASS** | TLSv1.3 | h2 | 302 | Akamai | 138 ms | OK |
| `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 227 ms | OK |
| `www.cathaypacific.com` | 国泰航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 173 ms | OK |
| `www.mtr.com.hk` | 香港港铁官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 130 ms | OK |
| `www.ust.hk` | 香港科技大学 | **WARN** | TLSv1.3 | h2 | 308 | Direct | 413 ms | 跨域跳转(308->hkust.edu.hk) |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 253 ms | OK |
| `www.singaporeair.com` | 新加坡航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 87 ms | OK |
| `mirror.xtom.sg` | 新加坡 xTom 镜像站 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 616 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 900 ms | OK |
| `www.pccu.edu.tw` | 台湾中国文化大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 770 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.naver.com` | 韩国最大门户 Naver | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 441 ms | OK |
| `ftp.kaist.ac.kr` | 韩国 KAIST 开源镜像 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 1198 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.bosch.com` | 德国博世官网 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 243 ms | OK |
| `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 436 ms | OK |
| `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 308 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.bbc.com` | BBC 官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 231 ms | OK |
| `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 120 ms | OK |
| `www.arm.com` | 英国 ARM 芯片官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 106 ms | OK |
