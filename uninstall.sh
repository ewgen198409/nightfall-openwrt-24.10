#!/bin/sh
# Nightfall package uninstaller (OpenWrt 24.10 opkg / 25.12 apk, busybox sh).
#
#   sh uninstall.sh [--theme-only] [--wipe] [--yes]
#
# By default: restore DNS and default theme, stop Nightfall services, remove
# Nightfall packages, and keep /etc/nightfall-* settings for a future reinstall.
#   --theme-only   restore the default theme only, keep packages and files
#   --wipe         also remove /etc/nightfall-* and /etc/config/nightfall_relay_names
#   --yes          skip confirmation
#   -h, --help     this help
#
# Test overrides: NF_ROOT, NF_PM, NF_UCI, NF_INITD, NF_APPS_BIN, NF_RELAY_BIN.

set -eu

ROOT=${NF_ROOT:-}
UCI=${NF_UCI:-uci}
INITD=${NF_INITD:-/etc/init.d}
APPS_BIN=${NF_APPS_BIN:-/usr/libexec/nightfall-apps}
APPS_PREV=${NF_APPS_PREV:-$ROOT/etc/nightfall-apps.prev}
RELAY_BIN=${NF_RELAY_BIN:-/usr/libexec/nightfall-relay-names-setup}
LANGUAGE=en
case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
	ru|ru_*|ru.*) LANGUAGE=ru ;;
esac

tr_() { [ "$LANGUAGE" = ru ] && { printf '%s' "$3"; return; }; printf '%s' "$2"; }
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

THEME_ONLY=0; WIPE=0; YES=0
for a in "$@"; do
	case "$a" in
		--theme-only) THEME_ONLY=1 ;;
		--wipe) WIPE=1 ;;
		--yes) YES=1 ;;
		-h|--help)
			cat <<EOT
Nightfall package uninstaller
  --theme-only   restore default LuCI theme only
  --wipe         also remove /etc/nightfall-* settings and data
  --yes          skip confirmation
  -h, --help     this help
EOT
			exit 0 ;;
		*) die "$(tr_ opt 'Unknown option' 'Неизвестный параметр'): $a (--help)" ;;
	esac
done

detect_pm() {
	case "${NF_PM:-}" in
		opkg|apk) PM=$NF_PM; return ;;
	esac
	if command -v apk >/dev/null 2>&1; then PM=apk
	elif command -v opkg >/dev/null 2>&1; then PM=opkg
	else die "$(tr_ nopm 'Neither apk nor opkg found' 'Не найдены apk или opkg')"
	fi
}

pkg_installed() {
	if [ "$PM" = apk ]; then
		apk info -e "$1" >/dev/null 2>&1
	else
		opkg status "$1" 2>/dev/null | grep -q '^Status: .* installed$'
	fi
}

installed_packages() {
	# Remove dependents before their parents so opkg/apk need no --force-depends.
	for p in luci-i18n-nightfall-monitor-zh-cn luci-i18n-nightfall-zh-cn \
	         luci-app-nightfall-monitor luci-theme-nightfall nightfall-dns-observer; do
		pkg_installed "$p" && printf '%s\n' "$p"
	done
}

check_tar_marker() {
	if [ -e "$ROOT/usr/share/nightfall/tar-managed" ] ||
	   [ -e "$ROOT/usr/share/nightfall/observer-bundled.sha256" ]; then
		die "$(tr_ tar 'Nightfall TAR installation detected. Remove the TAR version with its own uninstaller first.' 'Обнаружена установка Nightfall из TAR. Сначала удалите TAR-версию её собственным скриптом удаления.')"
	fi
}

restore_dns() {
	[ -e "$APPS_PREV" ] || return 0
	[ -x "$APPS_BIN" ] || { die "$(tr_ nodnsbin 'Missing' 'Не найден') $APPS_BIN"; return 1; }
	[ "$("$APPS_BIN" dns-restore-version 2>/dev/null)" = 1 ] || {
		die "$(tr_ dnsver 'Update Nightfall before uninstalling to restore DNS settings safely.' 'Обновите Nightfall перед удалением, чтобы безопасно восстановить настройки DNS.')"
		return 1
	}
	res=$("$APPS_BIN" disable 2>/dev/null) || res=
	[ "$res" = '{"ok":true}' ] || {
		die "$(tr_ dnsfail 'Failed to restore dnsmasq settings. Files kept.' 'Не удалось восстановить настройки dnsmasq. Файлы сохранены.')"
		return 1
	}
	say "$(tr_ dnsok 'dnsmasq settings restored.' 'Настройки dnsmasq восстановлены.')"
}

disable_relay() {
	[ -x "$RELAY_BIN" ] || return 0
	[ -e "$ROOT/etc/config/nightfall_relay_names" ] || "$UCI" -q get rpcd.nightfall_relay_names >/dev/null 2>&1 || return 0
	"$RELAY_BIN" disable ||
		die "$(tr_ relayfail 'Failed to revoke Relay name credentials. Uninstall stopped.' 'Не удалось отозвать учётные данные Relay. Удаление остановлено.')"
}

