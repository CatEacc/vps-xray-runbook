# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-12 04:59 UTC+8**（GitHub Ubuntu US Runner 定时探测，仅计纯 TCP + TLS 1.3 握手耗时，不含冷启动 DNS；跨洲纯源站在对应本地 VPS 实测通常为 1–15 ms）  
> 巡检汇总：共 **41** 站 ｜ **PASS: 41** ｜ **WARN: 0**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

---

| 地区 | 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 白话说明 |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |
| **Global** | `www.kernel.org` | Linux 内核官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 6 ms | 商业 CDN（低延迟边缘） |
| **Global** | `addons.mozilla.org` | Firefox 扩展商店 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 5 ms | 商业 CDN（低延迟边缘） |
| **Global** | `www.openssl.org` | OpenSSL 加密库官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 9 ms | 纯源站直连，极稳 |
| **Global** | `www.debian.org` | Debian Linux 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 147 ms | 纯源站直连，极稳 |
| **Global** | `www.postgresql.org` | PostgreSQL 开源数据库 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 209 ms | 纯源站直连，极稳 |
| **US** | `www.ebay.com` | eBay 国际电商 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 9 ms | 企业级 CDN（无免费版） |
| **US** | `www.airbnb.com` | Airbnb 爱彼迎 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 24 ms | 企业级 CDN（无免费版） |
| **US** | `www.ups.com` | UPS 国际物流 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 7 ms | 企业级 CDN（无免费版） |
| **US** | `www.amd.com` | AMD 芯片官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 18 ms | 同域跳多语言路径，握手正常 |
| **US** | `www.harvard.edu` | 哈佛大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 7 ms | 纯源站直连，极稳 |
| **CA** | `www.utoronto.ca` | 多伦多大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 6 ms | 商业 CDN（低延迟边缘） |
| **CA** | `www.aircanada.com` | 加拿大航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 8 ms | 同域跳多语言路径，握手正常 |
| **CA** | `www.uwo.ca` | 加拿大韦仕敦大学 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 52 ms | 纯源站直连，极稳 |
| **JP** | `www.sony.jp` | 索尼日本官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 8 ms | 企业级 CDN（无免费版） |
| **JP** | `www.nintendo.co.jp` | 任天堂日本官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 18 ms | 同域跳多语言路径，握手正常 |
| **JP** | `www.yahoo.co.jp` | 日本雅虎门户 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 316 ms | 纯源站直连，极稳 |
| **HK** | `www.mandarinoriental.com` | 香港文华东方酒店 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 8 ms | 企业级 CDN（无免费版） |
| **HK** | `www.k11musea.com` | 香港 K11 MUSEA | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 6 ms | 企业级 WAF/CDN（无免费版） |
| **HK** | `www.pacificplace.com.hk` | 香港太古广场 | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 5 ms | 企业级 WAF/CDN（无免费版） |
| **HK** | `www.cathaypacific.com` | 国泰航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 8 ms | 同域跳多语言路径，握手正常 |
| **HK** | `www.cityu.edu.hk` | 香港城市大学 | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 5 ms | 企业级 WAF/CDN（无免费版） |
| **SG** | `www.singaporeair.com` | 新加坡航空官网 | **PASS** | TLSv1.3 | h2 | 301 | Akamai | 17 ms | 同域跳多语言路径，握手正常 |
| **SG** | `www.nus.edu.sg` | 新加坡国立大学 | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 6 ms | 企业级 WAF/CDN（无免费版） |
| **SG** | `www.smu.edu.sg` | 新加坡管理大学 | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 315 ms | 企业级 WAF/CDN（无免费版） |
| **TW** | `www.msi.com` | 微星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 36 ms | WAF 拦爬虫探测，握手正常 |
| **TW** | `www.gigabyte.com` | 技嘉国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 8 ms | WAF 拦爬虫探测，握手正常 |
| **TW** | `www.evaair.com` | 台湾长荣航空 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 7 ms | WAF 拦爬虫探测，握手正常 |
| **TW** | `www.twnic.tw` | 台湾网络信息中心 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 377 ms | 纯源站直连，极稳 |
| **KR** | `www.naver.com` | 韩国 Naver 门户 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 21 ms | 企业级 CDN（无免费版） |
| **KR** | `www.samsung.com` | 三星国际官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 9 ms | WAF 拦爬虫探测，握手正常 |
| **KR** | `www.koreanair.com` | 大韩航空官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 8 ms | WAF 拦爬虫探测，握手正常 |
| **KR** | `www.coupang.com` | 韩国 Coupang 电商 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 19 ms | WAF 拦爬虫探测，握手正常 |
| **EU** | `www.bosch.com` | 德国博世官网 | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 7 ms | 企业级 WAF/CDN（无免费版） |
| **EU** | `www.adidas.com` | 德国阿迪达斯官网 | **PASS** | TLSv1.3 | h2 | 403 | Akamai | 9 ms | WAF 拦爬虫探测，握手正常 |
| **EU** | `www.hetzner.com` | 德国 Hetzner 官网 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 192 ms | 纯源站直连，极稳 |
| **EU** | `www.heise.de` | 德国 Heise 科技媒体 | **PASS** | TLSv1.3 | h2 | 200 | Direct | 190 ms | 纯源站直连，极稳 |
| **GB** | `www.virginatlantic.com` | 英国维珍航空 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 9 ms | 企业级 CDN（无免费版） |
| **GB** | `www.marksandspencer.com` | 英国玛莎百货 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 7 ms | 企业级 CDN（无免费版） |
| **GB** | `www.unilever.com` | 英国联合利华 | **PASS** | TLSv1.3 | h2 | 200 | EntCDN | 31 ms | 企业级 WAF/CDN（无免费版） |
| **GB** | `www.arm.com` | 英国 ARM 官网 | **PASS** | TLSv1.3 | h2 | 200 | Akamai | 9 ms | 企业级 CDN（无免费版） |
| **GB** | `www.cam.ac.uk` | 剑桥大学官网 | **PASS** | TLSv1.3 | h2 | 200 | Fastly | 7 ms | 商业 CDN（低延迟边缘） |

### 字段说明（小白速查）
- **CDN 列**：`Direct` = 纯源站直连；`Akamai` / `Fastly` / `EntCDN`（Imperva、Azure 等）= 纯付费企业级 CDN，散户买不起账号，不会像免费 Cloudflare 那样被全网扫去零成本偷跑流量。
- **HTTP 301 / 302 / 307 / 308**：国际大厂首页自动跳转到同域名下的多语言路径（如 `/en.html`），域名与证书完全不变，不影响 REALITY 握手。
- **HTTP 403**：大厂 WAF 拦截了脚本精简 `HEAD` 爬虫请求头，正常浏览器访问与 REALITY TLS 1.3 握手完全不受影响。
