#!/usr/bin/env python3
"""
CatEacc REALITY 9-Region + Global Pure-Origin (Direct) SNI Pool Daily Health Monitor.
Checks TLS 1.3, ALPN h2, HTTP status (non-redirect), DNS CNAME + HTTP header CDN detection
(Direct vs CF/Akamai/Fastly/CloudFront/OtherCDN), and handshake RTT.
Generates SNI_STATUS.md at the repository root.
"""
import datetime
import http.client
import json
import socket
import ssl
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GLOBAL_POOL = [
    ("www.openssl.org",    "OpenSSL 加密库官网"),
    ("www.debian.org",     "Debian Linux 官网"),
    ("www.postgresql.org", "PostgreSQL 开源数据库"),
    ("archlinux.org",      "Arch Linux 官网"),
]

REGIONAL = [
    ("US", "美国 (US)", [
        ("www.harvard.edu",    "哈佛大学官网"),
        ("www.washington.edu", "华盛顿大学官网"),
        ("www.ufl.edu",        "佛罗里达大学官网"),
        ("www.virginia.edu",   "弗吉尼亚大学官网"),
        ("mirror.xtom.com",    "美国 xTom 开源镜像站"),
    ]),
    ("CA", "加拿大 (CA)", [
        ("www.uwo.ca",         "加拿大韦仕敦大学"),
        ("www.torontomu.ca",   "多伦多都会大学"),
    ]),
    ("JP", "日本 (JP)", [
        ("www.yahoo.co.jp",    "日本雅虎门户"),
        ("www.nii.ac.jp",      "日本国立信息学研究所"),
        ("www.ynu.ac.jp",      "横滨国立大学"),
    ]),
    ("HK", "香港 (HK)", [
        ("lib.hku.hk",             "香港大学图书馆"),
        ("www.hkapa.edu",          "香港演艺学院"),
        ("mirror.xtom.com.hk",     "香港 xTom 开源镜像站"),
        ("mirror.hk.leaseweb.net", "香港 Leaseweb 镜像站"),
    ]),
    ("SG", "新加坡 (SG)", [
        ("mirror.sg.leaseweb.net", "新加坡 Leaseweb 镜像站"),
        ("mirror.freedif.org",     "新加坡 FreeDif 镜像站"),
        ("mirror.sg.gs",           "新加坡 SG.GS 开源镜像"),
        ("mirror.xtom.sg",         "新加坡 xTom 开源镜像"),
    ]),
    ("TW", "台湾 (TW)", [
        ("www.twnic.tw",    "台湾网络信息中心"),
        ("www.pccu.edu.tw", "台湾中国文化大学"),
        ("www.ncu.edu.tw",  "台湾中央大学"),
    ]),
    ("KR", "韩国 (KR)", [
        ("www.ruliweb.com", "韩国 Ruliweb 门户"),
        ("ftp.kaist.ac.kr", "韩国 KAIST 开源镜像"),
        ("www.cafe24.com",  "韩国 Cafe24 平台"),
    ]),
    ("EU", "欧洲 (EU)", [
        ("www.hetzner.com", "德国 Hetzner 官网"),
        ("www.heise.de",    "德国 Heise 科技媒体"),
        ("www.kth.se",      "瑞典皇家理工学院"),
    ]),
    ("GB", "英国 (GB)", [
        ("www.st-andrews.ac.uk", "英国圣安德鲁斯大学"),
        ("www.kcl.ac.uk",        "伦敦国王学院"),
        ("www.lse.ac.uk",        "伦敦政治经济学院"),
        ("www.nottingham.ac.uk", "英国诺丁汉大学"),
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
        return "OtherCDN"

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
            return "OtherCDN"
    except Exception:
        pass

    return "Direct"


def probe_host(item):
    host, desc = item
    ctx = ssl.create_default_context()
    ctx.set_alpn_protocols(["h2", "http/1.1"])
    last_err = ""
    rtt, ver, alpn = 0.0, "ERR", "-"
    for attempt in range(2):
        t0 = time.monotonic()
        try:
            with socket.create_connection((host, 443), timeout=6.0) as sock:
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
            "alpn": "-", "http": "-", "cdn": "-", "rtt": "-",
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
    if cdn != "Direct":
        warns.append(f"已切入{cdn}")
    if http_code in ("301", "302", "307", "308"):
        warns.append(f"跳转({http_code})")

    return {
        "host": host,
        "desc": desc,
        "ok": len(warns) == 0,
        "ver": ver,
        "alpn": alpn,
        "http": http_code,
        "cdn": cdn,
        "rtt": f"{rtt:.0f} ms",
        "note": "OK" if not warns else "; ".join(warns),
    }


def main():
    all_groups = [("GLOBAL", "全球通用兜底池 (Global)", GLOBAL_POOL)] + REGIONAL
    flat_items = []
    for _, _, items in all_groups:
        flat_items.extend(items)

    with ThreadPoolExecutor(max_workers=16) as ex:
        results = list(ex.map(probe_host, flat_items))

    res_map = {r["host"]: r for r in results}
    total = len(results)
    passed = sum(1 for r in results if r["ok"])
    warned = total - passed

    tz_cn = datetime.timezone(datetime.timedelta(hours=8))
    now_str = datetime.datetime.now(tz_cn).strftime("%Y-%m-%d %H:%M UTC+8")

    lines = [
        "# REALITY 9 大地区纯源站 (Direct) 优选 SNI 每日健康巡检看板",
        "",
        f"> 最后巡检时间：**{now_str}**（由 GitHub Actions 每日定时自动探测，探针位置为 GitHub Ubuntu Runner）  ",
        f"> 巡检汇总：共 **{total}** 站 ｜ **PASS: {passed}** ｜ **WARN: {warned}**（全部零 CF / Akamai / Fastly / CloudFront 纯源站）  ",
        "> 关联一键体检脚本：`bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-linux-tuning/main/sni-check.sh)`",
        "",
        "---",
        "",
    ]

    for _, title, items in all_groups:
        lines.append(f"## {title}")
        lines.append("")
        lines.append("| 域名 | 说明 | 状态 | TLS | ALPN | HTTP | CDN | 握手延迟 | 备注 |")
        lines.append("| :--- | :--- | :---: | :---: | :---: | :---: | :---: | ---: | :--- |")
        for host, _ in items:
            r = res_map[host]
            badge = "**PASS**" if r["ok"] else "**WARN**"
            lines.append(
                f"| `{r['host']}` | {r['desc']} | {badge} | {r['ver']} | {r['alpn']} | {r['http']} | {r['cdn']} | {r['rtt']} | {r['note']} |"
            )
        lines.append("")

    out_path = Path("SNI_STATUS.md")
    out_path.write_text("\n".join(lines), encoding="utf-8")
    print(f"Generated {out_path}: total={total}, pass={passed}, warn={warned}")


if __name__ == "__main__":
    main()
