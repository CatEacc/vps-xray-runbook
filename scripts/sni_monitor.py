#!/usr/bin/env python3
"""
CatEacc REALITY 9-Region + Global Pure-Origin (Direct) SNI Pool Daily Health Monitor.
Checks TLS 1.3, ALPN h2, HTTP status (non-redirect), DNS CNAME + HTTP header CDN detection
(Direct vs CF/Akamai/Fastly/CloudFront/OtherCDN), and handshake RTT.
Generates SNI_STATUS.md at the repository root.
"""
import datetime
import html
import http.client
import json
import socket
import ssl
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GLOBAL_POOL = [
    ("www.kernel.org",     "Linux 内核官网"),
    ("addons.mozilla.org", "Firefox 扩展商店"),
    ("www.python.org",     "Python 官网"),
    ("www.openssl.org",    "OpenSSL 加密库官网"),
    ("www.debian.org",     "Debian Linux 官网"),
]

REGIONAL = [
    ("US", "美国 (US)", [
        ("www.ebay.com",    "eBay 国际电商"),
        ("www.airbnb.com",  "Airbnb 爱彼迎"),
        ("www.ups.com",     "UPS 国际物流"),
        ("www.amd.com",     "AMD 芯片官网"),
        ("www.harvard.edu", "哈佛大学官网"),
    ]),
    ("CA", "加拿大 (CA)", [
        ("www.utoronto.ca",   "多伦多大学官网"),
        ("www.aircanada.com", "加拿大航空官网"),
        ("www.uwo.ca",        "加拿大韦仕敦大学"),
    ]),
    ("JP", "日本 (JP)", [
        ("www.sony.jp",        "索尼日本官网"),
        ("www.nintendo.co.jp", "任天堂日本官网"),
        ("www.uniqlo.com",     "优衣库官网"),
        ("www.asics.com",      "亚瑟士官网"),
        ("www.rakuten.co.jp",  "日本乐天官网"),
    ]),
    ("HK", "香港 (HK)", [
        ("www.mandarinoriental.com", "香港文华东方酒店"),
        ("www.k11musea.com",         "香港 K11 MUSEA"),
        ("www.pacificplace.com.hk",  "香港太古广场"),
        ("www.cathaypacific.com",    "国泰航空官网"),
        ("www.cityu.edu.hk",         "香港城市大学"),
    ]),
    ("SG", "新加坡 (SG)", [
        ("www.singaporeair.com",   "新加坡航空官网"),
        ("www.marinabaysands.com", "新加坡滨海湾金沙"),
        ("www.visitsingapore.com", "新加坡旅游局"),
        ("www.capitaland.com",     "凯德集团官网"),
        ("www.nus.edu.sg",         "新加坡国立大学"),
    ]),
    ("TW", "台湾 (TW)", [
        ("www.msi.com",      "微星国际官网"),
        ("www.gigabyte.com", "技嘉国际官网"),
        ("www.evaair.com",   "台湾长荣航空"),
        ("www.acer.com",     "宏碁国际官网"),
        ("www.benq.com",     "明基国际官网"),
    ]),
    ("KR", "韩国 (KR)", [
        ("www.naver.com",     "韩国 Naver 门户"),
        ("www.samsung.com",   "三星国际官网"),
        ("www.koreanair.com", "大韩航空官网"),
        ("www.coupang.com",   "韩国 Coupang 电商"),
        ("www.lg.com",        "LG 国际官网"),
    ]),
    ("EU", "欧洲 (EU)", [
        ("www.bosch.com",         "德国博世官网"),
        ("www.adidas.com",        "德国阿迪达斯官网"),
        ("www.bmw.com",           "宝马国际官网"),
        ("www.mercedes-benz.com", "梅赛德斯奔驰官网"),
        ("www.sap.com",           "德国 SAP 官网"),
    ]),
    ("GB", "英国 (GB)", [
        ("www.virginatlantic.com",  "英国维珍航空"),
        ("www.marksandspencer.com", "英国玛莎百货"),
        ("www.unilever.com",        "英国联合利华"),
        ("www.arm.com",             "英国 ARM 官网"),
        ("www.cam.ac.uk",           "剑桥大学官网"),
    ]),
]


