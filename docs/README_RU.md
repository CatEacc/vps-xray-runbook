<div align="center">

<a href="BEGINNER_GUIDE.md"><img src="cta_guide.svg" alt="vps-xray-runbook Banner" width="100%" /></a>

<br />

[![Release](https://img.shields.io/github/v/release/CatEacc/vps-xray-runbook?style=flat-square&color=10b981&label=Release)](https://github.com/CatEacc/vps-xray-runbook/releases)
[![Stars](https://img.shields.io/github/stars/CatEacc/vps-xray-runbook?style=flat-square&color=06b6d4&label=Stars)](https://github.com/CatEacc/vps-xray-runbook/stargazers)
[![Xray-core](https://img.shields.io/badge/Xray--core-v26.12.31-3b82f6?style=flat-square)](https://github.com/XTLS/Xray-core/releases)
[![3x-ui](https://img.shields.io/badge/3x--ui-v3.13.0-10b981?style=flat-square)](https://github.com/MHSanaei/3x-ui/releases)
[![CI Check](https://img.shields.io/github/actions/workflow/status/CatEacc/vps-xray-runbook/ci.yml?style=flat-square&label=CI)](https://github.com/CatEacc/vps-xray-runbook/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-f59e0b?style=flat-square)](../LICENSE)

<p>
  <a href="../README.md"><b>中文</b></a> ·
  <a href="README_EN.md"><b>English</b></a> ·
  <b>Русский</b> ·
  <a href="../skills/cateacc-xray/SKILL.md"><b>AI Agent Skill</b></a> ·
  <a href="../SNI_STATUS.md"><b>Монитор SNI (48 Non-CF)</b></a> ·
  <a href="https://cateacc.github.io/"><b>Портал</b></a>
</p>

<sub><b>Production-скрипты развертывания Xray-core v26 и 3x-ui в один клик</b> — включает <code>setup.sh</code> (веб-панель 3x-ui) и <code>pure.sh</code> (чистый JSON без панели, Debian/Ubuntu и Alpine OpenRC). Поддержка VLESS REALITY Vision, постквантового VLESS Encryption (<code>ML-KEM-768</code> / <code>X25519</code>), XHTTP + Cloudflare CDN, Hysteria 2 (<code>pinSHA256</code> + port hopping), мультипользовательской маршрутизации и автоблокировки исходящего TCP 25.</sub>

</div>

---

## Быстрый старт

Выполните от имени `root` на чистом VPS (Debian, Ubuntu или Alpine Linux):

### Вариант 1: С веб-панелью 3x-ui (`setup.sh`)
Удобно для управления множеством пользователей и лимитами трафика. Панель по умолчанию привязана строго к `127.0.0.1` (доступ только через SSH-туннель).

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)
```

### Вариант 2: Чистый Xray-core JSON без панели (`pure.sh`)
Минимальное потребление ОЗУ (~25 МБ), без БД и лишних сервисов, совместимо с **Debian / Ubuntu (`systemd`)** и **Alpine Linux (`OpenRC`)**, поддерживает нативный `VLESS Encryption` (`ML-KEM-768` / `X25519`).

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)
```

Неинтерактивное развертывание в одну строку (автовыбор SNI с минимальным пингом):

```bash
AUTO_YES=1 MODE=1 SUBMODE=2 PORT=443 bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/pure.sh)
```

### Вариант 3: Автоустановка через AI-агента (Claude Code / Codex / Cursor / Antigravity)
Не хотите настраивать SSH вручную? Установите встроенный [`skills/cateacc-xray/SKILL.md`](../skills/cateacc-xray/SKILL.md) одной командой или просто передайте ссылку на репозиторий вашему AI-агенту:

```bash
npx skills add CatEacc/vps-xray-runbook
```

---

## Сравнение `setup.sh` и `pure.sh`

| Параметр | `setup.sh` (панель 3x-ui) | `pure.sh` (чистый JSON) |
| :--- | :--- | :--- |
| **ОС** | Debian 11/12/13, Ubuntu 20.04/22.04/24.04 | Debian, Ubuntu, Alpine Linux (OpenRC) |
| **Стек** | Xray-core v26.12.31 + 3x-ui v3.13.0 | Только Xray-core v26.12.31 |
| **Протоколы** | VLESS REALITY Vision, XHTTP (TLS/CDN), Hysteria 2 (`pinSHA256`) | VLESS REALITY Vision, VLESS Encryption (`ML-KEM-768`), VLESS XHTTP (REALITY / CF CDN), Shadowsocks 2022 |
| **Мульти-юзер и релей** | 1-50 клиентов на одном порту; выборочный SOCKS5/HTTP релей | 1-50 клиентов на одном порту; точечная маршрутизация по пользователям |
| **Выбор SNI** | Проверенный пул из 48 низколатентных SNI без Cloudflare/CloudFront | Тот же пул из 48 Non-CF SNI + замер RTT с вашего VPS |
| **Экспорт** | `vless://`, `hysteria2://`, QR-коды, Clash/Mihomo YAML | `vless://`, `ss://`, QR-коды, Clash/Mihomo YAML, Loon |
| **Доступ к панели** | Заблокирован на `127.0.0.1` (только SSH-туннель) | Веб-панель отсутствует |

---

## Безопасность по умолчанию

1. **Двухуровневая блокировка исходящего TCP 25 (SMTP)**: `nftables` (`smtp-guard.service`) + правило маршрутизации Xray защищают VPS от блокировки за спам, оставляя открытыми `465` / `587` / `993`.
2. **Без `allowInsecure` (готово к Xray v26+)**: для самоподписанных сертификатов Hysteria 2 автоматически вычисляется и закрепляется отпечаток SHA-256 (`pinSHA256`).
3. **48 проверенных Non-CF SNI без Cloudflare/CloudFront**: пул проверяется ежедневно через GitHub Actions с автосортировкой по пингу — статус доступен в [SNI_STATUS.md](../SNI_STATUS.md).
4. **Адаптивный тюнинг ядра Linux**: BBR + FQ и буферы TCP подбираются под реальный объем ОЗУ (без OOM на VPS с 256-512 МБ, безопасно для LXC/Docker).
5. **100% открытый исходный код**: чистый Shell + Python, без скрытых бинарников и телеметрии; каждый PR проходит проверку `shellcheck` и `xray run -test` в CI.

---

## Экосистема CatEacc

| Репозиторий | Назначение |
| :--- | :--- |
| [CatEacc/vps-xray-runbook](https://github.com/CatEacc/vps-xray-runbook) | Развертывание Xray-core и 3x-ui (`setup.sh` и `pure.sh`) |
| [CatEacc/vps-singbox-runbook](https://github.com/CatEacc/vps-singbox-runbook) | Чистый sing-box v1.14+ без предупреждений об устаревании (~20 МБ ОЗУ) |
| [CatEacc/vps-linux-tuning](https://github.com/CatEacc/vps-linux-tuning) | Тюнинг ядра Linux (BBR + FQ), защита от OOM и проверка SNI |
| [CatEacc/vps-clash-runbook](https://github.com/CatEacc/vps-clash-runbook) | Настройка клиентов Clash / Mihomo / Shadowrocket / v2rayN и правила защиты от утечек |
| [CatEacc/vps-ip-check](https://github.com/CatEacc/vps-ip-check) | Аудит чистоты IP по нескольким базам и проверка утечек VPS |
