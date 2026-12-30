# Сборка пакетов Nightfall

Nightfall поставляется **только пакетами OpenWrt**: `.ipk` для 24.10 (`opkg`) и `.apk` для 25.12 (`apk`). Подписанный `nightfall-root.tar.gz`, `usign`, `latest.json`, секрет `NIGHTFALL_SIGN_KEY` и автоматическая публикация по тегам не используются.

## 1. Подготовка

- Версия в `luci-theme-nightfall/htdocs/luci-static/nightfall/version.json` должна совпадать с верхним разделом `CHANGELOG.md`. При изменении CSS или JS обновите единый параметр кеша `?v=…` в `luci-theme-nightfall/ucode/template/themes/nightfall/header.ut`.
- Перед сборкой запустите проверки: `sh tools/check.sh` и `sh tools/test-package-scripts.sh`.
- Для локальной сборки нужен OpenWrt SDK, соответствующий версии и целевой платформе роутера, и хост-инструменты (`make`, `tar`, `sha256sum`, `node`, `curl`, `zstd/unzstd`). Загрузка SDK проверяется по закреплённому SHA256, при недоступности основного сайта пробуется зеркало; каталог с уже загруженным архивом можно передать через `SDK_CACHE`.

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
| `publish` | опубликовать GitHub Release (по умолчанию `true`) |
| `notes` | короткое описание исправлений для текста релиза (необязательно) |

Воркфлоу запускается **только вручную** (`workflow_dispatch`), не требует секретов и не пушит в репозиторий. Архив OpenWrt SDK кэшируется между запусками (`actions/cache`), поэтому повторная сборка не скачивает ~250 МБ заново; ход загрузки, распаковки, обновления фидов и сборки показывается прогресс-барами. Готовый каталог `dist/packages` загружается как артефакт Actions на 14 дней, а при `publish: true` создаётся тег `v<version>-<target>-b<run>` и GitHub Release с пакетами, `SHA256SUMS`, `manifest.json` и скриптами `install.sh`, `install-update.sh`, `uninstall.sh`.

## 4. Установка и обновление из релиза

По умолчанию `install.sh` и `install-update.sh` сами находят последний релиз GitHub с пакетами под формат роутера (`.ipk` или `.apk`), проверяют `SHA256SUMS` и показывают план `opkg`/`apk`:

```sh
curl -fsSL https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install.sh | sh -s -- --yes --activate --apps
curl -fsSL https://raw.githubusercontent.com/ewgen198409/nightfall-openwrt-24.10/main/install-update.sh | sh -s -- --yes
```

Для конкретного релиза используйте `--release TAG`, для локального каталога — `--dir ./packages`, для HTTP-каталога — `--url БАЗОВЫЙ_URL`. Прямая установка: `opkg install ./*.ipk` (24.10) / `apk add --allow-untrusted ./*.apk` (25.12). Удаление: `sh uninstall.sh [--theme-only|--wipe] [--yes]`.

`/usr/libexec/nightfall-update` (обновление из LuCI и Telegram-бота) по умолчанию использует последний совместимый релиз (`release:auto`); после установки из релиза в `/etc/nightfall-packages` сохраняется `release:<tag>`. Источник можно переопределить в `/etc/nightfall-packages` или через `uci set nightfall.packages_url=...; uci commit`.

## 5. Проверки после сборки

- `sha256sum -c SHA256SUMS` проходит;
- в `manifest.json` указаны версия, цель и список пакетов;
- на роутере `opkg status` / `apk info -e` показывает все три основных пакета;
- `/etc/init.d/nightfall-collector status` → `running`;
- при `APPS=1`, `LITE=0` и наличии `/usr/sbin/nightfall-dns-observer` запускается инстанс `dns-observer` (проверка: `ubus call service list '{"name":"nightfall-collector"}'`).
