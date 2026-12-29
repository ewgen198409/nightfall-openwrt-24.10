#!/bin/sh
# Nightfall package updater (OpenWrt 24.10 opkg / 25.12 apk, busybox sh).
#
#   sh install-update.sh --dir /path/to/dist/packages [--yes] [--force]
#   sh install-update.sh --url https://host/packages [--yes] [--activate] [--apps]
#   wget -qO- https://host/install-update.sh | sh -s -- --url https://host/packages
#
# modules/build.sh installs this file as /usr/libexec/nightfall-update. That
# entry point accepts only status|start|run|check with no extra arguments;
# user-controlled flags are never forwarded to opkg or apk.
# Test overrides: NF_ROOT, NF_TMP, NF_PM, NF_PKG_DIR, NF_PKG_URL, NF_UCI,
# NF_INITD, NF_APPS_BIN, NF_DL_TIMEOUT, NF_SOURCE_FILE.

set -eu

ROOT=${NF_ROOT:-}
TMP=${NF_TMP:-/tmp}
TMO=${NF_DL_TIMEOUT:-15}
REPO=${NF_REPO:-ewgen198409/nightfall-openwrt-24.10}
RELAPI=${NF_RELAPI:-https://api.github.com/repos/$REPO/releases}
UCI=${NF_UCI:-uci}
INITD=${NF_INITD:-/etc/init.d}
APPS_BIN=${NF_APPS_BIN:-/usr/libexec/nightfall-apps}
SOURCE_FILE=${NF_SOURCE_FILE:-/etc/nightfall-packages}
ST="$TMP/nightfall-update.status"
LOCK="$TMP/nightfall-update.lock"
UI=0; RPC=0; NOSTATE=0

LANGUAGE=en
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
	ru|ru_*|ru.*) LANGUAGE=ru ;;
esac
# LuCI translates the original Russian rpcd status strings on the client.
tr_() { # key, en, ru
	[ "$LANGUAGE" = ru ] && { printf '%s' "$3"; return; }
	printf '%s' "$2"
}
die() {
	state error 100 "$1"
	printf '%s %s\n' "$(tr_ err 'ERROR:' 'ОШИБКА:')" "$1" >&2
	exit 1
}
say() { [ "$UI" = 1 ] || printf '%s\n' "$*"; }
state() { # state pct msg
	[ "$UI" = 1 ] && [ "$NOSTATE" = 0 ] || return 0
	m=$(printf '%s' "$3" | sed 's/["\\]/ /g' | tr -d '\000-\037\177')
	f=$(mktemp "$ST.XXXXXX") || return 0
	printf '{"state":"%s","pct":%s,"msg":"%s"}\n' "$1" "$2" "$m" > "$f" && mv "$f" "$ST"
}
confirm() {
	[ "$YES" = 1 ] && return 0
	printf '%s [y/N] ' "$1"
	IFS= read -r ans || ans=
	case "$ans" in
		y|Y|yes|YES) return 0 ;;
		*) die "$(tr_ cancel 'Cancelled.' 'Отменено.')" ;;
	esac
}

KNOWN_PKGS='luci-theme-nightfall luci-app-nightfall-monitor nightfall-dns-observer luci-i18n-nightfall-zh-cn luci-i18n-nightfall-monitor-zh-cn'
is_nf_pkg() {
	case "$1" in
		luci-theme-nightfall|luci-app-nightfall-monitor|nightfall-dns-observer|luci-i18n-nightfall-*) return 0 ;;
	esac
	return 1
}

