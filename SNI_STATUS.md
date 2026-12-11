# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-12 04:53 UTC+8**（GitHub Ubuntu US Runner 定时探测，仅计纯 TCP + TLS 1.3 握手耗时，不含冷启动 DNS；跨洲纯源站在对应本地 VPS 实测通常为 1–15 ms）  
> 巡检汇总：共 **41** 站 ｜ **PASS: 41** ｜ **WARN: 0**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

| 地区 | 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| **Global** | `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 30 ms | OK |
| **Global** | `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 20 ms | OK |
| **Global** | `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 33 ms | OK |
| **Global** | `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 82 ms | OK |
| **Global** | `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 275 ms | OK |
| **US** | `www.ebay.com` | eBay 国际电商 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 13 ms | OK |
| **US** | `www.airbnb.com` | Airbnb 爱彼迎 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 11 ms | OK |
| **US** | `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 29 ms | OK |
| **US** | `www.amd.com` | AMD 芯片官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 31 ms | OK |
| **US** | `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 33 ms | OK |
| **CA** | `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 29 ms | OK |
| **CA** | `www.aircanada.com` | 加拿大航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 13 ms | OK |
| **CA** | `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 64 ms | OK |
| **JP** | `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 36 ms | OK |
| **JP** | `www.nintendo.co.jp` | 任天堂日本官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 27 ms | OK |
| **JP** | `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 271 ms | OK |
| **HK** | `www.mandarinoriental.com` | 香港文华东方酒店 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 55 ms | OK |
| **HK** | `www.k11musea.com` | 香港 K11 MUSEA | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 20 ms | OK |
| **HK** | `www.pacificplace.com.hk` | 香港太古广场 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 30 ms | OK |
| **HK** | `www.cathaypacific.com` | 国泰航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 11 ms | OK |
| **HK** | `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 20 ms | OK |
| **SG** | `www.singaporeair.com` | 新加坡航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 11 ms | OK |
| **SG** | `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 26 ms | OK |
| **SG** | `www.smu.edu.sg` | 新加坡管理大学 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 267 ms | OK |
| **TW** | `www.msi.com` | 微星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 32 ms | OK |
| **TW** | `www.gigabyte.com` | 技嘉国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 24 ms | OK |
| **TW** | `www.evaair.com` | 台湾长荣航空 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 47 ms | OK |
| **TW** | `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 333 ms | OK |
| **KR** | `www.naver.com` | 韩国 Naver 门户 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 68 ms | OK |
| **KR** | `www.samsung.com` | 三星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 17 ms | OK |
| **KR** | `www.koreanair.com` | 大韩航空官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 11 ms | OK |
| **KR** | `www.coupang.com` | 韩国 Coupang 电商 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 31 ms | OK |
| **EU** | `www.bosch.com` | 德国博世官网 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 6 ms | OK |
| **EU** | `www.adidas.com` | 德国阿迪达斯官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 11 ms | OK |
| **EU** | `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 254 ms | OK |
| **EU** | `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 229 ms | OK |
| **GB** | `www.virginatlantic.com` | 英国维珍航空 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 31 ms | OK |
| **GB** | `www.marksandspencer.com` | 英国玛莎百货 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 115 ms | OK |
| **GB** | `www.unilever.com` | 英国联合利华 | **PASS** | TLSv1.3 | h2 | 200 | OtherCDN | 12 ms | OK |
| **GB** | `www.arm.com` | 英国 ARM 官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 11 ms | OK |
| **GB** | `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 29 ms | OK |
