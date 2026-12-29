#!/bin/sh
# Offline sandbox tests for install.sh / install-update.sh / uninstall.sh.
# Uses fake opkg/apk/uci/init helpers; never touches the host package manager.
set -eu
SRC=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin" "$WORK/root/etc" "$WORK/root/usr/share/nightfall" "$WORK/root/tmp" \
         "$WORK/initd" "$WORK/pkgs" "$WORK/tmp"

cat > "$WORK/bin/opkg" <<'EOT'
#!/bin/sh
printf 'opkg %s\n' "$*" >> "$CALLS"
case "$1" in
  status)
    p=$2
    if grep -Fxq "$p" "$INSTALLED"; then
      printf 'Package: %s\nVersion: 26.1.1~old\nStatus: install ok installed\n' "$p"
    fi ;;
  --noaction)
    shift
    if [ "${NF_FAKE_REMOVE:-0}" = 1 ]; then
      printf 'Removing package curl (123)\n'
    fi
    for a in "$@"; do printf 'Installing %s to root...\n' "$(basename "$a")"; done ;;
  install)
    shift
    for a in "$@"; do
      b=$(basename "$a")
      p=${b%%_*}
      grep -Fxq "$p" "$INSTALLED" || printf '%s\n' "$p" >> "$INSTALLED"
    done ;;
  remove)
    shift
    for p in "$@"; do
      sed -i "/^$(printf '%s' "$p" | sed 's/[.[\*^$]/\\&/g')$/d" "$INSTALLED"
    done ;;
esac
exit 0
EOT
cat > "$WORK/bin/apk" <<'EOT'
#!/bin/sh
printf 'apk %s\n' "$*" >> "$CALLS"
case "$1" in
  info)
    if [ "$2" = -e ]; then grep -Fxq "$3" "$INSTALLED"; else
      p=${2%-*}; printf '%s-26.1.1~old\n' "$p"
    fi ;;
  add)
    shift
    while [ "$#" -gt 0 ]; do case "$1" in --*) shift ;; *) break ;; esac; done
    if [ "${NF_FAKE_REMOVE:-0}" = 1 ]; then printf '(1/2) Pruning curl\n'; fi
    for a in "$@"; do
      b=$(basename "$a"); p=${b%%-[0-9]*}
      grep -Fxq "$p" "$INSTALLED" || printf '%s\n' "$p" >> "$INSTALLED"
    done ;;
  del)
    shift
    for p in "$@"; do sed -i "/^$p$/d" "$INSTALLED"; done ;;