restore_theme() {
	command -v "$UCI" >/dev/null 2>&1 || return 0
	cur=$("$UCI" -q get luci.main.mediaurlbase || :)
	case "$cur" in
		*[Nn]ightfall*|"")
			if [ -d "$ROOT/www/luci-static/bootstrap" ]; then
				new=/luci-static/bootstrap
			else
				new=$("$UCI" -q show luci.themes | grep -v -i nightfall | sed -n "s/.*='\(\/luci-static\/[^']*\)'.*/\1/p" | head -n1)
			fi
			if [ -n "$new" ]; then
				"$UCI" set luci.main.mediaurlbase="$new" && "$UCI" commit luci &&
					say "$(tr_ themeok 'Theme restored to' 'Тема переключена на') $new"
			else
				say "$(tr_ themenone 'No other theme found; select one in LuCI.' 'Другую тему не нашлось, выберите её в LuCI.')"
			fi ;;
		*) say "$(tr_ themekeep 'Current theme is not Nightfall, keeping' 'Текущая тема не Nightfall, не меняю') ($cur)" ;;
	esac
}

stop_collector() {
	[ -z "$ROOT" ] || return 0
	if [ -x "$INITD/nightfall-collector" ]; then
		"$INITD/nightfall-collector" stop 2>/dev/null || :
		"$INITD/nightfall-collector" disable 2>/dev/null || :
	fi
	for p in /proc/[0-9]*; do
		pid=${p#/proc/}; [ "$pid" = "$$" ] && continue
		cmd=$( { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null )
		case "$cmd" in
			'/bin/sh /usr/libexec/nightfall-collector '*|'sh /usr/libexec/nightfall-collector '*|\
			'/bin/sh /usr/libexec/nightfall-bot '*|'sh /usr/libexec/nightfall-bot '*|\
			'/usr/sbin/nightfall-dns-observer '*) kill "$pid" 2>/dev/null || : ;;
		esac
	done
}

clear_caches() {
	rm -rf "$ROOT"/tmp/luci-indexcache.* "$ROOT"/tmp/luci-modulecache 2>/dev/null || :
	if [ -z "$ROOT" ]; then
		[ ! -x "$INITD/rpcd" ] || "$INITD/rpcd" reload 2>/dev/null || "$INITD/rpcd" restart 2>/dev/null || :
	fi
}

detect_pm
check_tar_marker
restore_theme
[ "$THEME_ONLY" = 0 ] || {
	say "$(tr_ onlytheme 'Theme restored; packages and files kept. Run without --theme-only to remove Nightfall.' 'Тема восстановлена, пакеты и файлы сохранены. Для удаления запустите без --theme-only.')"
	exit 0
}

PKGS=
for p in $(installed_packages); do PKGS="$PKGS ${p}"; done
if [ -z "$PKGS" ]; then
	if [ "$WIPE" = 1 ]; then
		for f in "$ROOT"/etc/nightfall-* "$ROOT"/etc/config/nightfall_relay_names; do
			[ -e "$f" ] || [ -L "$f" ] || continue
			rm -rf "$f"
		done
		rm -rf "$ROOT/tmp/nightfall" "$ROOT/tmp/nightfall-dns.log"
	fi
	clear_caches
	say "$(tr_ nopkgs 'No installed Nightfall packages found.' 'Установленные пакеты Nightfall не найдены.')"
	exit 0
fi

printf '%s\n' "$(tr_ removehdr 'Packages to remove' 'Пакеты для удаления'):"
for p in $PKGS; do printf '  %s\n' "$p"; done
if [ "$WIPE" = 1 ]; then
	say "$(tr_ wipehint 'Settings and data in /etc/nightfall-* will also be removed.' 'Настройки и данные /etc/nightfall-* также будут удалены.')"
else
	say "$(tr_ keephint 'Settings in /etc/nightfall-* will be kept.' 'Настройки /etc/nightfall-* будут сохранены.')"
fi
confirm "$(tr_ ask 'Remove Nightfall?' 'Удалить Nightfall?')"

# Restore DNS and Relay credentials before removing their helpers.
restore_dns
disable_relay
stop_collector

if [ "$PM" = opkg ]; then
	# shellcheck disable=SC2086
	opkg remove $PKGS || die "$(tr_ removefail 'Package removal failed' 'Ошибка удаления пакетов')"
else
	# shellcheck disable=SC2086
	apk del $PKGS || die "$(tr_ removefail 'Package removal failed' 'Ошибка удаления пакетов')"
fi

if [ "$WIPE" = 1 ]; then
	for f in "$ROOT"/etc/nightfall-* "$ROOT"/etc/config/nightfall_relay_names; do
		[ -e "$f" ] || [ -L "$f" ] || continue
		rm -rf "$f"
	done
	rm -rf "$ROOT/tmp/nightfall" "$ROOT/tmp/nightfall-dns.log"
fi
clear_caches

left=$(find "$ROOT/www" "$ROOT/usr" "$ROOT/etc" "$ROOT/tmp" \( -name '*[Nn]ightfall*' \) 2>/dev/null |
	grep -v '^'"$ROOT"'/etc/nightfall-' | head -n 20)
if [ -n "$left" ]; then
	say "$(tr_ leftwarn 'Some Nightfall files remain:' 'Остались файлы Nightfall:'):"
	printf '%s\n' "$left"
else
	say "$(tr_ removed 'Nightfall files removed.' 'Файлы Nightfall удалены.')"
fi
if [ "$WIPE" = 0 ]; then
	keep=$(ls "$ROOT"/etc/nightfall-* 2>/dev/null | head -n 30)
	[ -z "$keep" ] || say "$(tr_ kept 'Your settings and data were kept in /etc/nightfall-* (use --wipe to delete).' 'Ваши настройки и данные сохранены в /etc/nightfall-* (удалить: --wipe).')"
fi
say "$(tr_ done 'Done. Refresh LuCI (Ctrl+F5) and sign in again if needed.' 'Готово. Обновите LuCI (Ctrl+F5), при необходимости войдите заново.')"