def detect_cdn(host: str, hdrs: dict) -> str:
    srv = hdrs.get("server", "").lower()
    via = hdrs.get("via", "").lower()
    served = hdrs.get("x-served-by", "").lower()

    if "cf-ray" in hdrs or "cf-cache-status" in hdrs or "cloudflare" in srv:
        return "CF"
    if "x-akamai-transformed" in hdrs or "akamai-grn" in hdrs or "akamai" in srv:
        return "Akamai"
    if "x-fastly-request-id" in hdrs or "fastly-restarts" in hdrs or "fastly" in srv or "cache-" in served:
        return "Fastly"
    if "x-amz-cf-id" in hdrs or "x-amz-cf-pop" in hdrs or "cloudfront" in via or "cloudfront" in srv:
        return "CloudFront"
    if any(k in hdrs for k in ("x-iinfo", "x-sucuri-id", "x-azure-ref", "x-vercel-id", "x-nf-request-id", "x-pantheon-styx-hostname")):
        return "EntCDN"

    try:
        req = urllib.request.Request(
            f"https://dns.google/resolve?name={host}&type=A",
            headers={"User-Agent": "CatEacc-SNI-Monitor/2.0"},
        )
        doh = json.loads(urllib.request.urlopen(req, timeout=3.0).read().decode("utf-8", errors="ignore"))
        cnames = " ".join(a.get("data", "").lower() for a in doh.get("Answer", []) if a.get("type") == 5)
        if "cloudflare" in cnames:
            return "CF"
        if any(k in cnames for k in ("akamai", "edgekey", "edgesuite", "akamaiedge", "akadns")):
            return "Akamai"
        if "fastly" in cnames:
            return "Fastly"
        if "cloudfront" in cnames:
            return "CloudFront"
        if any(k in cnames for k in ("incapdns", "imperva", "edgecast", "azureedge", "azurefd", "pantheonsite", "stackpath", "cdn77", "bunnycdn", "sucuri", "adobeaemcloud")):
            return "EntCDN"
    except Exception:
        pass

    return "Direct"


def probe_host(item):
    host, desc = item
    ctx = ssl.create_default_context()
    ctx.set_alpn_protocols(["h2", "http/1.1"])
    last_err = ""
    rtt, ver, alpn = 0.0, "ERR", "-"
    try:
        resolved_ip = socket.gethostbyname(host)
    except Exception as e:
        return {
            "host": host, "desc": desc, "ok": False, "ver": "ERR",
            "alpn": "-", "http": "-", "cdn": "-", "rtt": "-", "rtt_ms": 999999.0,
            "note": f"DNS失败({str(e)[:40]})",
        }
    for attempt in range(2):
        t0 = time.monotonic()
        try:
            with socket.create_connection((resolved_ip, 443), timeout=6.0) as sock:
                with ctx.wrap_socket(sock, server_hostname=host) as ss:
                    rtt = (time.monotonic() - t0) * 1000
                    ver = ss.version() or "N/A"
                    alpn = ss.selected_alpn_protocol() or "none"
                    last_err = ""
                    break
        except Exception as e:
            last_err = str(e)[:60]
            if attempt == 0:
                time.sleep(0.5)
    if last_err:
        return {
            "host": host, "desc": desc, "ok": False, "ver": "ERR",
            "alpn": "-", "http": "-", "cdn": "-", "rtt": "-", "rtt_ms": 999999.0,
            "note": last_err,
        }

    http_code = "-"
    hdrs = {}
    try:
        conn = http.client.HTTPSConnection(host, timeout=4.0)
        conn.request("HEAD", "/", headers={"User-Agent": "Mozilla/5.0"})
        resp = conn.getresponse()
        http_code = str(resp.status)
        hdrs = {k.lower(): v for k, v in resp.getheaders()}
        conn.close()
    except Exception:
        pass

    cdn = detect_cdn(host, hdrs)

    warns = []
    if ver != "TLSv1.3":
        warns.append(f"非TLS1.3({ver})")
    if alpn != "h2":
        warns.append(f"非h2({alpn})")
    if cdn in ("CF", "CloudFront"):
        warns.append(f"已切入{cdn}")
    if http_code in ("301", "302", "307", "308"):
        loc = hdrs.get("location", "").strip()
        if loc.startswith("http://") or loc.startswith("https://"):
            loc_host = loc.split("://", 1)[1].split("/", 1)[0].split(":", 1)[0].lower()
            if loc_host and loc_host != host.lower():
                warns.append(f"跨域跳转({http_code}->{loc_host})")

    if warns:
        note = "; ".join(warns)
    elif http_code in ("301", "302", "307", "308"):
        note = "同域跳多语言路径，握手正常"
    elif http_code == "403":
        note = "WAF 拦爬虫探测，握手正常"
    elif cdn == "Direct":
        note = "纯源站直连，极稳"
    elif cdn == "Akamai":
        note = "企业级 CDN（无免费版）"
    elif cdn == "Fastly":
        note = "商业 CDN（低延迟边缘）"
    elif cdn == "EntCDN":
        note = "企业级 WAF/CDN（无免费版）"
    else:
        note = "正常可用"

    return {
        "host": host,
        "desc": desc,
        "ok": len(warns) == 0,
        "ver": ver,
        "alpn": alpn,
        "http": http_code,
        "cdn": cdn,
        "rtt": f"{rtt:.0f} ms",
        "rtt_ms": rtt,
        "note": note,
    }