esac
exit 0
EOT
cat > "$WORK/bin/uci" <<'EOT'
#!/bin/sh
printf 'uci %s\n' "$*" >> "$CALLS"
CFG="$UCICFG"
case "$*" in
  *' show luci.themes'*) printf "luci.themes.Bootstrap='/luci-static/bootstrap'\n" ;;
  *' get luci.main.mediaurlbase'*) cat "$THEMEFILE" ;;
  *' set luci.main.mediaurlbase='*)
    for a in "$@"; do case "$a" in luci.main.mediaurlbase=*) val=${a#*=} ;; esac; done
    printf '%s\n' "$val" > "$THEMEFILE" ;;
esac
exit 0
EOT
cat > "$WORK/initd/rpcd" <<'EOT'
#!/bin/sh
printf 'rpcd %s\n' "$*" >> "$CALLS"
EOT
cat > "$WORK/initd/nightfall-collector" <<'EOT'
#!/bin/sh
printf 'collector %s\n' "$*" >> "$CALLS"
[ "$1" = status ] && echo running
EOT
cat > "$WORK/nightfall-apps" <<'EOT'
#!/bin/sh
printf 'apps %s\n' "$*" >> "$CALLS"
[ "$1" = dns-restore-version ] && echo 1
[ "$1" = enable ] || [ "$1" = disable ] && echo '{"ok":true}'
EOT
cat > "$WORK/nightfall-relay-names-setup" <<'EOT'
#!/bin/sh
printf 'relay %s\n' "$*" >> "$CALLS"
EOT
chmod 755 "$WORK"/bin/* "$WORK"/initd/* "$WORK"/nightfall-apps "$WORK"/nightfall-relay-names-setup

# Create fake packages and SHA256SUMS (both ipk and apk for PM coverage).
: > "$WORK/installed"
printf '/luci-static/bootstrap\n' > "$WORK/theme"
for f in luci-theme-nightfall_26.362.27380~abc_all.ipk \
         luci-app-nightfall-monitor_26.362.27380~abc_all.ipk \
         nightfall-dns-observer_1.0.0-r2_x86_64.ipk; do
  printf 'payload:%s\n' "$f" > "$WORK/pkgs/$f"
done
for f in luci-theme-nightfall-26.362.27380~abc_all.apk \
         luci-app-nightfall-monitor-26.362.27380~abc_all.apk \
         nightfall-dns-observer-1.0.0-r2_aarch64.apk; do
  printf 'payload:%s\n' "$f" > "$WORK/pkgs/$f"
done
( cd "$WORK/pkgs" && sha256sum *.ipk *.apk > SHA256SUMS )

export CALLS="$WORK/calls.log" INSTALLED="$WORK/installed" UCICFG="$WORK/uci.cfg" THEMEFILE="$WORK/theme"
export PATH="$WORK/bin:$PATH"
ENV="NF_ROOT=$WORK/root NF_TMP=$WORK/tmp NF_UCI=$WORK/bin/uci NF_INITD=$WORK/initd NF_APPS_BIN=$WORK/nightfall-apps NF_RELAY_BIN=$WORK/nightfall-relay-names-setup NF_PKG_DIR=$WORK/pkgs"

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
check() { "$@" || fail "$*"; }
grepq() { grep -q "$1" "$2" || fail "expected '$1' in $2"; }
notgrepq() { if grep -q "$1" "$2"; then fail "unexpected '$1' in $2"; fi; }

# 1. Install with opkg: plan dry-run, install, no theme change by default.
: > "$CALLS"
env $ENV NF_PM=opkg sh "$SRC/install.sh" --yes > "$WORK/out1"
grepq 'opkg --noaction install' "$CALLS"
grepq 'opkg install' "$CALLS"
notgrepq 'uci set luci.main.mediaurlbase' "$CALLS"
notgrepq 'apps enable' "$CALLS"

# 2. Tampered checksum must be rejected before installing anything.
: > "$CALLS"
cp "$WORK/pkgs/SHA256SUMS" "$WORK/bad.sums"
sed -i '1s/^[0-9a-f]*/0000000000000000000000000000000000000000000000000000000000000000/' "$WORK/bad.sums"
cp "$WORK/pkgs/SHA256SUMS" "$WORK/good.sums"
cp "$WORK/bad.sums" "$WORK/pkgs/SHA256SUMS"
if env $ENV NF_PM=opkg sh "$SRC/install.sh" --yes >/dev/null 2>&1; then fail 'tampered SHA256SUMS accepted'; fi
notgrepq 'opkg install' "$CALLS"
cp "$WORK/good.sums" "$WORK/pkgs/SHA256SUMS"

# 3. Unrelated package removal in plan must abort.
: > "$CALLS"
if env NF_FAKE_REMOVE=1 $ENV NF_PM=opkg sh "$SRC/install.sh" --yes >/dev/null 2>&1; then fail 'unrelated removal accepted'; fi
notgrepq '^opkg install' "$CALLS"

# 4. apk install path.
: > "$CALLS"
env $ENV NF_PM=apk sh "$SRC/install.sh" --yes --activate > "$WORK/out4"
grepq 'apk add --allow-untrusted' "$CALLS"
grepq 'uci -q set luci.main.mediaurlbase=/luci-static/nightfall-dark' "$CALLS"

# 5. Updater: creates config backup and upgrades packages.
: > "$CALLS"
printf 't=1\n' > "$WORK/root/etc/nightfall-prefs.json"
env $ENV NF_PM=opkg sh "$SRC/install-update.sh" --yes --force > "$WORK/out5"
if ! grep -q 'Backup:' "$WORK/out5" && ! grep -q 'Резервная копия:' "$WORK/out5"; then fail 'config backup not reported'; fi
ls "$WORK/tmp"/nightfall-preupdate-backup-*.tar.gz >/dev/null || fail 'config backup missing'
grepq 'opkg install' "$CALLS"

# 6. rpcd entry point: only status|start|run|check; arbitrary flags rejected.
: > "$CALLS"
cp "$SRC/install-update.sh" "$WORK/bin/nightfall-update"; chmod 755 "$WORK/bin/nightfall-update"
env $ENV NF_PM=opkg "$WORK/bin/nightfall-update" status > "$WORK/status.json"
grepq '"state"' "$WORK/status.json"
if env $ENV NF_PM=opkg "$WORK/bin/nightfall-update" --yes >/dev/null 2>&1; then fail 'rpcd accepted arbitrary flag'; fi

# 7. Uninstall --theme-only: restores theme, removes no packages.
printf '/luci-static/nightfall-dark\n' > "$WORK/theme"
: > "$CALLS"
env $ENV NF_PM=opkg sh "$SRC/uninstall.sh" --theme-only --yes > "$WORK/out7"
if ! grep -q 'uci set luci.main.mediaurlbase=/luci-static/bootstrap' "$CALLS" &&
   ! grep -q 'uci -q set luci.main.mediaurlbase=/luci-static/bootstrap' "$CALLS"; then
  fail 'theme not restored'
fi
notgrepq 'opkg remove' "$CALLS"

# 8. Uninstall: DNS restore happens before package removal; configs kept unless --wipe.
printf 'logqueries=\nlogfacility=\n' > "$WORK/root/etc/nightfall-apps.prev"
printf '/luci-static/nightfall-dark\n' > "$WORK/theme"
: > "$CALLS"
env $ENV NF_PM=opkg sh "$SRC/uninstall.sh" --yes > "$WORK/out8"
grepq 'apps dns-restore-version' "$CALLS"
grepq 'apps disable' "$CALLS"
grepq 'opkg remove' "$CALLS"
first=$(awk '/apps disable/{print NR; exit}' "$CALLS")
second=$(awk '/opkg remove/{print NR; exit}' "$CALLS")
[ -n "$first" ] && [ -n "$second" ] && [ "$first" -lt "$second" ] || fail 'DNS restore was not called before package removal'
[ -f "$WORK/root/etc/nightfall-prefs.json" ] || fail 'config removed without --wipe'
[ ! -f "$WORK/root/etc/nightfall-apps.prev" ] || : # nightfall-apps disable removed it

# 9. Uninstall --wipe removes configs.
env $ENV NF_PM=opkg sh "$SRC/uninstall.sh" --wipe --yes > "$WORK/out9"
[ ! -f "$WORK/root/etc/nightfall-prefs.json" ] || fail '--wipe left configs'

# 10. Install records the update source; UI update check returns valid JSON.
: > "$CALLS"
env $ENV NF_PM=opkg sh "$SRC/install.sh" --yes > /dev/null
grep -Fxq "$WORK/pkgs" "$WORK/root/etc/nightfall-packages" || fail 'update source not saved'
printf '{"state":"done","pct":100,"msg":"ok"}\n' > "$WORK/tmp/nightfall-update.status"
env $ENV NF_PM=opkg NF_UCI=false "$WORK/bin/nightfall-update" check > "$WORK/ui.json"
grep -q '"latest":"' "$WORK/ui.json" || fail 'UI check did not return valid JSON'
grep -q '"state":"done","pct":100' "$WORK/tmp/nightfall-update.status" || fail 'UI check overwrote update status'

# 11. GitHub release mode via fake wget. BusyBox sh prefers its built-in wget
# applet over PATH, so this block runs only under a non-BusyBox shell.
box=$(basename "$(readlink "/proc/$$/exe" 2>/dev/null || echo sh)")
if [ "$box" != busybox ]; then
mkdir -p "$WORK/assets"
cp "$WORK/pkgs"/* "$WORK/assets/"
cat > "$WORK/bin/wget" <<'WGET'
#!/bin/sh
dest=; url=
while [ "$#" -gt 0 ]; do
  case "$1" in
    -O|-o) dest=$2; shift 2 ;;
    -T|--connect-timeout|--max-time) shift 2 ;;
    -q|-f|-s|-S|-L) shift ;;
    *) url=$1; shift ;;
  esac
done
case "$url" in
  *releases*) cat "$FAKE_RELEASES_JSON" > "$dest" ;;
  */assets/*) f=${url##*/}; [ -f "$FAKE_ASSETS/$f" ] && cat "$FAKE_ASSETS/$f" > "$dest" || exit 1 ;;
  *) exit 1 ;;