usage() {
	cat <<EOT
Nightfall package updater
  --dir PATH       local package directory containing SHA256SUMS and *.ipk/*.apk
  --url BASE_URL   HTTP base URL with SHA256SUMS and packages
  --release [TAG]  GitHub release assets (default: latest compatible release)
  --check          compare installed Nightfall versions with available packages
  --force          reinstall even if versions match
  --yes            skip confirmation
  --activate       set luci.main.mediaurlbase=/luci-static/nightfall-dark
  --apps           enable DNS Observer / conntrack accounting via nightfall-apps enable
  -h, --help       this help
EOT
}

YES=0; ACTIVATE=0; APPS=0; CHECK=0; FORCE=0
DIR=${NF_PKG_DIR:-}
URL=${NF_PKG_URL:-}
RELEASE=${NF_RELEASE:-}

# Restrict the UI/rpcd entry point to fixed commands; ignore/reject all extra args.
case "${0##*/}" in
nightfall-update)
	[ "$#" -eq 1 ] || {
		printf '%s\n' "$(tr_ rpcd_usage 'Usage: nightfall-update status|start|run|check' 'Использование: nightfall-update status|start|run|check')" >&2
		exit 1
	}
	case "$1" in
		status)
			if [ -f "$ST" ]; then cat "$ST"; else printf '%s\n' '{"state":"idle","pct":0,"msg":""}'; fi
			exit 0 ;;
		start)
			UI=1
			if [ ! -e "$LOCK" ]; then
				state starting 1 "Запуск"
				if command -v setsid >/dev/null 2>&1; then
					setsid sh "$0" run </dev/null >/dev/null 2>&1 &
				else
					sh "$0" run </dev/null >/dev/null 2>&1 &
				fi
			fi
			[ -f "$ST" ] && cat "$ST" || printf '%s\n' '{"state":"idle","pct":0,"msg":""}'
			exit 0 ;;
		run)
			UI=1
			YES=1
			set -- ;;
		check)
			UI=1
			NOSTATE=1   # проверка не должна перезаписывать статус обновления
			set -- --check ;;
		*)
			printf '%s\n' "$(tr_ rpcd_usage 'Usage: nightfall-update status|start|run|check' 'Использование: nightfall-update status|start|run|check')" >&2
			exit 1 ;;
	esac ;;
esac

while [ "$#" -gt 0 ]; do
	case "$1" in
		--dir) [ "$#" -ge 2 ] || die "$(tr_ arg '--dir requires a path' '--dir требует путь')"; DIR=$2; URL=; RELEASE=; shift ;;
		--url) [ "$#" -ge 2 ] || die "$(tr_ arg '--url requires a URL' '--url требует URL')"; URL=${2%/}; DIR=; RELEASE=; shift ;;
		--release)
			RELEASE=latest
			if [ "$#" -ge 2 ]; then
				case "$2" in ''|-*) ;; *) RELEASE=$2; shift ;; esac
			fi
			DIR=; URL= ;;
		--check) CHECK=1 ;;
		--force) FORCE=1 ;;
		--yes) YES=1 ;;
		--activate) ACTIVATE=1 ;;
		--apps) APPS=1 ;;
		-h|--help) usage; exit 0 ;;
		*) die "$(tr_ opt 'Unknown option' 'Неизвестный параметр'): $1 (--help)" ;;
	esac
	shift
