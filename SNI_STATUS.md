# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板

> 最后巡检时间：**2026-12-16 12:00 UTC+8**（GitHub Ubuntu US Runner 定时探测，仅计纯 TCP + TLS 1.3 握手耗时，不含冷启动 DNS；各地区内每日按延迟由低到高自动排序）  
> 巡检汇总：共 **48** 站 ｜ **PASS: 48** ｜ **WARN: 0**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  
> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`

<table>
  <thead>
    <tr>
      <th align="left">域名</th>
      <th align="left">说明</th>
      <th align="center">状态</th>
      <th align="center">TLS</th>
      <th align="center">ALPN</th>
      <th align="center">HTTP</th>
      <th align="center">CDN</th>
      <th align="right">握手延迟</th>
      <th align="left">白话说明</th>
    </tr>
  </thead>
  <tbody>
    <tr><th colspan="9" align="left">全球通用兜底池 (Global) · 5 站</th></tr>
    <tr><td><code>www.kernel.org</code></td><td>Linux 内核官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Fastly</td><td align="right">22 ms</td><td>商业 CDN（低延迟边缘）</td></tr>
    <tr><td><code>www.python.org</code></td><td>Python 官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Fastly</td><td align="right">33 ms</td><td>商业 CDN（低延迟边缘）</td></tr>
    <tr><td><code>www.openssl.org</code></td><td>OpenSSL 加密库官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Direct</td><td align="right">35 ms</td><td>纯源站直连，极稳</td></tr>
    <tr><td><code>addons.mozilla.org</code></td><td>Firefox 扩展商店</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Fastly</td><td align="right">37 ms</td><td>商业 CDN（低延迟边缘）</td></tr>
    <tr><td><code>www.debian.org</code></td><td>Debian Linux 官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Direct</td><td align="right">114 ms</td><td>纯源站直连，极稳</td></tr>
    <tr><th colspan="9" align="left">美国 (US) · 5 站</th></tr>
    <tr><td><code>www.harvard.edu</code></td><td>哈佛大学官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Direct</td><td align="right">23 ms</td><td>纯源站直连，极稳</td></tr>
    <tr><td><code>www.ups.com</code></td><td>UPS 国际物流</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">30 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.amd.com</code></td><td>AMD 芯片官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">50 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.airbnb.com</code></td><td>Airbnb 爱彼迎</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">61 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.ebay.com</code></td><td>eBay 国际电商</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">108 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><th colspan="9" align="left">加拿大 (CA) · 3 站</th></tr>
    <tr><td><code>www.aircanada.com</code></td><td>加拿大航空官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">14 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.utoronto.ca</code></td><td>多伦多大学官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Fastly</td><td align="right">27 ms</td><td>商业 CDN（低延迟边缘）</td></tr>
    <tr><td><code>www.uwo.ca</code></td><td>加拿大韦仕敦大学</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Direct</td><td align="right">64 ms</td><td>纯源站直连，极稳</td></tr>
    <tr><th colspan="9" align="left">日本 (JP) · 5 站</th></tr>
    <tr><td><code>www.uniqlo.com</code></td><td>优衣库官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">19 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.sony.jp</code></td><td>索尼日本官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">23 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.nintendo.co.jp</code></td><td>任天堂日本官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">57 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.asics.com</code></td><td>亚瑟士官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">61 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.rakuten.co.jp</code></td><td>日本乐天官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">-</td><td align="center">Akamai</td><td align="right">172 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><th colspan="9" align="left">香港 (HK) · 5 站</th></tr>
    <tr><td><code>www.pacificplace.com.hk</code></td><td>香港太古广场</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">EntCDN</td><td align="right">26 ms</td><td>企业级 WAF/CDN（无免费版）</td></tr>
    <tr><td><code>www.cathaypacific.com</code></td><td>国泰航空官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">28 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.k11musea.com</code></td><td>香港 K11 MUSEA</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">EntCDN</td><td align="right">28 ms</td><td>企业级 WAF/CDN（无免费版）</td></tr>
    <tr><td><code>www.cityu.edu.hk</code></td><td>香港城市大学</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">EntCDN</td><td align="right">29 ms</td><td>企业级 WAF/CDN（无免费版）</td></tr>
    <tr><td><code>www.mandarinoriental.com</code></td><td>香港文华东方酒店</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">76 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><th colspan="9" align="left">新加坡 (SG) · 5 站</th></tr>
    <tr><td><code>www.singaporeair.com</code></td><td>新加坡航空官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">13 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.capitaland.com</code></td><td>凯德集团官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">EntCDN</td><td align="right">26 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.visitsingapore.com</code></td><td>新加坡旅游局</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Fastly</td><td align="right">29 ms</td><td>商业 CDN（低延迟边缘）</td></tr>
    <tr><td><code>www.nus.edu.sg</code></td><td>新加坡国立大学</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">EntCDN</td><td align="right">29 ms</td><td>企业级 WAF/CDN（无免费版）</td></tr>
    <tr><td><code>www.marinabaysands.com</code></td><td>新加坡滨海湾金沙</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">-</td><td align="center">Akamai</td><td align="right">38 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><th colspan="9" align="left">台湾 (TW) · 5 站</th></tr>
    <tr><td><code>www.benq.com</code></td><td>明基国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">302</td><td align="center">EntCDN</td><td align="right">7 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.gigabyte.com</code></td><td>技嘉国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">28 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.acer.com</code></td><td>宏碁国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">-</td><td align="center">Akamai</td><td align="right">50 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.msi.com</code></td><td>微星国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">54 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.evaair.com</code></td><td>台湾长荣航空</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">59 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><th colspan="9" align="left">韩国 (KR) · 5 站</th></tr>
    <tr><td><code>www.samsung.com</code></td><td>三星国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">12 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.koreanair.com</code></td><td>大韩航空官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">13 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.naver.com</code></td><td>韩国 Naver 门户</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">44 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.lg.com</code></td><td>LG 国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">301</td><td align="center">Akamai</td><td align="right">47 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><td><code>www.coupang.com</code></td><td>韩国 Coupang 电商</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">164 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><th colspan="9" align="left">欧洲 (EU) · 5 站</th></tr>
    <tr><td><code>www.bosch.com</code></td><td>德国博世官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">EntCDN</td><td align="right">6 ms</td><td>企业级 WAF/CDN（无免费版）</td></tr>
    <tr><td><code>www.adidas.com</code></td><td>德国阿迪达斯官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">56 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.sap.com</code></td><td>德国 SAP 官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">403</td><td align="center">Akamai</td><td align="right">80 ms</td><td>WAF 拦爬虫探测，握手正常</td></tr>
    <tr><td><code>www.bmw.com</code></td><td>宝马国际官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">-</td><td align="center">Akamai</td><td align="right">121 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.mercedes-benz.com</code></td><td>梅赛德斯奔驰官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">302</td><td align="center">Akamai</td><td align="right">248 ms</td><td>同域跳多语言路径，握手正常</td></tr>
    <tr><th colspan="9" align="left">英国 (GB) · 5 站</th></tr>
    <tr><td><code>www.unilever.com</code></td><td>英国联合利华</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">EntCDN</td><td align="right">13 ms</td><td>企业级 WAF/CDN（无免费版）</td></tr>
    <tr><td><code>www.cam.ac.uk</code></td><td>剑桥大学官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Fastly</td><td align="right">29 ms</td><td>商业 CDN（低延迟边缘）</td></tr>
    <tr><td><code>www.virginatlantic.com</code></td><td>英国维珍航空</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">51 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.marksandspencer.com</code></td><td>英国玛莎百货</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">69 ms</td><td>企业级 CDN（无免费版）</td></tr>
    <tr><td><code>www.arm.com</code></td><td>英国 ARM 官网</td><td align="center"><strong>PASS</strong></td><td align="center">TLSv1.3</td><td align="center">h2</td><td align="center">200</td><td align="center">Akamai</td><td align="right">86 ms</td><td>企业级 CDN（无免费版）</td></tr>
  </tbody>
</table>

### 字段说明（小白速查）
- **CDN 列**：`Direct` = 纯源站直连；`Akamai` / `Fastly` / `EntCDN`（Imperva、Azure 等）= 纯付费企业级 CDN，散户买不起账号，不会像免费 Cloudflare / CloudFront 那样被全网扫去零成本偷跑流量。
- **HTTP 301 / 302 / 307 / 308（跳转状态码怎么看）**：这 4 个数字全是网站的“指路牌”（301 / 308 为永久跳转，302 / 307 为临时跳转），**数字本身没有好坏之分，关键看它把你跳去哪儿了**：
  - **正常（标 `PASS`，放心用）**：**同域名下**进多语言/子目录（如 `www.amd.com/` -> `www.amd.com/en.html`、`www.uniqlo.com/` -> `www.uniqlo.com/us/en/`）。域名、IP、TLS 1.3 证书一字没变，全世界正常用户打开这些大厂官网都会触发同域跳转，不影响 REALITY 伪装。
  - **有问题（标 `WARN`，自动剔除）**：**跳去别的域名（跨域跳转）**（如 `www.ust.hk` -> `hkust.edu.hk`、`www.toyota.co.jp` -> `global.toyota`），或跳往套了 CF / 被墙站点。正常浏览器会立刻切去新域名，一直死磕旧域名特征反常且容易失效。
- **HTTP 403**：大厂 WAF 仅拦截了脚本精简 `HEAD` 爬虫请求头，正常浏览器访问与 REALITY TLS 1.3 握手完全不受影响。