def main():
    all_groups = [("GLOBAL", "全球通用兜底池 (Global)", GLOBAL_POOL)] + REGIONAL
    flat_items = []
    for _, _, items in all_groups:
        flat_items.extend(items)

    with ThreadPoolExecutor(max_workers=4) as ex:
        results = list(ex.map(probe_host, flat_items))

    res_map = {r["host"]: r for r in results}
    total = len(results)
    passed = sum(1 for r in results if r["ok"])
    warned = total - passed

    tz_cn = datetime.timezone(datetime.timedelta(hours=8))
    now_str = datetime.datetime.now(tz_cn).strftime("%Y-%m-%d %H:%M UTC+8")

    lines = [
        "# REALITY 9 大地区优选非 CF SNI 每日健康巡检看板",
        "",
        f"> 最后巡检时间：**{now_str}**（GitHub Ubuntu US Runner 定时探测，仅计纯 TCP + TLS 1.3 握手耗时，不含冷启动 DNS；各地区内每日按延迟由低到高自动排序）  ",
        f"> 巡检汇总：共 **{total}** 站 ｜ **PASS: {passed}** ｜ **WARN: {warned}**（严禁 Cloudflare / CloudFront，精选低延迟一线大厂与名校，CDN 列透明标注）  ",
        "> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`",
        "",
        "<table>",
        "  <thead>",
        "    <tr>",
        '      <th align="left">域名</th>',
        '      <th align="left">说明</th>',
        '      <th align="center">状态</th>',
        '      <th align="center">TLS</th>',
        '      <th align="center">ALPN</th>',
        '      <th align="center">HTTP</th>',
        '      <th align="center">CDN</th>',
        '      <th align="right">握手延迟</th>',
        '      <th align="left">白话说明</th>',
        "    </tr>",
        "  </thead>",
        "  <tbody>",
    ]

    for _, reg_title, items in all_groups:
        sorted_items = sorted(
            items,
            key=lambda it: (0 if res_map[it[0]]["ok"] else 1, res_map[it[0]]["rtt_ms"]),
        )
        lines.append(
            f'    <tr><th colspan="9" align="left">{html.escape(reg_title)} · {len(sorted_items)} 站</th></tr>'
        )
        for host, _ in sorted_items:
            r = res_map[host]
            badge = "PASS" if r["ok"] else "WARN"
            lines.append(
                "    <tr>"
                f"<td><code>{html.escape(r['host'])}</code></td>"
                f"<td>{html.escape(r['desc'])}</td>"
                f'<td align="center"><strong>{badge}</strong></td>'
                f'<td align="center">{html.escape(r["ver"])}</td>'
                f'<td align="center">{html.escape(r["alpn"])}</td>'
                f'<td align="center">{html.escape(r["http"])}</td>'
                f'<td align="center">{html.escape(r["cdn"])}</td>'
                f'<td align="right">{html.escape(r["rtt"])}</td>'
                f"<td>{html.escape(r['note'])}</td>"
                "</tr>"
            )

    lines.extend([
        "  </tbody>",
        "</table>",
        "",
        "### 字段说明（小白速查）",
        "- **CDN 列**：`Direct` = 纯源站直连；`Akamai` / `Fastly` / `EntCDN`（Imperva、Azure 等）= 纯付费企业级 CDN，散户买不起账号，不会像免费 Cloudflare / CloudFront 那样被全网扫去零成本偷跑流量。",
        "- **HTTP 301 / 302 / 307 / 308（跳转状态码怎么看）**：这 4 个数字全是网站的“指路牌”（301 / 308 为永久跳转，302 / 307 为临时跳转），**数字本身没有好坏之分，关键看它把你跳去哪儿了**：",
        "  - **正常（标 `PASS`，放心用）**：**同域名下**进多语言/子目录（如 `www.amd.com/` -> `www.amd.com/en.html`、`www.uniqlo.com/` -> `www.uniqlo.com/us/en/`）。域名、IP、TLS 1.3 证书一字没变，全世界正常用户打开这些大厂官网都会触发同域跳转，不影响 REALITY 伪装。",
        "  - **有问题（标 `WARN`，自动剔除）**：**跳去别的域名（跨域跳转）**（如 `www.ust.hk` -> `hkust.edu.hk`、`www.toyota.co.jp` -> `global.toyota`），或跳往套了 CF / 被墙站点。正常浏览器会立刻切去新域名，一直死磕旧域名特征反常且容易失效。",
        "- **HTTP 403**：大厂 WAF 仅拦截了脚本精简 `HEAD` 爬虫请求头，正常浏览器访问与 REALITY TLS 1.3 握手完全不受影响。",
        "",
    ])

    out_path = Path("SNI_STATUS.md")
    out_path.write_text("\n".join(lines), encoding="utf-8")
    print(f"Generated {out_path}: total={total}, pass={passed}, warn={warned}")


if __name__ == "__main__":
    main()