done
# Default update source for the UI: /etc/nightfall-packages (URL, dir or
# release:TAG), UCI nightfall.packages_url, or the latest compatible GitHub release.
if [ -z "$DIR$URL$RELEASE" ] && [ "$UI" = 1 ]; then
	if [ -f "$SOURCE_FILE" ]; then
		src=$(sed -n '1p' "$SOURCE_FILE" | tr -d '[:space:]')
		case "$src" in
			http://*|https://*) URL=${src%/} ;;
			release:*) RELEASE=${src#release:} ;;
			""|"#"*) ;;
			*) DIR=$src ;;
		esac
	elif [ -d "$SOURCE_FILE" ]; then
		DIR=$SOURCE_FILE
	elif command -v "$UCI" >/dev/null 2>&1; then
		u=$("$UCI" -q get nightfall.packages_url 2>/dev/null || :)
		case "$u" in
			http://*|https://*) URL=${u%/} ;;
			release:*) RELEASE=${u#release:} ;;
		esac
	fi
fi
if [ -z "$DIR$URL$RELEASE" ] && [ "$UI" = 0 ]; then
	[ -d dist/packages ] && DIR=dist/packages
fi
[ -n "$DIR$URL$RELEASE" ] || RELEASE=auto
WORK=$(mktemp -d "${TMP}/nightfall-update.XXXXXX") || exit 1
trap 'rm -rf "$WORK"; [ "$LOCKED" = 1 ] && rmdir "$LOCK" 2>/dev/null || :' EXIT
LOCKED=0

detect_pm() {
	case "${NF_PM:-}" in
		opkg|apk) PM=$NF_PM; return ;;
	esac
	if command -v apk >/dev/null 2>&1; then PM=apk
	elif command -v opkg >/dev/null 2>&1; then PM=opkg
	else die "$(tr_ nopm 'Neither apk nor opkg found' 'Не найдены apk или opkg')"
	fi
}
check_tar_marker() {
	if [ -e "$ROOT/usr/share/nightfall/tar-managed" ] ||
	   [ -e "$ROOT/usr/share/nightfall/observer-bundled.sha256" ]; then
		die "$(tr_ tar 'Nightfall TAR installation detected. Back up /etc/nightfall-* and uninstall the TAR version first.' 'Обнаружена установка Nightfall из TAR. Сделайте резервную копию /etc/nightfall-* и сначала удалите TAR-версию.')"
	fi
}
pkg_installed() {
	if [ "$PM" = apk ]; then
		apk info -e "$1" >/dev/null 2>&1
	else
		opkg status "$1" 2>/dev/null | grep -q '^Status: .* installed$'
	fi
}
pkg_version() {
	if [ "$PM" = apk ]; then
		apk info -v "$1" 2>/dev/null | sed -n "s/^$1-//p" | head -n1
	else
		opkg status "$1" 2>/dev/null | sed -n 's/^Version: //p' | head -n1
	fi
}
download() { # url dest
	i=0
	while [ "$i" -lt 3 ]; do
		if command -v curl >/dev/null 2>&1; then
			curl -fsSL --connect-timeout "$TMO" --max-time "$((TMO * 4))" -o "$2" "$1" 2>/dev/null && return 0
			if command -v wget >/dev/null 2>&1; then
				wget -q -T "$TMO" -O "$2" "$1" 2>/dev/null && return 0
			fi
		elif command -v wget >/dev/null 2>&1; then
			wget -q -T "$TMO" -O "$2" "$1" 2>/dev/null && return 0
		else
			die "$(tr_ nodl 'Neither wget nor curl found' 'Не найдены wget или curl')"
		fi
		i=$((i + 1))
	done
	return 1
}
pkg_from_file() {
	printf '%s' "${1##*/}" | sed 's/\.ipk$//; s/\.apk$//; s/_.*$//; s/-[0-9].*$//'
}
ver_from_file() {
	printf '%s\n' "${1##*/}" | sed 's/\.ipk$//; s/\.apk$//' |
		sed -n 's/^.*[_-]\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*[A-Za-z0-9.~+-]*\).*/\1/p' | head -n1
}
ext_needed() { [ "$PM" = apk ] && printf '.apk' || printf '.ipk'; }

