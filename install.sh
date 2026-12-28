#!/bin/sh
# Nightfall package installer (OpenWrt 24.10 opkg / 25.12 apk, busybox sh).
#
#   sh install.sh --dir /path/to/dist/packages [--yes] [--activate] [--apps]
#   sh install.sh --url https://host/packages [--yes] [--activate] [--apps]
#   wget -qO- https://host/install.sh | sh -s -- --url https://host/packages
#
# Only verified local packages are installed; no remote scripts are executed.
# Test overrides: NF_ROOT, NF_TMP, NF_PM, NF_PKG_DIR, NF_PKG_URL, NF_UCI,
# NF_INITD, NF_APPS_BIN, NF_DL_TIMEOUT.

set -eu

ROOT=${NF_ROOT:-}
TMP=${NF_TMP:-/tmp}
TMO=${NF_DL_TIMEOUT:-15}
REPO=${NF_REPO:-ewgen198409/nightfall-openwrt-24.10}
RELAPI=${NF_RELAPI:-https://api.github.com/repos/$REPO/releases}
UCI=${NF_UCI:-uci}
INITD=${NF_INITD:-/etc/init.d}
APPS_BIN=${NF_APPS_BIN:-/usr/libexec/nightfall-apps}
LANGUAGE=en
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
	ru|ru_*|ru.*) LANGUAGE=ru ;;
esac

tr_() { # key, en, ru
	[ "$LANGUAGE" = ru ] && { printf '%s' "$3"; return; }
	printf '%s' "$2"
}
die() { printf '%s %s\n' "$(tr_ err 'ERROR:' 'ОШИБКА:')" "$1" >&2; exit 1; }
say() { printf '%s\n' "$1"; }
confirm() {
	[ "$YES" = 1 ] && return 0
	printf '%s [y/N] ' "$1"
	IFS= read -r ans || ans=
	case "$ans" in
		y|Y|yes|YES) return 0 ;;
		*) die "$(tr_ cancel 'Cancelled.' 'Отменено.')" ;;
	esac
}

is_nf_pkg() {
	case "$1" in
		luci-theme-nightfall|luci-app-nightfall-monitor|nightfall-dns-observer|luci-i18n-nightfall-*) return 0 ;;
	esac
	return 1
}
usage() {
	cat <<EOT
Nightfall package installer
  --dir PATH       local package directory containing SHA256SUMS and *.ipk/*.apk
  --url BASE_URL   HTTP base URL with SHA256SUMS and packages
  --release [TAG]  GitHub release assets (default: latest compatible release)
  --check          show package manager and available/installed packages
  --yes            skip confirmation
  --activate       set luci.main.mediaurlbase=/luci-static/nightfall-dark
  --apps           enable DNS Observer / conntrack accounting via nightfall-apps enable
  -h, --help       this help
EOT
}

DIR=${NF_PKG_DIR:-}
URL=${NF_PKG_URL:-}
RELEASE=${NF_RELEASE:-}
YES=0; ACTIVATE=0; APPS=0; CHECK=0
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
		--yes) YES=1 ;;
		--activate) ACTIVATE=1 ;;
		--apps) APPS=1 ;;
		-h|--help) usage; exit 0 ;;
		*) die "$(tr_ opt 'Unknown option' 'Неизвестный параметр'): $1 (--help)" ;;
	esac
	shift
done
[ -n "$DIR$URL$RELEASE" ] || {
	[ -d dist/packages ] && DIR=dist/packages
}
[ -n "$DIR$URL$RELEASE" ] || RELEASE=auto

WORK=$(mktemp -d "${TMP}/nightfall-install.XXXXXX") || exit 1
trap 'rm -rf "$WORK"' EXIT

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

# Fetch SHA256SUMS (and packages for --url / --release) into $WORK/files.
prepare_source() {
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
		case "$f" in
			*"$EXT") ;;
			*) continue ;;
		esac
		is_nf_pkg "$(pkg_from_file "$f")" || continue
		printf '%s\n' "$f" >> "$WORK/selection"
	done
	[ -s "$WORK/selection" ] || die "$(tr_ nopkgs "No Nightfall $EXT packages in SHA256SUMS" "В SHA256SUMS нет пакетов Nightfall $EXT")" " ($PM)"
	# GitHub Releases may replace '~' with '.' in asset names while SHA256SUMS keeps '~'.
	while IFS= read -r f; do
		[ -n "$f" ] && [ ! -f "$SRCDIR/$f" ] || continue
		alt=$(printf '%s' "$f" | tr '~' '.')
		[ "$alt" != "$f" ] && [ -f "$SRCDIR/$alt" ] && mv "$SRCDIR/$alt" "$SRCDIR/$f" || :
	done < "$WORK/selection"
	# Download remote packages listed in SHA256SUMS.
	if [ -n "$URL" ]; then
		while IFS= read -r f; do
			[ -n "$f" ] || continue
			download "$URL/$f" "$SRCDIR/$f" ||
				die "$(tr_ dlpkg 'Cannot download' 'Не удалось скачать') $f"
		done < "$WORK/selection"
	fi
	# Verify every selected package against SHA256SUMS.
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		[ -f "$SRCDIR/$f" ] || die "$(tr_ missing 'Package file not found' 'Файл пакета не найден'): $f"
		exp=$(awk -v n="$f" '{ sub(/^\*/, "", $2); sub(/^\.\//, "", $2); if ($2 == n) { print $1; exit } }' "$SUMS")
		[ -n "$exp" ] || die "$(tr_ nosum 'No SHA256 for' 'Нет SHA256 для') $f"
		act=$(sha256sum "$SRCDIR/$f" 2>/dev/null) || die "$(tr_ hash 'Cannot checksum' 'Не удалось вычислить SHA256'): $f"
		act=${act%% *}
		[ "$act" = "$exp" ] || die "$(tr_ badsum 'SHA256 mismatch for' 'Несовпадение SHA256 для') $f"
	done < "$WORK/selection"
	: > "$WORK/files.list"
	while IFS= read -r f; do
		[ -n "$f" ] && printf '%s\n' "$SRCDIR/$f" >> "$WORK/files.list"
	done < "$WORK/selection"
}

