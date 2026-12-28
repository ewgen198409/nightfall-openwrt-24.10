# Сборка пакетов Nightfall

Nightfall поставляется **только пакетами OpenWrt**: `.ipk` для 24.10 (`opkg`) и `.apk` для 25.12 (`apk`). Подписанный `nightfall-root.tar.gz`, `usign`, `latest.json`, секрет `NIGHTFALL_SIGN_KEY` и автоматическая публикация по тегам не используются.

## 1. Подготовка

- Версия в `luci-theme-nightfall/htdocs/luci-static/nightfall/version.json` должна совпадать с верхним разделом `CHANGELOG.md`.
- Перед сборкой запустите проверки: `sh tools/check.sh` и `sh tools/test-package-scripts.sh`.
- Для локальной сборки нужен OpenWrt SDK, соответствующий версии и целевой платформе роутера, и хост-инструменты (`make`, `tar`, `sha256sum`, `node`, `curl`, `zstd/unzstd`).

## 2. Локальная сборка

```sh
SDK=/path/to/openwrt-sdk sh build-packages.sh
```

Если `SDK` не задан, скрипт скачает официальный SDK для `TARGET` с проверкой контрольной суммы:

```sh
TARGET=24.10-x86_64 sh build-packages.sh     # .ipk, opkg
TARGET=25.12-mediatek-filogic sh build-packages.sh  # .apk, apk
```

Скрипт:
1. собирает сгенерированные бандлы модулей темы и монитора (`modules/build.sh`) и проверяет их;
2. подключает каталоги `luci-theme-nightfall`, `luci-app-nightfall-monitor`, `nightfall-dns-observer` к SDK симлинками (не затирая чужие файлы);
3. вызывает `make package/nightfall/<пакет>/compile` для трёх пакетов (i18n-пакеты собираются как подпакеты LutCI);
4. складывает свежие `.ipk` **или** `.apk` в `dist/packages/`, создаёт `SHA256SUMS` и `manifest.json` и проверяет суммы.

Проверка результата:

```sh
sh tools/test-build-packages.sh
( cd dist/packages && sha256sum -c SHA256SUMS )
cat dist/packages/manifest.json
```

## 3. Ручная сборка в GitHub Actions

**Actions → «Build Nightfall packages» → Run workflow:**

| Вход | Значение |
| --- | --- |
| `target` | `24.10-x86_64` (`.ipk`) или `25.12-mediatek-filogic` (`.apk`) |
| `version` | необязательная метка версии для `manifest.json` (по умолчанию из `version.json`) |
| `jobs` | число параллельных задач `make` (`2` или `4`) |

Воркфлоу запускается **только вручную** (`workflow_dispatch`), не требует секретов, не создаёт GitHub Release и не пушит в репозиторий. Готовый каталог `dist/packages` загружается как артефакт Actions на 14 дней.

## 4. Установка и обновление из артефакта

Распакуйте артефакт, перенесите каталог `packages` на роутер и проверьте суммы:

```sh
sha256sum -c SHA256SUMS
sh install.sh --dir ./packages [--activate] [--apps] [--yes]
sh install-update.sh --dir ./packages [--check|--yes]
```

Или напрямую: `opkg install ./*.ipk` (24.10) / `apk add --allow-untrusted ./*.apk` (25.12). Для удаления используйте `sh uninstall.sh [--theme-only|--wipe] [--yes]`.

Для обновлений из LuCI и Telegram-бота (`/usr/libexec/nightfall-update`) укажите источник пакетов в `/etc/nightfall-packages` (HTTP URL или абсолютный путь) либо через `uci set nightfall.packages_url=...; uci commit`. `install.sh --url` сохраняет его автоматически.

## 5. Проверки после сборки

- `sha256sum -c SHA256SUMS` проходит;
- в `manifest.json` указаны версия, цель и список пакетов;
- на роутере `opkg status` / `apk info -e` показывает все три основных пакета;
- `/etc/init.d/nightfall-collector status` → `running`;
- при `APPS=1`, `LITE=0` и наличии `/usr/sbin/nightfall-dns-observer` запускается инстанс `dns-observer` (проверка: `ubus call service list '{"name":"nightfall-collector"}'`).
