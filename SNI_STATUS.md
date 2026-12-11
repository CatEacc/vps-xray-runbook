# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-12 04:41 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **41** 站 ｜ **PASS: 41** ｜ **WARN: 0**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 81 ms | OK |
| `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 86 ms | OK |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 125 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 314 ms | OK |
| `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 401 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.ebay.com` | eBay 国际电商 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 146 ms | OK |
| `www.airbnb.com` | Airbnb 爱彼迎 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 246 ms | OK |
| `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 103 ms | OK |
| `www.amd.com` | AMD 芯片官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 248 ms | OK |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 195 ms | OK |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 75 ms | OK |
| `www.aircanada.com` | 加拿大航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 252 ms | OK |
| `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 247 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 241 ms | OK |
| `www.nintendo.co.jp` | 任天堂日本官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 245 ms | OK |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 649 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.mandarinoriental.com` | 香港文华东方酒店 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 191 ms | OK |
| `www.k11musea.com` | 香港 K11 MUSEA | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 121 ms | OK |
| `www.pacificplace.com.hk` | 香港太古广场 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 693 ms | OK |
| `www.cathaypacific.com` | 国泰航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 269 ms | OK |
| `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 209 ms | OK |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.singaporeair.com` | 新加坡航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 145 ms | OK |
| `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 296 ms | OK |
| `www.smu.edu.sg` | 新加坡管理大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 491 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.msi.com` | 微星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 330 ms | OK |
| `www.gigabyte.com` | 技嘉国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 196 ms | OK |
| `www.evaair.com` | 台湾长荣航空 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 272 ms | OK |
| `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 621 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.naver.com` | 韩国 Naver 门户 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 632 ms | OK |
| `www.samsung.com` | 三星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 272 ms | OK |
| `www.koreanair.com` | 大韩航空官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 145 ms | OK |
| `www.coupang.com` | 韩国 Coupang 电商 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 210 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.bosch.com` | 德国博世官网 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 224 ms | OK |
| `www.adidas.com` | 德国阿迪达斯官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 91 ms | OK |
| `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 394 ms | OK |
| `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 679 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.virginatlantic.com` | 英国维珍航空 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 170 ms | OK |
| `www.marksandspencer.com` | 英国玛莎百货 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 127 ms | OK |
| `www.unilever.com` | 英国联合利华 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 116 ms | OK |
| `www.arm.com` | 英国 ARM 官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 290 ms | OK |
| `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 272 ms | OK |