# Download assets of the first GitHub release containing SHA256SUMS and packages for our format.
fetch_release() {
	EXT=$(ext_needed)
	json="$WORK/releases.json"
	if [ "$RELEASE" = auto ] || [ "$RELEASE" = latest ]; then
		download "$RELAPI?per_page=20" "$json" ||
			die "$(tr_ dlrel 'Cannot fetch GitHub releases' 'Не удалось получить список релизов GitHub')"
	else
		download "$RELAPI/tags/$RELEASE" "$json" ||
			die "$(tr_ dlrel 'Cannot fetch release' 'Не удалось получить релиз') $RELEASE"
	fi
	mkdir -p "$WORK/files"
	# GitHub API may return minified single-line JSON; split fields onto lines.
	awk '{ gsub(/\},[[:space:]]*\{/, "}\n{"); gsub(/,[[:space:]]*"/, ",\n\""); print }' "$json" > "$WORK/releases.flat"
	awk -v ext="$EXT" '
		/"tag_name"[[:space:]]*:/ {
			t=$0; sub(/^.*"tag_name"[[:space:]]*:[[:space:]]*"/,"",t); sub(/".*$/,"",t); tag=t
		}
		/"browser_download_url"[[:space:]]*:/ {
			u=$0; sub(/^.*"browser_download_url"[[:space:]]*:[[:space:]]*"/,"",u); sub(/".*$/,"",u)
			f=u; sub(/^.*\//,"",f)
			if (f == "SHA256SUMS" || f == "manifest.json" ||
			    (f ~ ext "$" && f ~ /^(luci-theme-nightfall|luci-app-nightfall-monitor|nightfall-dns-observer|luci-i18n-nightfall)/)) {
				if (tag == "") tag = "@tag"
				if (!(tag in seen)) { order[++n] = tag; seen[tag] = 1 }
				assets[tag] = assets[tag] "\n" u "\t" f
			}
		}
		END {
			for (i=1; i<=n; i++) {
				t=order[i]
				if (index(assets[t], "\tSHA256SUMS") && assets[t] ~ ("luci-theme-nightfall[^ \t]*" ext "\t")) {
					print t
					printf "%s\n", assets[t]
					exit
				}
			}
		}
	' "$WORK/releases.flat" > "$WORK/release.assets"
	[ -s "$WORK/release.assets" ] || die "$(tr_ norel "No compatible $EXT release found on GitHub" "Не найден совместимый релиз с пакетами $EXT на GitHub")"
	tag=$(sed -n '1p' "$WORK/release.assets")
	printf '%s\n' "$tag" > "$WORK/release.tag"
	tail -n +2 "$WORK/release.assets" | while IFS="$(printf '\t')" read -r u f; do
		[ -n "$u" ] && [ -n "$f" ] || continue
		download "$u" "$WORK/files/$f" ||
			die "$(tr_ dlpkg 'Cannot download' 'Не удалось скачать') $f"
	done
	SUMS="$WORK/files/SHA256SUMS"
	[ -f "$SUMS" ] || die "$(tr_ nosums 'SHA256SUMS not found in release' 'В релизе нет SHA256SUMS')"
	SRCDIR="$WORK/files"
	RELEASE=$tag
}

prepare_source() {
	state downloading 10 "Проверяю источник пакетов"
	EXT=$(ext_needed)
	if [ -n "$DIR" ]; then
		SUMS=$WORK/SHA256SUMS
		[ -f "$DIR/SHA256SUMS" ] || die "$(tr_ nosums 'SHA256SUMS not found in' 'Не найден SHA256SUMS в') $DIR"
		cp "$DIR/SHA256SUMS" "$SUMS"
		SRCDIR=$DIR
	elif [ -n "$URL" ]; then
		SUMS=$WORK/SHA256SUMS
		download "$URL/SHA256SUMS" "$SUMS" ||
			die "$(tr_ dlsums 'Cannot download' 'Не удалось скачать') $URL/SHA256SUMS"
		SRCDIR=$WORK/files
		mkdir -p "$SRCDIR"
	else
		fetch_release
	fi
	: > "$WORK/selection"
	awk '{ sub(/^#.*/, ""); sub(/^\*/, "", $2); sub(/^\.\//, "", $2); if ($2 != "") print $1 "  " $2 }' "$SUMS" |
	while IFS= read -r line; do
		f=${line#*  }
		case "$f" in *"$EXT") ;; *) continue ;; esac
		is_nf_pkg "$(pkg_from_file "$f")" || continue
		printf '%s\n' "$f" >> "$WORK/selection"
	done
	[ -s "$WORK/selection" ] || die "$(tr_ nopkgs "No Nightfall $EXT packages in SHA256SUMS" "В SHA256SUMS нет пакетов Nightfall $EXT") ($PM)"
	# GitHub Releases may replace '~' with '.' in asset names while SHA256SUMS keeps '~'.
	while IFS= read -r f; do
		[ -n "$f" ] && [ ! -f "$SRCDIR/$f" ] || continue
		alt=$(printf '%s' "$f" | tr '~' '.')
		[ "$alt" != "$f" ] && [ -f "$SRCDIR/$alt" ] && mv "$SRCDIR/$alt" "$SRCDIR/$f" || :
	done < "$WORK/selection"
	if [ -n "$URL" ]; then
		while IFS= read -r f; do
			[ -n "$f" ] || continue
			download "$URL/$f" "$SRCDIR/$f" ||
				die "$(tr_ dlpkg 'Cannot download' 'Не удалось скачать') $f"
		done < "$WORK/selection"
	fi
	state verifying 30 "Проверяю SHA256"
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		[ -f "$SRCDIR/$f" ] || die "$(tr_ missing 'Package file not found' 'Файл пакета не найден'): $f"
		exp=$(awk -v n="$f" '{ sub(/^\*/, "", $2); sub(/^\.\//, "", $2); if ($2 == n) { print $1; exit } }' "$SUMS")
		[ -n "$exp" ] || die "$(tr_ nosum 'No SHA256 for' 'Нет SHA256 для') $f"
		act=$(sha256sum "$SRCDIR/$f" 2>/dev/null) || die "$(tr_ hash 'Cannot checksum' 'Не удалось вычислить SHA256'): $f"
		act=${act%% *}
		[ "$act" = "$exp" ] || die "$(tr_ badsum 'SHA256 mismatch for' 'Несовпадение SHA256 для') $f"
	done < "$WORK/selection"
	: > "$WORK/all.list"
	: > "$WORK/files.list"
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		path=$SRCDIR/$f
		printf '%s\n' "$path" >> "$WORK/all.list"
		p=$(pkg_from_file "$f")
		inst=$(pkg_version "$p")
		new=$(ver_from_file "$f")
		if [ "$FORCE" = 1 ] || [ "$inst" != "$new" ] || [ -z "$inst" ]; then
			printf '%s\n' "$path" >> "$WORK/files.list"
		fi
	done < "$WORK/selection"
}