esac
WGET
chmod 755 "$WORK/bin/wget"
cp "$WORK/bin/wget" "$WORK/bin/curl"; chmod 755 "$WORK/bin/curl"
for f in luci-theme-nightfall_2.0_all.ipk luci-app-nightfall-monitor_2.0_all.ipk nightfall-dns-observer_1.0.0-r2_x86_64.ipk luci-theme-nightfall-9.9_all.apk; do
  printf 'v2:%s\n' "$f" > "$WORK/assets/$f"
done
( cd "$WORK/assets" && sha256sum \
    luci-theme-nightfall_2.0_all.ipk \
    luci-app-nightfall-monitor_2.0_all.ipk \
    nightfall-dns-observer_1.0.0-r2_x86_64.ipk \
    luci-theme-nightfall-9.9_all.apk > SHA256SUMS )
cat > "$WORK/releases.json" <<'EOT'
[
  {"tag_name":"v9.9-25.12","assets":[
    {"browser_download_url":"http://assets.invalid/assets/SHA256SUMS"},
    {"browser_download_url":"http://assets.invalid/assets/luci-theme-nightfall-9.9_all.apk"}
  ]},
  {"tag_name":"v2.0-24.10","assets":[
    {"browser_download_url":"http://assets.invalid/assets/SHA256SUMS"},
    {"browser_download_url":"http://assets.invalid/assets/luci-theme-nightfall_2.0_all.ipk"},
    {"browser_download_url":"http://assets.invalid/assets/luci-app-nightfall-monitor_2.0_all.ipk"},
    {"browser_download_url":"http://assets.invalid/assets/nightfall-dns-observer_1.0.0-r2_x86_64.ipk"},
    {"browser_download_url":"http://assets.invalid/assets/luci-theme-nightfall-9.9_all.apk"}
  ]}
]
EOT
# GitHub API can return minified single-line JSON; keep it minified in this test.
tr -d '\n' < "$WORK/releases.json" > "$WORK/releases.min.json"
mv "$WORK/releases.min.json" "$WORK/releases.json"
: > "$CALLS"
env -u NF_PKG_DIR -u NF_PKG_URL NF_ROOT="$WORK/root" NF_TMP="$WORK/tmp" NF_PM=opkg \
    NF_RELAPI=http://api.invalid/repos/x/releases NF_RELEASE=auto \
    FAKE_RELEASES_JSON="$WORK/releases.json" FAKE_ASSETS="$WORK/assets" \
    sh "$SRC/install.sh" --yes > "$WORK/out11"
grepq 'opkg install' "$CALLS"
grepq 'luci-theme-nightfall_2.0_all.ipk' "$CALLS"
notgrepq '\.apk' "$CALLS"
grep -Fxq 'release:v2.0-24.10' "$WORK/root/etc/nightfall-packages" || fail 'release source not saved'
fi

# 12. Shell syntax for every delivered script.
for f in install.sh install-update.sh uninstall.sh build-packages.sh; do
  sh -n "$SRC/$f" || fail "syntax error in $f"
done

echo 'Package installer / updater / uninstaller tests: all passed.'
