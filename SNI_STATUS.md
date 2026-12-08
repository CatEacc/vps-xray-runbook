# REALITY 9 大地区非 CF 优选 SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-09 00:00 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **47** 站 ｜ **PASS: 47** ｜ **WARN: 0**  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.gentoo.org` | Gentoo Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 75 ms | OK |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 78 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 1183 ms | OK |
| `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 27 ms | OK |
| `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 40 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.ebay.com` | eBay 国际电商 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 71 ms | OK |
| `www.airbnb.com` | Airbnb 国际民宿 | **PASS** | TLSv1.3 | h2 | - | Non-CF | 103 ms | OK |
| `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 36 ms | OK |
| `www.stanford.edu` | 斯坦福大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 81 ms | OK |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 113 ms | OK |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 51 ms | OK |
| `www.ubc.ca` | 英属哥伦比亚大学 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 144 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 196 ms | OK |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 511 ms | OK |
| `www.honda.co.jp` | 本田日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 197 ms | OK |
| `www.yamaha.com` | 雅马哈国际官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 111 ms | OK |
| `www.lovelive-anime.jp` | 日本动漫官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 154 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.mandarinoriental.com` | 香港文华东方酒店 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 149 ms | OK |
| `www.k11musea.com` | 香港 K11 MUSEA | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 118 ms | OK |
| `www.pacificplace.com.hk` | 香港太古广场 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 468 ms | OK |
| `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 173 ms | OK |
| `www.hku.hk` | 香港大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 165 ms | OK |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.singtel.com` | 新加坡电信官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 107 ms | OK |
| `www.changiairport.com` | 新加坡樟宜机场 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 114 ms | OK |
| `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 264 ms | OK |
| `www.smu.edu.sg` | 新加坡管理大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 396 ms | OK |
| `www.sutd.edu.sg` | 新加坡科技设计大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 399 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.asus.com` | 华硕国际官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 80 ms | OK |
| `www.msi.com` | 微星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 357 ms | OK |
| `www.gigabyte.com` | 技嘉国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 140 ms | OK |
| `www.evaair.com` | 台湾长荣航空 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 375 ms | OK |
| `www.gskill.com` | 台湾芝奇内存 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 188 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.naver.com` | 韩国 Naver 门户 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 404 ms | OK |
| `www.samsung.com` | 三星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 220 ms | OK |
| `www.koreanair.com` | 大韩航空官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 95 ms | OK |
| `www.coupang.com` | 韩国 Coupang 电商 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 176 ms | OK |
| `www.cj.net` | 韩国 CJ 集团官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 318 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.adidas.com` | 德国阿迪达斯官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 90 ms | OK |
| `www.sorbonne-universite.fr` | 法国索邦大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 167 ms | OK |
| `www.kth.se` | 瑞典皇家理工学院 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 691 ms | OK |
| `www.tudelft.nl` | 荷兰代尔夫特理工 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 191 ms | OK |
| `www.postgresql.org` | PostgreSQL (奥地利) | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 412 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.virginatlantic.com` | 英国维珍航空 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 94 ms | OK |
| `www.marksandspencer.com` | 英国玛莎百货 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 121 ms | OK |
| `www.unilever.com` | 英国联合利华 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 80 ms | OK |
| `www.arm.com` | 英国 Arm 架构官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 184 ms | OK |
| `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 165 ms | OK |