newer_ver() { # returns 0 if $1 > $2; stable > prerelease, -test.N ordered numerically
	awk -v a="$1" -v b="$2" 'BEGIN {
		split(a,p,/[.-]/); split(b,q,/[.-]/)
		for (i=1; i<=3; i++) if (p[i]+0 != q[i]+0) exit !(p[i]+0 > q[i]+0)
		if (a ~ /^[0-9]+\.[0-9]+\.[0-9]+-test\.[0-9]+$/ && b ~ /^[0-9]+\.[0-9]+\.[0-9]+-test\.[0-9]+$/ && split(a,x,/-test\./)==2 && split(b,y,/-test\./)==2 && x[1]==y[1]) {
			sub(/^0+/, "", x[2]); sub(/^0+/, "", y[2]);
			if (length(x[2]) != length(y[2])) exit !(length(x[2]) > length(y[2]));
			exit !(("v" x[2]) > ("v" y[2]));
		}
		exit !(a !~ /-/ && b ~ /-/)
	}'
}

compare_versions() {
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		p=$(pkg_from_file "$f"); v=$(ver_from_file "$f")
		inst=$(pkg_version "$p"); [ -n "$inst" ] || inst='-'
		status=$(tr_ same 'up to date' 'актуально')
		if [ "$inst" = '-' ]; then status=$(tr_ new 'new' 'новый')
		elif [ "$inst" != "$v" ]; then
			if newer_ver "$v" "$inst"; then status=$(tr_ update 'update' 'обновление')
			else status=$(tr_ older 'different version' 'другая версия'); fi
		fi
		printf '  %-34s %-14s %s: %-14s %s\n' "$p" "$v" "$(tr_ installed 'installed' 'установлено')" "$inst" "$status"
	done < "$WORK/selection"
}

ui_check_json() {
	[ -f "$WORK/selection" ] || : > "$WORK/selection"
	inst=''; latest=''
	# Prefer the theme package version as the user-visible Nightfall version.
	p=luci-theme-nightfall
	inst=$(pkg_version "$p")
	[ -n "$inst" ] || { for p in $KNOWN_PKGS; do v=$(pkg_version "$p"); [ -n "$v" ] && { inst=$v; break; }; done; }
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		[ "$(pkg_from_file "$f")" = luci-theme-nightfall ] || continue
		latest=$(ver_from_file "$f")
	done < "$WORK/selection"
	[ -n "$latest" ] || latest=$(head -n1 "$WORK/selection" | while IFS= read -r f; do ver_from_file "$f"; done)
	new=0
	[ -n "$inst" ] && [ -n "$latest" ] && newer_ver "$latest" "$inst" && new=1
	printf '{"installed":"%s","latest":"%s","new":%s,"source":"%s"}\n' "$inst" "$latest" "$new" "${DIR:-${URL:-release:$RELEASE}}"
}