show_check() {
	printf '%s: %s\n' "$(tr_ pm 'Package manager' 'Пакетный менеджер')" "$PM"
	printf 'Source: %s\n' "${DIR:-${URL:-release:$RELEASE}}"
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		p=$(pkg_from_file "$f"); v=$(ver_from_file "$f")
		inst=$(pkg_version "$p")
		[ -n "$inst" ] || inst='-'
		printf '  %-34s %-14s %s: %s\n' "$p" "$v" "$(tr_ installed 'installed' 'установлено')" "$inst"
	done < "$WORK/selection"
}

dry_run() {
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

save_update_source() {
	f="$ROOT/etc/nightfall-packages"
	if [ -n "$URL" ]; then
		printf '%s\n' "$URL" > "$f"
	elif [ -n "$DIR" ]; then
		case "$DIR" in
			/*) printf '%s\n' "$DIR" > "$f" ;;
			*) return 0 ;;
		esac
	elif [ -n "$RELEASE" ]; then
		[ "$RELEASE" = auto ] || [ "$RELEASE" = latest ] && RELEASE=auto
		printf 'release:%s\n' "$RELEASE" > "$f"
	else
		return 0
	fi
	say "$(tr_ source_saved 'Update source saved to' 'Источник обновлений сохранён в') $f"
}

post_install() {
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
	say "$(tr_ activated 'Nightfall theme activated.' 'Тема Nightfall включена.')"
}

do_apps() {
	[ -x "$APPS_BIN" ] || die "$(tr_ appsbin 'Missing' 'Не найден') $APPS_BIN"
	"$APPS_BIN" enable ||
		die "$(tr_ appsfail 'Failed to enable DNS Observer / conntrack accounting' 'Не удалось включить DNS Observer / учёт соединений')"
	say "$(tr_ appsok 'DNS Observer and conntrack accounting enabled.' 'DNS Observer и учёт соединений включены.')"
}

detect_pm
check_tar_marker
prepare_source

if [ "$CHECK" = 1 ]; then
	show_check
	exit 0
fi

set --
while IFS= read -r f; do [ -n "$f" ] && set -- "$@" "$f"; done < "$WORK/files.list"
[ "$#" -gt 0 ] || die "$(tr_ nopkgs 'No packages selected' 'Пакеты не выбраны')"

printf '%s:\n' "$(tr_ planhdr 'Installation plan' 'План установки')"
dry_run "$@"
confirm "$(tr_ ask 'Install these packages?' 'Установить эти пакеты?')"

if [ "$PM" = opkg ]; then
	opkg install "$@" || die "$(tr_ installfail 'Package installation failed' 'Ошибка установки пакетов')"
else
	apk add --allow-untrusted "$@" || die "$(tr_ installfail 'Package installation failed' 'Ошибка установки пакетов')"
fi
post_install
save_update_source
[ "$ACTIVATE" = 0 ] || do_activate
[ "$APPS" = 0 ] || do_apps
say "$(tr_ done 'Nightfall packages installed. Refresh LuCI (Ctrl+F5).' 'Пакеты Nightfall установлены. Обновите LuCI (Ctrl+F5).')"
