# REALITY 9 大地区非 CF 优选 SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-04 19:49 UTC+8**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  
> 巡检汇总：共 **47** 站 ｜ **PASS: 44** ｜ **WARN: 3**  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

## 全球通用兜底池 (Global)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.gentoo.org` | Gentoo Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 9 ms | OK |
| `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 81 ms | OK |
| `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 238 ms | OK |
| `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 16 ms | OK |
| `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 7 ms | OK |

## 美国 (US)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.ebay.com` | eBay 国际电商 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 37 ms | OK |
| `www.airbnb.com` | Airbnb 国际民宿 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 43 ms | OK |
| `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 36 ms | OK |
| `www.stanford.edu` | 斯坦福大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 85 ms | OK |
| `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 15 ms | OK |

## 加拿大 (CA)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 10 ms | OK |
| `www.ubc.ca` | 英属哥伦比亚大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 17 ms | OK |

## 日本 (JP)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 17 ms | OK |
| `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 526 ms | OK |
| `www.honda.co.jp` | 本田日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 199 ms | OK |
| `www.yamaha.com` | 雅马哈国际官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 35 ms | OK |
| `www.lovelive-anime.jp` | 日本动漫官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 8 ms | OK |

## 香港 (HK)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.mandarinoriental.com` | 香港文华东方酒店 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 23 ms | OK |
| `www.k11musea.com` | 香港 K11 MUSEA | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 27 ms | OK |
| `www.pacificplace.com.hk` | 香港太古广场 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 250 ms | OK |
| `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 8 ms | OK |
| `www.hku.hk` | 香港大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 212 ms | OK |

## 新加坡 (SG)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.grab.com` | Grab 东南亚出行 | **WARN** | TLSv1.3 | h2 | 302 | Non-CF | 8 ms | 跳转(302) |
| `www.changiairport.com` | 新加坡樟宜机场 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 15 ms | OK |
| `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 247 ms | OK |
| `www.smu.edu.sg` | 新加坡管理大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 591 ms | OK |
| `www.sutd.edu.sg` | 新加坡科技设计大学 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 252 ms | OK |

## 台湾 (TW)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.asus.com` | 华硕国际官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 4 ms | OK |
| `www.msi.com` | 微星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 123 ms | OK |
| `www.gigabyte.com` | 技嘉国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 20 ms | OK |
| `www.evaair.com` | 台湾长荣航空 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 25 ms | OK |
| `www.gskill.com` | 台湾芝奇内存 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 74 ms | OK |

## 韩国 (KR)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.naver.com` | 韩国 Naver 门户 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 27 ms | OK |
| `www.samsung.com` | 三星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 17 ms | OK |
| `www.koreanair.com` | 大韩航空官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 31 ms | OK |
| `www.coupang.com` | 韩国 Coupang 电商 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 25 ms | OK |
| `www.cj.net` | 韩国 CJ 集团官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 213 ms | OK |

## 欧洲 (EU)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.adidas.com` | 德国阿迪达斯官网 | **PASS** | TLSv1.3 | h2 | 403 | Non-CF | 24 ms | OK |
| `www.nokia.com` | 芬兰诺基亚官网 | **WARN** | TLSv1.3 | h2 | 200 | CF | 21 ms | 疑似CF |
| `www.mercedes-benz.com` | 梅赛德斯-奔驰官网 | **WARN** | TLSv1.3 | h2 | 302 | Non-CF | 55 ms | 跳转(302) |
| `www.tudelft.nl` | 荷兰代尔夫特理工 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 104 ms | OK |
| `www.postgresql.org` | PostgreSQL (奥地利) | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 88 ms | OK |

## 英国 (GB)

| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| `www.virginatlantic.com` | 英国维珍航空 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 16 ms | OK |
| `www.marksandspencer.com` | 英国玛莎百货 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 18 ms | OK |
| `www.unilever.com` | 英国联合利华 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 38 ms | OK |
| `www.arm.com` | 英国 Arm 架构官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 27 ms | OK |
| `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Non-CF | 99 ms | OK |