backup_configs() {
	ts=$(date +%Y%m%d-%H%M%S)
	BACKUP="$TMP/nightfall-preupdate-backup-$ts.tar.gz"
	base=${ROOT:-/}
	set --
	for f in "$ROOT"/etc/nightfall-* "$ROOT"/etc/config/nightfall_relay_names; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		rel=${f#"$ROOT"/}
		[ -n "$ROOT" ] || rel=${rel#/}
		set -- "$@" "$rel"
	done
	if [ "$#" -gt 0 ]; then
		( cd "$base" && tar -czf "$BACKUP" "$@" ) ||
			die "$(tr_ backupfail 'Cannot create config backup' 'Не удалось создать резервную копию настроек')"
		printf '%s: %s\n' "$(tr_ backup 'Backup' 'Резервная копия')" "$BACKUP"
		state checking 25 "Резервная копия сохранена"
	else
		BACKUP=
		say "$(tr_ nobackup 'No Nightfall configs to back up' 'Нет конфигураций Nightfall для копирования')"
	fi
}

dry_run() {
	state checking 40 "Проверяю план установки"
	if [ "$PM" = opkg ]; then
		out=$(opkg --noaction install "$@" 2>&1) || die "$(tr_ plan 'Dry-run failed' 'Проверка плана не удалась'): $out"
	else
		out=$(apk add --simulate --allow-untrusted "$@" 2>&1) || die "$(tr_ plan 'Dry-run failed' 'Проверка плана не удалась'): $out"
	fi
	printf '%s\n' "$out"
	bad=$(printf '%s\n' "$out" | awk '
		/^[[:space:]]*(\([0-9]+\/[0-9]+\)[[:space:]]*)?(Removing|Pruning|Deleting) / {
			line=$0
			sub(/^[[:space:]]*/, "", line)
			sub(/^\([0-9]+\/[0-9]+\)[[:space:]]*/, "", line)
			sub(/^(Removing package|Removing|Pruning|Deleting)[[:space:]]+/, "", line)
			split(line, a, /[ (]/)
			if (a[1] !~ /^(luci-theme-nightfall|luci-app-nightfall-monitor|nightfall-dns-observer|luci-i18n-nightfall)/) print a[1]
		}')
	[ -z "$bad" ] || die "$(tr_ removals 'Plan would remove unrelated packages' 'План удалит посторонние пакеты'): $(printf '%s' "$bad" | tr '\n' ' ')"
}

post_install() {
	state installing 90 "Очищаю кэш LuCI"
	rm -rf "$ROOT"/tmp/luci-indexcache.* "$ROOT"/tmp/luci-modulecache 2>/dev/null || :
	if [ -z "$ROOT" ]; then
		[ ! -x "$INITD/rpcd" ] || "$INITD/rpcd" reload 2>/dev/null || "$INITD/rpcd" restart 2>/dev/null || :
		if [ -x "$INITD/nightfall-collector" ]; then
			st=$("$INITD/nightfall-collector" status 2>&1) || st=$(tr_ stopped 'stopped or disabled' 'остановлен или отключён')
			printf '%s: %s\n' "$(tr_ collector 'Collector status' 'Статус сборщика')" "$st"
		fi
	fi
}

do_activate() {
	"$UCI" -q set luci.main.mediaurlbase=/luci-static/nightfall-dark &&
		"$UCI" -q commit luci ||
		die "$(tr_ activate 'Cannot activate Nightfall theme' 'Не удалось включить тему Nightfall')"
	state installing 95 "Тема Nightfall включена"
	say "$(tr_ activated 'Nightfall theme activated.' 'Тема Nightfall включена.')"
}

do_apps() {
	[ -x "$APPS_BIN" ] || die "$(tr_ appsbin 'Missing' 'Не найден') $APPS_BIN"
	"$APPS_BIN" enable ||
		die "$(tr_ appsfail 'Failed to enable DNS Observer / conntrack accounting' 'Не удалось включить DNS Observer / учёт соединений')"
	say "$(tr_ appsok 'DNS Observer and conntrack accounting enabled.' 'DNS Observer и учёт соединений включены.')"
}

verify_installed() {
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		p=$(pkg_from_file "$f"); want=$(ver_from_file "$f"); got=$(pkg_version "$p")
		[ -n "$got" ] || die "$(tr_ verifymissing 'Package not installed after update' 'Пакет не установлен после обновления'): $p"
		if [ -n "$want" ] && [ "$got" != "$want" ]; then
			wcore=$(printf '%s' "$want" | awk -F'[.~-]' '{ print $1"."$2"."$3 }')
			gcore=$(printf '%s' "$got" | awk -F'[.~-]' '{ print $1"."$2"."$3 }')
			[ "$wcore" = "$gcore" ] && continue
			printf '%s %s: %s %s, %s %s\n' "$(tr_ warn 'WARNING:' 'ВНИМАНИЕ:')" "$p" \
				"$(tr_ expected 'expected' 'ожидалось')" "$want" "$(tr_ got 'got' 'получено')" "$got"
		fi
	done < "$WORK/files.list"
}

detect_pm
if [ -z "$DIR$URL$RELEASE" ]; then
	if [ "$UI" = 1 ]; then
		if [ "$CHECK" = 1 ]; then
			ui_check_json
			exit 0
		fi
		state error 100 "$(tr_ nosource_ui 'Update source not set: /etc/nightfall-packages or uci nightfall.packages_url' 'Источник обновлений не задан: /etc/nightfall-packages или uci nightfall.packages_url')"
	fi
	die "$(tr_ source 'Specify --dir PATH or --url BASE_URL' 'Укажите --dir ПУТЬ или --url URL')"
fi

prepare_source

if [ "$CHECK" = 1 ]; then
	if [ "$UI" = 1 ]; then ui_check_json; else
		printf '%s: %s\n' "$(tr_ pm 'Package manager' 'Пакетный менеджер')" "$PM"
		printf 'Source: %s\n' "${DIR:-${URL:-release:$RELEASE}}"
		compare_versions
	fi
	exit 0
fi

if [ "$UI" = 1 ]; then
	mkdir "$LOCK" 2>/dev/null || { state error 100 "$(tr_ busy 'Update already running' 'Обновление уже выполняется')"; exit 1; }
	LOCKED=1
fi

if [ ! -s "$WORK/files.list" ]; then
	state done 100 "$(tr_ nodiff 'Already up to date.' 'Обновление не требуется.')"
	say "$(tr_ nodiff 'Already up to date.' 'Обновление не требуется.')"
	exit 0
fi

set --
while IFS= read -r f; do [ -n "$f" ] && set -- "$@" "$f"; done < "$WORK/files.list"
backup_configs
printf '%s:\n' "$(tr_ planhdr 'Upgrade plan' 'План обновления')"
dry_run "$@"
confirm "$(tr_ ask 'Install/upgrade these packages?' 'Установить/обновить эти пакеты?')"

state installing 65 "$(tr_ installing 'Installing packages' 'Устанавливаю пакеты')"
if [ "$PM" = opkg ]; then
	opkg install "$@" || die "$(tr_ installfail 'Package installation failed' 'Ошибка установки пакетов')"
else
	apk add --allow-untrusted "$@" || die "$(tr_ installfail 'Package installation failed' 'Ошибка установки пакетов')"
fi
verify_installed
post_install
[ "$ACTIVATE" = 0 ] || do_activate
[ "$APPS" = 0 ] || do_apps
state done 100 "$(tr_ done 'Update complete.' 'Обновление завершено.')"
say "$(tr_ done 'Nightfall packages updated. Refresh LuCI (Ctrl+F5).' 'Пакеты Nightfall обновлены. Обновите LuCI (Ctrl+F5).')"
