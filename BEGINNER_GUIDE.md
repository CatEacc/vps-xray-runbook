# 零基础纯小白 5 分钟 VPS 搭节点图文保姆教程（无需懂原理，照图点就行）

> **适合人群**：刚买完 VPS、完全不懂 Linux / 网络协议 / 面板配置的新手。  
> **配套脚本**：[`CatEacc/vps-xray-runbook`](https://github.com/CatEacc/vps-xray-runbook)（已自动集成 BBR + fq 加速、内存防 OOM 调优、默认封禁 TCP 25、防扫描加固、REALITY 自动优选 SNI，**不需要再去网上找任何其他 BBR 或 3x-ui 脚本叠加**）。

---

## 开始前：你手里只需要准备好 3 个东西

买完一台海外 VPS（系统推荐 **Debian 12** 或 **Ubuntu 22.04/24.04**）后，去商家后台或开通邮件里找到这 3 项抄下来：

| 信息 | 示例 | 说明 |
| :--- | :--- | :--- |
| **VPS 公网 IP** | `1.2.3.4` | 服务器的地址 |
| **SSH 端口** | `22` | 绝大多数商家默认是 `22`，如果邮件里写了其他数字就用邮件里的 |
| **root 密码** | `Abc123456!` | 服务器的管理员密码 |

---

## 第 0 步：在自己电脑连上 VPS（SSH 登录）

> **零基础强烈推荐（最不容易输错密码）**：直接下载图形化 SSH 工具 **Termius**（[termius.com](https://termius.com/)）或 **FinalShell**，点「新建主机 / SSH 连接」，把邮件里的 **IP、端口（默认 22）、用户名 `root`、密码** 填进输入框后点连接即可（能直接明文粘贴密码，完全不会踩黑框盲打的坑）。

**不想装软件（Windows / Mac 自带终端）**：
- **Windows**：按 `Win + X` -> 点 **「终端」** 或 **「Windows PowerShell」**（Mac 直接打开自带的 **「终端」**）。
- 输入下面这行自带防卡死保活的命令并回车（把 `1.2.3.4` 换成你的 VPS IP；如果端口不是 22，在 `root@` 前面加 `-p 你的端口`）：

```bash
ssh -o ConnectTimeout=15 -o ServerAliveInterval=15 -o GSSAPIAuthentication=no root@1.2.3.4
```

![第 0 步：Windows 终端连上 VPS 示意图](docs/images/guide_step1_ssh.png)

> **新手最常卡住的 3 个瞬间**：
> 1. 第一次连接会问 `Are you sure you want to continue connecting (yes/no)?`，完整输入 **`yes`** 回车。
> 2. 提示输入 `password:` 时，**屏幕完全不会显示 `*` 号，光标也不会动——这不是键盘坏了！** 从邮件里复制密码（注意别多复制空格），在黑框里**只点一次鼠标右键**粘贴后直接按回车（千万别以为没粘进去连点两次右键，连错多次会触发防爆破封掉你本地 IP）。看到 `root@xxx:~#` 就成功了。
> 3. 如果报 **`Connection timed out`**（超时连不上）：
>    - 先把电脑断开 Wi-Fi，改连 **手机 4G/5G 热点** 换个公网 IP 再试（排查是不是刚才密码输错触发了防爆破，或本地宽带连机房 22 端口抽风）；
>    - 去 [ping.pe](https://ping.pe) 测一下 `你的IP:22`，如果**海外全绿、国内全红**说明 IP 被墙了，本地开一下代理再连；
>    - **终极兜底**：直接登录主机商欢迎邮件里的控制面板（如 SolusVM），点 **「VNC / HTML5 Console」** 网页控制台直连服务器，那个不走 22 端口肯定能进。

---

## 第 1 步：粘贴 1 行一键命令，按 3 下键全自动建好节点

连上 VPS 看到 `root@xxx:~#` 后，复制下面整行命令粘贴进去，按回车：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/CatEacc/vps-xray-runbook/main/setup.sh)
```

脚本会自动检测你的系统并弹出菜单，**新手照着下面按 3 下键就行**：

> **重要选型提醒（先看自己的 VPS 线路再选方案）**：
> - **有中国大陆回国优化线路的机子**（如 CN2 GIA / 9929 / CMIN2 / 精品日新）：直接选模式 **`[1]` VLESS + REALITY**，直连延迟最低、跑满带宽。
> - **普通廉价机房（如 RackNerd 等没有回国优化的美西普通线路）**：晚高峰直连 REALITY 容易丢包卡顿，**这是机房本身回国线路问题，不是脚本或协议问题**——这类机器强烈建议直接选模式 **`[2]` Cloudflare CDN 优选**（自带企业级优选入口）或模式 **`[3]` Hysteria 2**。

1. 主菜单输入 **`1`** 回车（选 `VLESS + REALITY`，**无需买域名**；如果买的是 RN 等无回国优化廉价机或 IP 已墙，推荐直接选 `2`）。
2. 协议形态输入 **`2`** 回车（选 `VLESS + raw + REALITY + Vision`，小火箭 / v2rayN / Clash 全客户端通吃）。
3. 后面的「监听端口」「优选 SNI」「是否中转海外家宽」**全部直接按回车走默认**即可（脚本会自动按机房地区并发测速、做四重体检挑出最优伪装域名）。

![第 1 步：运行 setup.sh 按 3 下键示意图](docs/images/guide_step2_install.png)

> **Debian 12 实机运行 `setup.sh` 交互过程**：
>
> ![实机运行 setup.sh 交互选择截图](docs/images/real_shot1_interactive.png)

等待约 30 秒 ~ 1 分钟，脚本会自动装好底层 BBR 内核调优、Xray 与 3x-ui 面板。

---

## 第 2 步：扫码导入手机 / 电脑，直接起飞

跑完之后，屏幕上会清晰列出 **3 块核心信息**，对照下图看：

![第 2 步：安装完成后的 3 个必看区域](docs/images/guide_step3_output.png)

> **部署完成界面 & 终端二维码示例**：
>
> ![实机部署完成与 3x-ui SSH 隧道指引截图](docs/images/real_shot2_complete.png)
>
> ![实机终端打印可直接扫码的二维码截图](docs/images/real_shot3_qr.png)

- **区域 A（下载正版软件 + 导入节点直接上网）**：拿出手机或电脑装好对应客户端（**请只从下面官方地址下载，切勿百度搜索防下到盗版木马**），扫描二维码或复制 `vless://` / `hysteria2://` 链接导入：
  - **Windows（推荐 v2rayN）**：
    1. 下载：[v2rayN 官方 Releases](https://github.com/2dust/v2rayN/releases) -> 展开底部的 **Assets**，选 **`v2rayN-windows-64.zip`**（约 161 MB，自带运行环境；Mac M 系列芯片选 `v2rayN-macos-arm64.dmg`）下载并**完整解压** -> 双击 `v2rayN.exe`。
    2. 导入：复制终端里的 `vless://...` 链接 -> 点一下 v2rayN 窗口按 **`Ctrl + V`** -> 选中导入的节点按**回车**设为当前活动服务器。
    3. 开启上网：**最下面一栏把「系统代理」改为「自动配置系统代理」**（如果部分桌面软件/命令行也要走代理，可开启底部 **「启用 Tun」**）。

    ![v2rayN 官方下载版本红框指引](docs/images/guide_dl_v2rayn.png)

  - **Android 安卓（推荐 v2rayNG）**：
    1. 下载：[v2rayNG 官方 Releases](https://github.com/2dust/v2rayNG/releases) -> 展开 **Assets**，绝大多数安卓手机选 **`v2rayNG_x.x.x_arm64-v8a.apk`**（老机型装不上再选 `universal.apk`）。
    2. 导入并开启：复制链接 -> 点右上角 **`+`** -> 选「从剪贴板导入」（或直接扫码）-> 点一下新节点选中 -> **点右下角「V」按钮启动**。

    ![v2rayNG 官方下载版本红框指引](docs/images/guide_dl_v2rayng.png)
  - **iPhone / iPad（推荐 Shadowrocket 小火箭）**：
    1. 下载：App Store 登录**美区 / 外区 Apple ID** 购买正版 **Shadowrocket**（**务必更新到 App Store 最新版本**，老版本不兼容 Xray 新版后量子握手）。
    2. 导入并开启：点左上角扫码（或复制链接后打开小火箭自动提示添加）-> 选中节点 -> **打开顶部连接开关** -> 确认「全局路由」为 **「配置」**。
  - **macOS / Clash 用户**：可装 [Clash Verge Rev](https://github.com/clash-verge-rev/clash-verge-rev/releases)，配套模板见 [`CatEacc/vps-clash-runbook`](https://github.com/CatEacc/vps-clash-runbook)。
- **（强烈推荐）一键导入 AI & 跨境防漏分流规则**（免手敲，屏蔽 QUIC/STUN 防漏真 IP、锁死 AI 全家桶与海外社媒、国内直连不浪费流量）：
  - **v2rayN（Windows / Mac 电脑）**：进 `设置 -> 路由设置 -> 添加 -> 从订阅 Url 中导入规则`（域名解析策略选 `IPIfNonMatch`），直接粘贴下方链接：
    ```text
    https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/v2rayn_ai_antileak.json
    ```
  - **v2rayNG（Android 安卓）**：安卓版没有“从 URL 导入规则”按钮，请用手机浏览器打开上方链接 -> **全选复制**全部 JSON 内容 -> 打开 v2rayNG -> 左上角 `≡` -> `路由设置` -> 右上角 `⋮` -> 点 **「从剪贴板导入规则」**（域名解析策略选 `IPIfNonMatch`）。
  - **Shadowrocket（小火箭）**：进底部 `配置 -> 右上角 +` 粘贴下方链接下载 -> 点一下选中「使用配置」-> 返回首页确保「全局路由」选 **「配置」**：
    ```text
    https://raw.githubusercontent.com/CatEacc/vps-ip-check/main/rules/shadowrocket_ai_antileak.conf
    ```
- **区域 B（立刻保存密码）**：立刻把屏幕打印出来的 **3x-ui 面板初始账号和随机密码** 截图或记到备忘录（为保安全，脚本绝不把明文密码存进硬盘）。
- **区域 C（面板地址）**：如果以后想在网页后台看流量或给朋友加账号，看下面第 3 步。

---

## 第 3 步：如何安全打开 3x-ui 面板 & 给朋友加账号

为了防止你的 VPS 面板被全网扫描器爆破，脚本已经把 3x-ui 面板**锁死在 `127.0.0.1`（仅本机可访）**，不能直接在浏览器里输 `VPS_IP:端口` 打开。

正确打开方式非常简单，**左右两步并排操作**：

![第 3 步：安全打开 3x-ui 面板示意图](docs/images/guide_step4_tunnel.png)

1. **左边（本地电脑新开一个黑框终端）**：粘贴安装完成后给你的那行 `ssh -L ...` 命令，输入 VPS root 密码回车登录。**登录成功后，这个黑框窗口千万不要关闭，最小化放一边就行。**
2. **右边（电脑浏览器）**：打开脚本给你的 `https://127.0.0.1:端口/随机路径/`。
   - 浏览器如果提示 **「您的连接不是私密连接」**，这是本地自签证书的正常现象，点左下角 **「高级」 -> 「继续前往 127.0.0.1」**。
   - 输入你刚才保存的面板账号和密码即可登录。

### 面板里最常用的 3 个操作（避坑必看）

- **怎么给朋友多加一个账号（多设备/限制流量）？**
  - 进入左侧 **「入站列表（Inbounds）」** -> 点已经建好的入站展开（或在左侧 **「客户（Clients）」** 点 **「+ 添加客户」**），填个名字和流量上限即可。
  - **千万不要「复制整个入站」再随便改端口！** 同一个端口本来就可以挂几十个客户，共用原端口最稳妥。
- **怎么在同一个端口下，单独开一个走自己「住宅代理 IP」的节点？**
  - 同样**不要复制入站改端口**：先在原入站里点「添加客户」新建一个用户（如 `home-ip`）-> 左侧进 **「出站规则（Outbounds）」** 添加你的 `socks`/`http` 住宅代理（标签如 `my-home`）-> 左侧进 **「路由规则（Routing）」** 加一条「用户 `home-ip` -> 出站 `my-home`」保存重载即可，原节点和新住宅节点互不影响。
- **忘记 3x-ui 面板密码怎么办？**
  - 重新 SSH 连上 VPS，再跑一遍 `setup.sh` 选模式 **`[6]`（一键导出所有节点链接 & 面板访问命令）**，屏幕上会直接显示你的面板用户名，并给出一行可直接复制的一键重置密码命令。

---

## 第 4 步（选读）：IP 被墙 / 晚高峰卡顿 -> Cloudflare CDN 优选救砖

如果你的 VPS IP 不幸被墙了，或者直连晚高峰丢包严重，只需要花 10 块钱买一个托管在 Cloudflare 的域名，照着下面 **3 步** 就能救活并跑出企业级优选速度：

![第 4 步：Cloudflare CDN 优选救砖 3 步图解](docs/images/guide_step5_cf.png)

1. **Cloudflare DNS 解析**：进 Cloudflare 后台 -> 选中你的域名 -> 左侧点 **DNS** -> 添加 `A` 记录，名称填 `node`，IPv4 填你的 VPS IP，**代理状态必须点亮小黄云（Proxied）**。
2. **Cloudflare SSL/TLS 加密模式**：左侧点 **SSL/TLS -> 概述**，把加密模式选为 **`Full`（完全）**。
   - 千万不要选 `Flexible`（会 521/死循环），也不要选 `Full (Strict)`（自签证书必报 `526`）。
3. **VPS 跑脚本选模式 `[2]`**：
   - 运行 `setup.sh` -> 选 **`[2] Cloudflare CDN 优选`** -> 输入刚才解析的域名 `node.你的域名.com` -> 监听端口直接回车默认 **`2053`**。
   - 优选入口直接回车选 **`[1] www.visa.com.hk`**（经大陆三网实测可用的企业级入口），脚本跑完会直接打印**已经替你填好优选入口的最终二维码**，扫码即用。

> **Cloudflare 两条铁律**：
> 1. CF 免费版小黄云（HTTPS）只支持固定 6 个端口：**`443`、`2053`、`2083`、`2087`、`2096`、`8443`**，切勿改成其他端口。
> 2. 以后在客户端里手动更换其他优选 IP/域名时，**只能改「服务器地址（Address）」**，下面的 **SNI 和 Host（伪装域名）必须保持你自己的域名不动**，否则会出现“有延迟但打不开任何网页”。

---

## 第 5 步：小白高频报错 1 分钟对照表

| 遇到的问题 | 最可能原因 | 10 秒解决办法 |
| :--- | :--- | :--- |
| **SSH / FinalShell 连不上，报 `Connection timed out` 或 `Connection closed by ... port 22`** | IP 被墙 / 输错密码太多次触发 `fail2ban` 封了自己家里 IP（同一电脑终端和 FinalShell 会一起被拦）/ 梯子套娃 / 安全组没放行 | 先关掉电脑梯子或连**手机 4G/5G 热点**换个 IP 试连；连上（或进商家后台 VNC）后运行 `fail2ban-client unban --all` 即可一键解封家里 IP；若 `ping.pe` 海外绿国内红则挂代理连 |
| **直连 VLESS REALITY 晚高峰很卡、丢包严重** | 廉价普通机房（如 RackNerd）没有中国大陆回国优化线路，属于线路问题而非脚本问题 | 改用模式 **`[2]` Cloudflare CDN 优选**（自带实测企业级入口）或模式 **`[3]` Hysteria 2** |
| **小火箭能导入、延迟测试（Ping）也通，但内外网都打不开** | 延迟测试只是 TCPing 端口，不代表 REALITY 握手成功；老版小火箭/旧指纹不兼容 Xray v26.x 后量子握手，叠加全局路由选了「代理」或导入了坏配置 | 1）先把小火箭升级到 App Store 最新版；2）全局路由改选「配置」并切回 `default.conf` 或上面第 2 步的防漏配置；3）节点编辑里把指纹改为 `chrome`（新版 Chrome 140+）或 `safari` |
| **Clash / Mihomo 导入 REALITY 节点一直超时报 `REALITY authentication failed`** | Mihomo 默认关闭后量子握手，无法匹配 Xray v26.x + 后量子 SNI | 升级 Mihomo 内核到最新版，并在节点 `reality-opts:` 下添加 `support-x25519mlkem768: true` |
| **节点测速超时、完全连不上** | 云厂商安全组没放行 `443`（或你选的端口）/ 节点地址误填了 `localhost` | 检查 AWS/阿里云/甲骨文后台安全组放行对应 TCP 端口；检查客户端里服务器地址是不是 VPS 真实公网 IP |
| **测速有延迟，但所有网页都打不开** | CF 端口改成了非白名单端口 / CF SSL 模式没选 `Full` / 换优选时把 SNI 也改了 | 端口改回 `2053` 或 `443`；CF 后台 SSL 选 `Full`；客户端确认 SNI 和 Host 填的是你自己的域名 |
| **手机流量（4G/5G）能用，连家里移动宽带能搜谷歌但点不开结果** | 中国移动宽带 IPv6 丢包，或客户端分流规则没覆盖/DNS 污染 | 先把代理软件切 **「全局模式」** 测试；并在代理软件设置里 **关闭 IPv6**（或关闭路由器 IPv6） |
| **忘了节点链接或 3x-ui 面板地址/密码** | 关掉终端忘截图了 | SSH 连上 VPS 重跑 `setup.sh` 选模式 **`[6]`**（只读导出，零改动），一键找回所有链接和重置密码命令 |
| **跑完这个脚本还需要再装其他 BBR 脚本吗？** | 不需要！ | 脚本已内置原厂 BBR + fq 与分档内存调优，**千万不要叠跑第三方魔改内核/BBR 脚本**，容易覆盖参数导致断流 |

---

如果这份教程帮到了你，欢迎给项目点个 Star：[`CatEacc/vps-xray-runbook`](https://github.com/CatEacc/vps-xray-runbook)。
