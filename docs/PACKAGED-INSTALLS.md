# Пути установки для сборщиков прошивок

Nightfall поставляется пакетами OpenWrt: `.ipk` для 24.10 (`opkg`) и `.apk` для 25.12 (`apk`). Подписанный TAR-установщик, `usign`, `latest.json` и миграция APK → TAR больше не используются.

## 1. Пакеты, собранные из Makefile репозитория (основной путь)

```sh
SDK=/path/to/openwrt-sdk sh build-packages.sh
# или в GitHub Actions вручную: Build Nightfall packages → Run workflow
```

Результат — `dist/packages/` с пакетами `luci-theme-nightfall`, `luci-app-nightfall-monitor`, `nightfall-dns-observer` и i18n-подпакетами, `SHA256SUMS`, `manifest.json`.

На роутере:

```sh
sha256sum -c SHA256SUMS
sh install.sh --dir ./packages [--activate] [--apps] [--yes]
# обновление:
sh install-update.sh --dir ./packages [--check|--yes]
# удаление:
sh uninstall.sh [--theme-only|--wipe] [--yes]
```

Прямые команды: `opkg install ./*.ipk` (24.10) или `apk add --allow-untrusted ./*.apk` (25.12). Локально собранные `.apk` не подписаны репозиторием, поэтому нужен `--allow-untrusted`.

## 2. Предустановка файлов в образ прошивки (для сборщиков)

Можно включить содержимое пакетов прямо в `files/` образа. В этом случае пакетный менеджер не знает о файлах, поэтому обновление и удаление выполняются не через `opkg`/`apk`, а заменой файлов при сборке нового образа. Не смешивайте этот способ с установкой пакетов: `install.sh`, `install-update.sh` и `uninstall.sh` проверяют наличие установленных пакетов.

Минимальный набор файлов для образа совпадает с содержимым `*.ipk`/`*.apk` (за исключением скриптов `preinst`/`postinst`, которые нужно выполнить при сборке образа: регистрация темы в UCI, кэш LuCI, права `755` на `/usr/libexec/nightfall-*` и `/etc/init.d/nightfall-collector`).

## Зависимости в прошивке

- `luci-base`, `coreutils-base64`, `ip-full`, `shadow-su`, `shadow-useradd`, `curl`, `usign`;
- для загрузки пакетов по HTTP (`--url`) и бота Telegram — `curl` (`opkg install curl` в 24.10, `apk add curl` в 25.12);
- для проверки целостности набора — `sha256sum` и `tar` (обычно есть в базовом образе); `usign` не требуется.

## Архитектура DNS Observer

DNS Observer (`/usr/sbin/nightfall-dns-observer`) собирается SDK под целевую архитектуру и запускается сборщиком `/etc/init.d/nightfall-collector` при `APPS=1`, `LITE=0` и наличии исполняемого файла на `aarch64`/`arm64` и `x86_64`. На других архитектурах обзор, монитор и вся остальная функциональность работают без Observer.

Относительные симлинки темы (`nightfall-dark`, `nightfall-light`, `prefs.json`, `logo.json`, `bg.json`) создаются Makefile пакетов; при ручной сборке `files/` их нужно воспроизвести вручную.
