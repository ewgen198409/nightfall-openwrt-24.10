# Nightfall for OpenWrt

[Русский](README.md) | **English** | [简体中文](README.zh-CN.md) | [FAQ](FAQ.en.md) | [Documentation](docs/README.md)

<p align="center">
  <img src="docs/media/nightfall-banner-light.svg" alt="Nightfall for OpenWrt — Your router. Reimagined." width="100%">
</p>

<p align="center"><strong>A modern LuCI theme and a monitoring hub for your home router</strong></p>

[**Build packages**](#building-packages) · [**Installation**](#installation) · [**Documentation**](docs/README.md) · [**Changelog**](CHANGELOG.md) · [**Report an issue**](https://github.com/Nikolai752/nightfall-openwrt/issues/new/choose)

<p align="center">
  <a href="#installation"><img alt="Install Nightfall" src="https://img.shields.io/badge/Install%20Nightfall-2563eb?style=for-the-badge&logo=github&logoColor=white"></a>
  <a href="#screenshots"><img alt="Screenshots" src="https://img.shields.io/badge/Screenshots-475569?style=for-the-badge&logo=openwrt&logoColor=white"></a>
  <a href="https://pay.cloudtips.ru/p/7e7fa6da"><img alt="Support the author — CloudTips" src="https://img.shields.io/badge/Support%20the%20author-b45309?style=for-the-badge"></a>
</p>

<p align="center">
  <a href="https://t.me/nightfall_openwrt"><img alt="Telegram · News" src="https://img.shields.io/badge/Telegram%20%C2%B7%20News-229ED9?style=for-the-badge&logo=telegram&logoColor=white"></a>
  <a href="https://t.me/nightfall_openwrt_community"><img alt="Community · Forum" src="https://img.shields.io/badge/Community%20%C2%B7%20Forum-6366f1?style=for-the-badge&logo=telegram&logoColor=white"></a>
</p>

<p align="center">Nightfall is free and open source. If you find it useful, you can support my work through CloudTips or leave a star on GitHub.<br><a href="#support-the-project">Support the project</a> · <a href="https://github.com/Nikolai752/nightfall-openwrt/stargazers">Star on GitHub</a></p>

[![Views](https://gitviews.com/repo/Nikolai752/nightfall-openwrt.svg?style=flat-square&label=views&label-color=%23555&color=%2310B981)](https://github.com/Nikolai752/nightfall-openwrt)
[![Stars](https://img.shields.io/github/stars/Nikolai752/nightfall-openwrt?style=flat-square&label=stars)](https://github.com/Nikolai752/nightfall-openwrt/stargazers)

[![OpenWrt 24.10](https://img.shields.io/badge/OpenWrt-24.10-00a3b5?style=flat-square&logo=openwrt)](https://openwrt.org)
[![OpenWrt 25.12](https://img.shields.io/badge/OpenWrt-25.12-00a3b5?style=flat-square&logo=openwrt)](https://openwrt.org)
[![Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-green?style=flat-square)](LICENSE)

A LuCI theme in the style of Windows 11 and Liquid Glass, plus a **Resource Monitor** page with history, charts, traffic accounting by device and by application, Telegram notifications and package-based updates. Supports **OpenWrt 24.10** (`.ipk` packages, `opkg`) and **OpenWrt 25.12** (`.apk` packages, `apk`): dependencies such as `coreutils-base64` are resolved by the package manager, while `curl` is needed for the Telegram bot and HTTP package downloads.

> **Interface languages.** The Nightfall theme, Overview and Resource Monitor are available in Russian, English and Simplified Chinese (`zh_Hans`). Choose the language in System → System → Language and Style; Auto honors the browser language, and Russian is registered even without the optional system Russian translation package. Standard LuCI pages use LuCI translations; free-form service messages, external logs and Telegram notification texts may retain their original language.

**Interface v1.33.7.** The Resource Monitor router log shows details on click and keeps keyboard focus across refreshes; all 30 presets use icon families matching their base style; Yandex Music, Kinopoisk and streaming traffic are classified separately, and release-note links are restricted to safe HTTPS hosts. DNS Observer (`1.0.0-r4`) no longer logs routine startup as `daemon.err`. [What changed](CHANGELOG.md).

**Interface v1.33.5.** English localization alongside Russian and Chinese. **Project Telegram** next to Personalization opens [news and releases](https://t.me/nightfall_openwrt) and [community and support](https://t.me/nightfall_openwrt_community); it is unrelated to the router's Telegram bot settings. **LuCI page search** works in the regular field, via the magnifier in the collapsed sidebar and in the phone top menu (`Ctrl+K` / `Cmd+K` or `/` outside input fields). Menus and dialogs follow the selected style. Wide tables scroll inside their cards.

**[Living seasons](docs/SEASONS.en.md).** Personalization → Appearance → Seasons: four seasonal landscapes of the same lake with wildlife and interactions. **[Snow Workshop](docs/WINTER-BLUE.en.md)** (Winter Blue v11): 85 characters, builder, deep snowdrift clearing and snowman building. [Showcase](docs/SHOWCASE.en.md) · [Feature reference](docs/FEATURES.en.md).

After updating, sign in to LuCI again and press `Ctrl+F5`.

[Monitoring and access changes in v1.31.0](docs/audit-v1.31.0.md#english)

## Nightfall at a glance

| Feature | What Nightfall offers |
| --- | --- |
| **🎨 Design** | Light and dark modes, live backgrounds, LuCI personalization. |
| **📊 Resource Monitor** | CPU, RAM, temperature, history and network health. |
| **🌐 Application traffic** | Per-device statistics, VPN / Direct, DNS Observer. Classification has limitations. |
| **🤖 Telegram** | Alerts, reports, router status and device management. |
| **📱 Mobile experience** | Responsive pages, quick actions and settings. |
| **🛠 Diagnostics** | Network checks, event log and internet access controls. |

Target platforms: OpenWrt 24.10 and 25.12 with LuCI, delivered as IPK/APK packages. Lite mode and external history storage are available. The UI supports Russian and Simplified Chinese; English UI localization is not yet complete.

[Device compatibility and test reports](docs/compatibility/README.md) · [Media kit and screenshots](docs/media/README.md) · [Contributing](CONTRIBUTING.md)

**Quick navigation:** [Features](#features) · [Installation](#installation) · [Updating](#updating) · [Configuration](#configuration) · [Compatibility](#requirements-and-compatibility) · [FAQ](FAQ.en.md)

## Screenshots

> **Demo screenshots.** The three large images at the top and the phone on the left of the bottom row were taken on a demo page with made-up data (devices, traffic and numbers are not real) to show how the theme looks. "Resource Monitor", "Overview" and the two phones on the right are from a real router.

### Themes and personalization

![Dark theme, "Aurora" background (demo screenshot)](docs/demo/desktop-dark.png)

![Light theme, "Mesh" background (demo screenshot)](docs/demo/desktop-light.png)

![Built-in Nord theme and the personalisation menu (demo screenshot)](docs/demo/desktop-nord.png)


### Resource Monitor and Overview

![Resource Monitor](docs/monitor.png)

![Overview](docs/overview.png)

### On mobile

<p align="center">
  <img src="docs/demo/mobile-dark.png" width="30%" alt="Phone, dark theme, Neon background (demo screenshot)">
  <img src="docs/mobile.png" width="30%" alt="Mobile: Resource Monitor">
  <img src="docs/mobile1.png" width="30%" alt="Mobile: Overview">
</p>

<p align="center"><sub>Left: demo screenshot; the two on the right are from a real router.</sub></p>

## Features

**Theme**
- Two styles: Windows 11 (Mica, cards) and Liquid Glass (translucent blurred cards).
- Light and dark modes, switching automatically by system setting or by schedule.
- 12 accent colors plus a custom color.
- **Ready-made themes** in one tap: Nord, Dracula, Tokyo Night, Gruvbox, Catppuccin, Rosé Pine, OLED, Terminal, Paper, plus Night, Aurora, Graphite and Sakura.
- **Live backgrounds:** Mica, dots, grid, stars, aurora, waves, Mesh, Particles, Neon, Sunset, Ocean, Snow, Rain, Time of day and Weather (the background follows the weather where you are; data comes from Open-Meteo or wttr.in straight from your browser, no key needed; a VPN on the device may be required in some countries). Animated "constellations".
- **Charts:** area, line, bars, steps; 10 palettes, line width, grid, load-based line colour (green, yellow, red), a running glint, smooth number counters. Memory and storage bars are coloured by level.
- Animations: smooth page changes, a pulsing "Online" dot, a ripple on buttons (all can be turned off in Personalisation).
- The Personalisation menu is split into tabs: Theme, Look, Login, Overview, More. Settings are stored on the router and follow you across browsers.
- Collapsible menu, page search (`Ctrl+K` or `/`), quick theme toggle button.
- Mobile layout: bottom section bar, settings shown as cards, a compact one-row "Apply / Save / Reset" bar that adapts to the phone screen. Dropdowns fit the available space and empty tables are centered.
- **Liquid Glass forms (v1.33.2):** an open dropdown in a standard LuCI form stays above the save bar, including DNS settings. The normal stacking order returns on close. [Troubleshooting](FAQ.en.md).
- Lock-screen style login page with a router summary (shown to local-network clients only).
- Can be added to a phone home screen as an app. Appearance settings are stored on the router and survive switching browsers.
- A "System → Nightfall: all elements" page with every button, form, table and notification, to check the look quickly on phone and desktop.

**Overview**
- "Now" strip: internet, WAN traffic, CPU, temperature, memory, and optionally connections, uptime and Wi-Fi client count. Tiles expand into charts for an hour, a day, a week, a month and 3 months.
- **One-click layouts:** "Standard" (internet, traffic, CPU, temperature, memory; default), "Home" (internet, traffic, daily traffic, clients, uptime, temperature), "Minimal" (internet, traffic, CPU in two columns) and "Admin" (12 tiles in two even rows).
- Tiles: internet, WAN traffic, CPU, temperature, memory, connections, uptime, Wi-Fi clients, packet loss, Wi-Fi signal, daily traffic, storage. Each opens a chart for an hour, a day, a week, a month and 3 months, or details. Which tiles to show and in which order is set in Personalization → Overview.
- Cards: router health, Wi-Fi clients and signal level, event feed, top devices by traffic, **traffic by application**, quick actions. Cards can be dragged, pinned and hidden; on wide screens they use two columns.
- **Wi-Fi now:** select a repeater name for its clients, or a device’s avatar for its history. Pick a signal sample from the past hour or a traffic bar from the past 24 hours to read the time and values; download and upload are separate. A client behind a repeater shows the router-to-repeater signal, not the client’s signal. Charts refresh only while the panel is open.
- Expand a row in LuCI’s Associated Stations list for details. On phones, active DHCP and DHCPv6 leases show addresses and expiry without rows of empty fields. The Network → Wireless and DHCP configuration pages are unchanged.

**Resource Monitor** (Status → Resource Monitor)
- Tabs: Overview, Network, Wi‑Fi, Devices, Programs, Services, Diagnostics, Security, Log, History.
- **Wi‑Fi:** clients, link quality, channel congestion and a channel recommendation. On phones, select a compact client row to see its signal chart in dBm. Select a point to read the time; gaps mean no data and points older than one hour are five-minute averages. Restart Wi-Fi is still in Actions and requires confirmation. Channel recommendations are withheld for an interface when scanning fails or returns incomplete data.
- **Devices:** "Internet access" (block, limits, per-day schedule, groups) and per-device traffic.
- **Calmer Overview**: a verdict line on top, details on demand, card dragging only in "View → Edit layout".
- **Memory by program over time** with possible-leak flags (Programs tab) and pinned entries in the Log.
- **Who is home** and **unusual activity** in Devices; per-hop loss, a bufferbloat test and a check history in Diagnostics; WAN address with CGNAT detection in Network.
- **Wi‑Fi extras:** 2.4/5 GHz comparison, recommendations for weak signal and frequent disconnects, a client join/leave journal.
- **Settings checks** in Security (root password, Wi‑Fi encryption, SSH password login, HTTPS for LuCI), a period picker and CSV export in Log, and a per-service log button in Services.
- **Blocking offenders:** in Security a "Close for 24 h" button next to noisy addresses (nft table `nightfall_ban`, cleared on router reboot), a list of closed addresses with an "Open" button; the bot reports bursts of failed logins in Telegram (`TG_SEC`).
- **Router log** (logread) with search and filters in the Log tab, **DNS statistics** in Network (needs `dhcp.@dnsmasq[0].logqueries=1`) and a **device card** opened by clicking a row in Devices.
- **Diagnostics:** ping, background traceroute and per-hop loss checks, DNS, router speed tests and a "Check everything" button (gateway, internet, DNS). Long-running route checks no longer depend on a single long RPC request. If the gateway does not respond to ICMP, its neighbor state is checked; when the internet works this is a warning, not an error.
- **Security:** failed and successful SSH and LuCI logins, most frequent offenders, open router ports, port forwards, new devices, versions. Read-only: it only shows what the router already logs.
- **Log:** events, outages, reboots and blocks in one feed with search and filter.
- CPU, temperature, memory, flash storage, per-core load, memory by process.
- Network tab: interface speeds, connections and per-device traffic for today and yesterday.
- The History tab shows charts for 1 hour, 24 hours, 7, 30 and 90 days, connection quality and a log of outages and reboots.
- In Settings, choose the monitoring mode, set alert thresholds and create a backup under History storage and backups. Router reboot is available in the Actions menu.
- "Services" tab: router service status with start, stop and restart. Services enabled at boot but not running are marked red. Key services (network, web server, SSH, firewall) cannot be stopped from here, so you do not lose access.
- Internet speed test run by the router itself with several streams (enough for fast links): Cloudflare, Yandex Mirror, Hetzner, OVH or a custom URL, manual and scheduled. The saved source and schedule are used, and a failed run does not display the previous successful reading.
- Alerts even when the page is closed: overheating, low memory, full flash, sustained high load, lost internet, new devices on the network.

**Traffic by application**
- How much YouTube, Telegram, Netflix, Google, Yandex and other services downloaded: today, 7 and 30 days, in total or per device. Details below.

**Telegram notifications and bot**
- After more than 60 seconds offline, the bot skips queued commands and button presses. Repeat any action you still need after the bot announces it has reconnected.
- Messages about lost and restored internet, overheating, low memory, reboots and new devices; a button-driven bot (status, clients, traffic, device blocking, reboot) and a daily report. Details below.

**Look.** Windows 11, Liquid Glass and macOS styles, one-tap presets (Night, Aurora, Graphite, Sakura), a **custom theme editor** (colours, corner radius, font, shadows; share a theme as a text code NF1:…), chart styles (area, line, bars, steps, 10 palettes), line icons for devices and apps. Overview cards can be dragged and **resized by their corner**. The login screen offers time-of-day, rain, sunset, animations and **your own photo** (kept on the router in `/etc/nightfall-bg.json`).

**Devices and groups** (standalone Status → Devices page)
- Start with the list: search by name, IP or MAC and filter by group. Switch to Map for a schematic view instead of the list; it also includes devices with an active block. Both views open the same device panel without pushing the list down.
- Current download/upload rates and today’s totals come first, followed by the connection, IP and MAC. Expand Name and group to edit the name, icon or group, or Access and schedule for blocking, schedules and quotas. Wi-Fi and observed LAN ports are shown only when supported by data. An unknown connection does not mean a wired client.
- Groups ("Kids", "Guests", "Smart home"): rules apply to every device of a group at once: block, "from … to …" schedule, a daily quota for each. Groups can also be controlled from the bot.

**Internet access**
- A card on the Overview page and bot buttons: cut a device off the internet manually, on a schedule (for example a child's tablet from 23:00 to 07:00) or by a daily traffic quota. A block log is kept.
- Overview and Resource Monitor → Devices show LAN presence and internet access separately. An online device may still be blocked. Allowed means Nightfall permits access, without testing connectivity. Blocked shows active restrictions. With rules also includes scheduled windows and quotas inherited from groups. Expand a row for details and actions. Wide Monitor cards also show quick actions. Schedules use router time.

**Login screen**
- The three summary cards (internet, current speed, speed test, uptime, firmware, temperature, load, memory, device count) are chosen in Personalize → Login screen. You can also upload your own picture instead of the logo. The summary is shown on the local network only.

**Backup**
- The bot's Backup button creates a verified local archive and sends it to Telegram; the local copy remains on the router. Telegram secrets and OpenWrt network settings are excluded. LuCI can create an archive; you can receive it as a file and safely restore it through the Telegram bot or over SSH.
- Every 6 hours the bot checks for a new theme version and sends a notice with "Install", "Later" and "Skip this version" buttons (also the "Updates" menu button and `/update`). The install verifies sha256 and the signature and rolls back on error; admins only. Turn it off with `TG_UPDATES=0`.
- The bot distinguishes a successful update from rollback, a failed rollback or an unconfirmed outcome. If Telegram does not accept the notification, it retries delivery, not installation. Cancelling a restart invalidates its previous confirmation.

**Updating from the interface**
- A "New version available" dialog, one-click install with sha256 and signature checks, rollback on error, release notes after sign-in. See "Updating".

Live data is collected in RAM (`/tmp`). To keep history across reboots, set `PERSIST_DIR` to a folder on a USB/SD drive. Nightfall then keeps detailed samples, long-term history (up to 90 days), hourly Wi-Fi signal and hourly traffic. Backups are stored in a separate `nightfall-backups` directory on the same external drive. If the drive is not mounted, history persistence pauses without writing through to the underlying `/overlay`, while backups temporarily fall back to `/tmp`.

### Lite mode for weak routers
Set `LITE` in Resource Monitor → settings. `LITE=0` (default) is the full mode: the collector samples every 15 s, per-app accounting and Wi‑Fi history are available. `LITE=1` is Lite: sampling every 60 s, no per-app accounting and no Wi‑Fi history, much lighter on CPU and RAM. The mode that is actually running is shown in the monitor header and in the "Router health" card ("Mode: Full" or "Mode: Lite"); it reflects the running collector, not just the settings file.

### How much CPU and memory does Nightfall use?

Open **Resource Monitor → Overview → Nightfall resources** for a five-minute graph and a breakdown by Collector, DNS Observer, Telegram Bot and Notify. CPU is a share of all cores combined. Shared memory can appear in more than one process’s RSS. Short tasks may finish between samples.

With application accounting enabled in full mode, Nightfall automatically checks for a local DNS map from **Steer 2.7.0 or later**. Services can share one VPN channel. [Check imports and interpret the counters](docs/steer-dns-map.en.md).

### Traffic by application

**Custom rules.** In Unrecognized, select ＋ Rule next to a domain. Choose an application or enter a name and icon. Use My rules to add addresses, disable or delete a rule. [Examples and limitations](docs/traffic-accounting.en.md).

The "Traffic by application" card on the Overview page shows how much YouTube, Telegram, Netflix and other services downloaded (today, 7 and 30 days, in total or per device). Under "Other" you see the heaviest unrecognised domains.

It is switched on with the button in the card: the theme enables the dnsmasq DNS log (`/tmp/nightfall-dns.log`, in RAM, up to 1 MB) and conntrack counters, and the router matches connection addresses to names from DNS queries. Switching it off restores the previous dnsmasq settings. Built-in rules live in `/usr/share/nightfall/apps.list`; add your own to `/etc/nightfall-apps.list` as `Name|domains separated by spaces|IP prefixes` (checked first).

For exact TCP and UDP destinations, add an optional fourth field to `/etc/nightfall-apps.list`, for example `Remote|||192.0.2.5/tcp/8443 2001:db8::5/udp/8443`.

**How apps are identified.** In full mode (`APPS=1`, `LITE=0`), DNS Observer on AArch64 also sees ordinary LAN DNS replies. Nightfall can associate DNS over IPv6 with IPv4 downloads from the same device. Behind a repeater, DHCPv6 or DAD and MLDv2 messages can identify a new temporary IPv6 address. A shared repeater MAC alone is insufficient.

**Reading the card.** The top row shows Collector, DNS Observer and today’s VPN / Direct accounting status. The route and app are identified separately. Router VPN traffic can be classified when DNS and destinations are visible. A VPN on the client can hide both. Passive observation cannot read names inside DoH, DoT or DoQ. Flow Offloading may lower counters.

[Check traffic and IPv6 rotation](docs/traffic-accounting.en.md) · [DNS Observer map formats](docs/dns-observer.md) · [FAQ](FAQ.en.md)

### Additional monitoring features

The ⚡ Actions button next to Pause is available on every Resource Monitor tab. On phones the panel opens at the bottom. Refresh data runs one poll even while paused. Check internet opens diagnostics for the gateway, internet connection and DNS.

Restart Wi-Fi or networking on the corresponding tab, wake a device under Devices, copy or download a report under Diagnostics, or reboot the router under Settings. Restarts and reboots require confirmation.

**Fan sensors.** Status → Overview shows PWM and RPM when the driver exports them. The monitor graphs five minutes of PWM history. Select the sensor source in settings. [Fan settings and alerts](docs/fan-monitoring.en.md).

**TG Bot.** Open TG Bot in Resource Monitor to see API latency and bot availability over the past day. Select a metric for details. Open Connection details or Notifications to edit settings.

**Telegram over VPN.** Check Telegram API access through the intended exit, including Steer. A successful API request cannot confirm delivery to a chat. [Exit checks](docs/TELEGRAM-VPN-COMPATIBILITY.en.md). VPN mode requires full `ip-full`; if missing, open TG Bot → System components for Telegram and select Fix components. Compatibility has been verified with Steer 2.5.0 and 2.7.0.

### Telegram notifications and bot

The monitor can message you in Telegram when the internet goes down or comes back, on overheating, low memory, a reboot, and when an unknown device appears on the network (it also lands in the event feed without Telegram). At most 30 messages per hour.

**Setup:** Resource Monitor → TG Bot → Connection details and Notifications.
1. Create a bot with @BotFather (`/newbot`) and paste the token.
2. Open your bot and press Start.
3. Press "Detect chat id", then "Send test".
4. Turn on "Send notifications" and save.

**Button bot** (in a private chat it responds to the configured owner, `TG_CHAT`; management actions are admin-only). Send `/menu` to show the main menu: **Status**, **Clients**, **Traffic**, **Apps**, **Speed**, **Block**, **Guest Wi-Fi**, **Wake device** (Wake-on-LAN), **Backup**, **Services**, **Reboot**, **Clear chat**, and **Updates**. The Block section also provides device groups and the block log. Service restarts and router reboot require a separate confirmation. Commands include `/menu`, `/help`, `/status`, `/clients`, `/traffic`, `/apps`, `/speed`, `/block`, `/bl` (block log), `/wake`, `/guest`, `/svc`, `/restart`, `/report`, `/update`, and `/widget`, `/live`. Disable the bot with `TG_BOT=0`.

**Live status.** Enable live widgets in Monitor → TG Bot and send `/status` privately. If Telegram rejects the HTML widget with `INPUT_MEDIA_WIDGET_NOT_ALLOWED`, the bot refreshes one text message every 15 seconds for 2 minutes. Use `/live` to start text mode directly, or `/widget` to check the last widget delivery. Press Stop or open the menu to end updates.

**Device blocking.** The "Block" button lists devices (🟢 online, 🔴 rule applied, ⚠️ unconfirmed, ⏰ has a schedule); tapping one cuts it off the internet or restores it. The "Internet access" card on the Overview page does the same and also sets a daily "from … to …" schedule (may cross midnight). Direct clients are blocked by MAC address (a separate nft table `inet nightfall`); access to the router itself is preserved. For a MAC-translating Wi-Fi repeater, IPv4 forwarding is matched against the LAN interface, the repeater MAC and an unambiguous active DHCPv4 lease with a finite expiry; the repeater MAC is never blocked by itself when identified as shared. IPv6 behind such a repeater is not covered. Phones with a random Wi-Fi address are better blocked in the phone's own settings. The list lives in `/etc/nightfall-block.list`.

Overview, Devices and Telegram identify IPv4-only restrictions. “Unconfirmed” (⚠️) means that Nightfall could not verify an nftables entry for the current connection. Check the lease, the connection and `/usr/libexec/nightfall-block diagnose`. When several IPv4 addresses share a MAC, Nightfall protects that MAC from a blanket block even if the repeater has its own lease. Daily quota usage is tracked per MAC from new samples after the upgrade. Existing IP totals are preserved and do not count against a new owner’s quota.

**Confirming changes.** If the router cannot confirm a rule change, check the device on the Internet access card. [How to retry](FAQ.en.md#access-and-retries).

**Quotas and log.** In the "Internet access" card (the ⏰ button on a device) you can set a daily traffic quota: when the device downloads more, its internet is cut until the end of the day and Telegram sends a "Restore for today" button. "Restore" also works for schedules: the rule is skipped until the end of the day. The log shows who was blocked, when and why (`/etc/nightfall-block.log`).

**New device** messages arrive in Telegram with "It's mine" and "Block" buttons.

**Groups in the bot.** The "Block" section has a "👥 Groups" button: tapping a group cuts the internet for all its devices or restores it (🟢 working, 🔴 blocked, ⏰ schedule, 📉 quota). Groups are created on the Devices page. A single device can still be restored from its card, but if the group was blocked by hand, restore the group first. Files: `/etc/nightfall-devices.list` (names, icons, groups) and `/etc/nightfall-groups.list` (group rules); both are part of the backup.

**Backup and restore.** The "Backup" button creates a verified archive, keeps a local copy on the router, and sends the archive as a separate Telegram file. Tap **"Check and restore"** below that file: the bot validates the archive and displays its contents. Only then does it show a separate **"Restore settings"** confirmation (valid for 5 minutes) and a Cancel button. On success, the bot reports the result and restarts the collector and itself. OpenWrt network settings are not included. `TG_TOKEN` and `TG_PROXY` are not stored in the archive; the current values are preserved from the router's existing configuration. Do not extract the archive manually over `/` or `/etc`. See the [backup and restore guide](docs/backup-restore.en.md).

**Reboot** from the bot asks for confirmation with a button.

**Daily report.** Set "Daily report, time" in the settings (for example `21:00`): at that time you get the day's traffic, top devices and applications, warnings and peak temperature. Empty = off.

Requires **curl** (`apk add curl`). If `api.telegram.org` is blocked, set a "Telegram proxy" (for example `socks5h://127.0.0.1:1080`) or a "VPN interface" (for example `wg0`) and Telegram requests will go through it. Known devices are kept in `/etc/nightfall-known.list`; phones using a random Wi-Fi address may look new. The bot token is stored in `/etc/nightfall-monitor.conf` (mode 600) and is never shown in the interface.

## Support the project

If Nightfall is useful to you, consider leaving a ⭐ on GitHub to help other OpenWrt users discover it.

If you find the theme useful, you can buy the author a cup of tea. It is voluntary and changes nothing.

[![Support via CloudTips](docs/donate.png)](https://pay.cloudtips.ru/p/7e7fa6da)

**[Support the author · CloudTips](https://pay.cloudtips.ru/p/7e7fa6da)** · [Star on GitHub](https://github.com/Nikolai752/nightfall-openwrt/stargazers)

Support is entirely optional: all Nightfall features remain free.

You can also help without donating: [report an issue](https://github.com/Nikolai752/nightfall-openwrt/issues/new/choose), [share hardware test results](docs/compatibility/README.md) or [contribute code and translations](CONTRIBUTING.md).

## Installation

SSH access to the router is required. Nightfall is delivered **only as packages**: `luci-theme-nightfall`, `luci-app-nightfall-monitor` and `nightfall-dns-observer` in `.ipk` format (OpenWrt 24.10, `opkg`) or `.apk` format (OpenWrt 25.12, `apk`). Package signing and `usign` are not required: set integrity is verified with `SHA256SUMS`, and contents and version are described in `manifest.json`.

### Where to get packages

**Local build with an existing OpenWrt SDK** (the SDK must match your router's OpenWrt version and target):

```sh
SDK=/path/to/openwrt-sdk sh build-packages.sh
```

The result is `dist/packages/` with `*.ipk` **or** `*.apk`, `SHA256SUMS` and `manifest.json`.

**Manual build in GitHub Actions:** Actions → **“Build Nightfall packages”** → **Run workflow** → choose `target` (`24.10-x86_64` or `25.12-mediatek-filogic`), optionally set `version`, `jobs` and `publish` → run. By default a **GitHub Release** is published with packages, `SHA256SUMS`, `manifest.json` and the install/update/uninstall scripts; the same set is uploaded as an Actions artifact. There are no automatic push/tag builds and no signing secret. Details: [package build process](docs/release-process.en.md).

Verify the checksums before copying to the router:

```sh
sha256sum -c SHA256SUMS
```

### One-command install (GitHub Release)

**`curl`:**
```sh
curl -fsSL https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install.sh | sh -s -- --yes --activate --apps
```
**`wget`:**
```sh
wget -qO- https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install.sh | sh -s -- --yes --activate --apps
```

The script finds the **latest GitHub Release containing packages for your router's format** (`.ipk` for 24.10, `.apk` for 25.12), downloads `SHA256SUMS` and packages, verifies checksums, shows the `opkg`/`apk` plan and installs them. It saves `release:<tag>` to `/etc/nightfall-packages` for later updates from LuCI and the bot. The script itself is unsigned: run it only from a repository you trust; package integrity is checked with `SHA256SUMS` over HTTPS.

Arguments go after `sh -s --`. Without `--yes` the script prints the plan and asks for confirmation. Use `--release v1.33.2-24.10-x86_64-b8` to install a specific release.

### Install from a local directory or HTTP

```sh
sh install.sh --dir ./packages [--activate] [--apps] [--yes]
sh install.sh --url http://<host>/nightfall/packages [--activate] [--apps] [--yes]
```

| Option | Description |
| --- | --- |
| `--dir PATH` | local directory with packages, `SHA256SUMS` and `manifest.json` |
| `--url BASE_URL` | HTTP directory with packages and `SHA256SUMS` |
| `--release [TAG]` | GitHub release (default: latest compatible release) |
| `--check` | inspect packages and plan without changing anything |
| `--yes` | skip confirmation prompts |
| `--activate` | make Nightfall the default theme immediately |
| `--apps` | enable full application accounting (`APPS=1`, `LITE=0`) and DNS Observer |

### Direct package-manager install

**OpenWrt 24.10 (`opkg`, `.ipk`):**

```sh
cd /tmp/packages
sha256sum -c SHA256SUMS
opkg update
opkg install ./luci-theme-nightfall*.ipk ./luci-app-nightfall-monitor*.ipk ./nightfall-dns-observer*.ipk
```

**OpenWrt 25.12 (`apk`, `.apk`):**

```sh
cd /tmp/packages
sha256sum -c SHA256SUMS
apk add --allow-untrusted ./luci-theme-nightfall*.apk ./luci-app-nightfall-monitor*.apk ./nightfall-dns-observer*.apk
```

Locally built `.apk` packages are not signed by a repository, so `--allow-untrusted` is required. Dependencies (`luci-base`, `coreutils-base64`, `curl`, `ip-full`, etc.) are resolved by the package manager from configured feeds.

After installation, log out of LuCI, sign in again and press `Ctrl+F5`. Without `--activate`, select the theme under **System → System → Language and Style**. For full application accounting enable `APPS=1`, `LITE=0` in monitor settings: when `/usr/sbin/nightfall-dns-observer` is present, the collector starts Observer on `aarch64`/`arm64` and `x86_64`.

See also [install paths for firmware builders](docs/PACKAGED-INSTALLS.en.md) and the [package build process](docs/release-process.en.md).

## Updating

Updates use the same package delivery; settings in `/etc/nightfall-*` are kept. One command from the latest compatible release:

```sh
curl -fsSL https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install-update.sh | sh -s -- --yes
```
```sh
wget -qO- https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install-update.sh | sh -s -- --yes
```

`--check` shows versions and the plan without changes, `--release TAG` selects a specific release, and `--dir` / `--url` select a local or HTTP directory. The script verifies `SHA256SUMS` and uses `opkg` (24.10) or `apk` (25.12). See [CHANGELOG.md](CHANGELOG.md) for release notes.

### In-package updates (LuCI and Telegram bot)

The `luci-app-nightfall-monitor` package installs `/usr/libexec/nightfall-update` (a copy of `install-update.sh`) and exposes only `status`, `start`, `run` and `check` through rpcd. Arbitrary flags from the web UI are never forwarded to the package manager.

- **Package source.** Defaults to the latest compatible GitHub release (`release:auto`). Installing from a release saves `release:<tag>` in `/etc/nightfall-packages`. You can also set an HTTP URL, an absolute directory path or `release:auto` in `/etc/nightfall-packages`, or UCI: `uci set nightfall.packages_url=...; uci commit`.
- **Check and start.** The bot (`/update` and the “Install” button) and the theme's **About theme** block call `nightfall-update check` and `nightfall-update start`. The check compares the installed theme version with `luci-theme-nightfall` from the configured source and returns `{"installed":"...","latest":"...","new":0|1,"source":"..."}`. The theme's "new version" hint, **Releases page** and **What's new** use the same source and the `ewgen198409/nightfall-openwrt-24.10` repository (`version.json` in `main` is only a fallback for the hint).
- **Update flow.** `start` launches `run` in the background under the `/tmp/nightfall-update.lock` lock and writes progress to `/tmp/nightfall-update.status` (`starting`, `downloading`, `verifying`, `checking`, `installing`, `done`, `error`). Before installing, it backs up `/etc/nightfall-*`, verifies `SHA256SUMS` and the `opkg --noaction` / `apk add --simulate` plan; the theme and dnsmasq are not changed unless explicitly requested.

After an update the LuCI session restarts. Sign in again in the same browser to see the “What’s new” dialog with entries from `CHANGELOG.md` (acknowledged with “Got it”; not shown on a clean install). If the changelog cannot be loaded, the theme retries on the next sign-in.

## Uninstalling

Directly on the router over SSH, from the directory containing the script:

```sh
sh uninstall.sh [--theme-only|--wipe] [--yes]
```

Before removal the script restores the saved dnsmasq snapshot, switches back to the default theme, stops services and removes the packages (`opkg remove` on 24.10, `apk del` on 25.12), menu entries, rpcd permissions, LuCI settings and caches. Settings in `/etc/nightfall-*` **are kept** so a reinstall restores everything.

| Option | Description |
| --- | --- |
| `--theme-only` | restore the default theme only; keep packages and files |
| `--wipe` | also remove `/etc/nightfall-*`, device lists, journal and bot token |
| `--yes` | skip confirmation prompts |

Back up `/etc/nightfall-*` off the router before using `--wipe`. If a snapshot of the previous dnsmasq settings exists, full uninstall verifies its restoration first; on failure Nightfall files and the snapshot are left in place. Do not delete the snapshot by hand: [how to retry](docs/traffic-accounting.en.md).

Package-manager equivalent (without dnsmasq snapshot restore and LuCI cache cleanup):

```sh
# OpenWrt 24.10
opkg remove luci-app-nightfall-monitor luci-theme-nightfall nightfall-dns-observer

# OpenWrt 25.12
apk del luci-app-nightfall-monitor luci-theme-nightfall nightfall-dns-observer
```

If LuCI will not open at all: `uci set luci.main.mediaurlbase=/luci-static/bootstrap; uci commit luci`.

## Configuration

- Appearance: the "Personalization" button at the bottom left. Colors and sizes are defined at the top of `cascade.css` (`--nf-accent`, `--nf-bg`, `--nf-radius`).
- Set alert thresholds, internet check addresses and the history folder in Resource Monitor → Settings or in `/etc/nightfall-monitor.conf`.
- Collector service: `/etc/init.d/nightfall-collector start|stop|restart|enable|disable`. Without it the history, traffic accounting and the Telegram bot do not work (the bot is started by the same service).
- Per-device traffic accounting requires `net.netfilter.nf_conntrack_acct=1`:
  `echo "net.netfilter.nf_conntrack_acct=1" >> /etc/sysctl.conf && sysctl -p`.
  With flow offloading enabled some traffic is not visible, so numbers may be underestimated.
- "Wake device" requires the `etherwake` package. If temperature is not shown, send the output of `ls /sys/class/thermal/*/type /sys/class/hwmon/*/name`.

[Native OpenWrt WDS: downstream devices, association-list peer marker and separate network equipment](docs/native-wds.md). Supported since v1.31.1; no passwords, Python or repeater installation required.

v1.31.2 adds [optional client name lookup for Nightfall Relay](docs/relay-client-names.en.md): a dedicated account, verified HTTPS and one paired WDS peer. Nothing changes until you configure it.

## Requirements and compatibility

- **Target platforms — OpenWrt 24.10 and 25.12 with LuCI.** `.ipk` packages (`opkg`) are built for 24.10 and `.apk` packages (`apk`) for 25.12; 24.10 overview compatibility is implemented in `nightfall-overview.js`. Compatibility with 23.05 is unconfirmed; 21.02 and earlier are unsupported. Do not mix packages from different OpenWrt branches.
- **Architecture:** theme and monitor are architecture-independent — packages are built by the SDK for the required target. DNS Observer supports `aarch64`/`arm64` and `x86_64`: the collector starts `/usr/sbin/nightfall-dns-observer` in full mode (`APPS=1`, `LITE=0`) on these architectures.
- **Storage:** before installation, check `df -h /overlay /tmp` for room for packages and temporary files. Flash capacity alone does not determine free space.
- **RAM:** history is kept in `/tmp`. On routers with 64 MB or less it takes a noticeable share of memory.
- **Temperature** is read from `/sys/class/thermal` and `/sys/class/hwmon`. If a model has no such sensors, temperature will not be shown; everything else works.
- **Per-device traffic accounting** requires `nf_conntrack` (see "Configuration").
- **HTTP package downloads (`--url`) and the Telegram bot** require `curl`; set integrity uses `SHA256SUMS` (`sha256sum`). Package signatures and `usign` are not required.
- **Name synchronization only:** a verified native WDS peer, certificate-validated HTTPS and patched rpcd are required; `openssl` is needed for source setup. Native checks cover OpenWrt 25.12.6 and 25.12.7. Basic WDS display has no such requirements.

## Status

**Primary hardware-test reference:** Cudy WR3000U-256MB 1.0 (WR3000U v1) running OpenWrt 25.12.6. During earlier test builds, the collector and Telegram bot, notifications, device and application statistics, USB history persistence, and backup creation and restore were exercised on this device. This does not mean every Nightfall feature, third-party LuCI page, or add-on package (such as adblock or sqm) received a separate on-router test. Nightfall is not limited to Cudy devices, but hardware results for other router models are not yet confirmed.

If you installed the theme on another router, please tell us in [Issues](https://github.com/Nikolai752/nightfall-openwrt/issues) how it went: model, OpenWrt version, what works and what does not. That helps build a list of tested devices. Found a bug or want an improvement? Same place.

## Repository layout

- `luci-theme-nightfall/`: the theme (CSS, JS, templates, package Makefile).
- `luci-app-nightfall-monitor/`: the monitor, history collector, per-application accounting, Telegram bot, menu, access rights, package Makefile.
- `nightfall-dns-observer/`: passive DNS observer (`nightfall-dns-observer` package).
- `build-packages.sh`: builds IPK/APK packages into `dist/packages/` using an OpenWrt SDK.
- `install.sh`, `install-update.sh`, `uninstall.sh`: package install, update and uninstall on the router.
- `.github/workflows/build.yml`: manual package build and GitHub Release publication via `workflow_dispatch`.
- `CHANGELOG.md` — release notes (shown after an update); `FAQ.md` — frequently asked questions; `docs/backup-restore.en.md` — backups; `docs/release-process.en.md` — package build process; `docs/PACKAGED-INSTALLS.en.md` — install paths for firmware builders.

## Building packages

Delivery is OpenWrt packages only (`*.ipk` for 24.10, `*.apk` for 25.12), built from the repository Makefiles with an OpenWrt SDK. Signed `nightfall-root.tar.gz`, `usign`, `latest.json` and the signing key are not used; tags and pushes to `main` publish nothing.

1. **Version.** The version in `luci-theme-nightfall/htdocs/luci-static/nightfall/version.json` should match the top section of `CHANGELOG.md`. Run the usual checks first (`sh tools/check.sh`).
2. **Local build.** With an SDK matching your OpenWrt version and target:
   ```sh
   SDK=/path/to/openwrt-sdk sh build-packages.sh
   ```
   The result is `dist/packages/`: `*.ipk` or `*.apk`, `SHA256SUMS`, `manifest.json`.
3. **Manual build and release publication in GitHub Actions.** Actions → **“Build Nightfall packages”** → **Run workflow** → choose `target` (`24.10-x86_64` or `25.12-mediatek-filogic`), optionally specify `version`, `jobs` and `publish` (default `true`). After the build, tag `v<version>-<target>-b<run>` and a GitHub Release are created with packages, `SHA256SUMS`, `manifest.json` and `install.sh`, `install-update.sh`, `uninstall.sh`. No signing secret is needed; there are no automatic push/tag builds.
4. **Verify the release.** In the unpacked directory run `sha256sum -c SHA256SUMS` and inspect `manifest.json` (version, target, package list). Then install with the `curl`/`wget` one-liner above, or use `--dir` / `--url` / `--release TAG`.

Details and integrity checks: [package build process](docs/release-process.en.md).

## License and contributions

The theme, monitor and DNS Observer use the [Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for attribution and [musl-COPYRIGHT](LICENSES/musl-COPYRIGHT) for the static runtime.

[Contributing](CONTRIBUTING.md) · [Report a vulnerability](SECURITY.md)
