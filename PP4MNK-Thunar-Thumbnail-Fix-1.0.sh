#!/bin/bash
# PP4MNK Thunar Thumbnail Fix 1.0 — GPL-3.0-or-later
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo 'Run as root / Ejecutar como root'; exit 1; }
for c in apt-get dpkg-deb ldd xfconf-query thunar; do command -v "$c" >/dev/null || { echo "Missing: $c"; exit 1; }; done
[ "$(uname -m)" = x86_64 ] || exit 1
WORK=$(mktemp -d /tmp/pp4mnk-tumbler.XXXXXX)
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
apt-get download tumbler=4.20.0-1 tumbler-common=4.20.0-1 libtumbler-1-0t64=4.20.0-1
mkdir extracted
for p in *.deb; do dpkg-deb -x "$p" extracted; done
SRC="$WORK/extracted"
LIB=/usr/lib/x86_64-linux-gnu
BIN="$SRC$LIB/tumbler-1/tumblerd"
[ -x "$BIN" ]
while IFS= read -r -d '' f; do
  echo "Checking: $f"
  output=$(LD_LIBRARY_PATH="$SRC$LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ldd "$f" 2>&1) || { echo "$output"; exit 1; }
  if grep -q 'not found' <<< "$output"; then echo "$output"; exit 1; fi
done < <(find "$SRC$LIB" -type f \( -name '*.so*' -o -name tumblerd \) -print0)
# Preserve existing files; do not invoke Debian maintainer scripts.
mkdir -p "$LIB" /usr/share/dbus-1/services /etc/xdg
cp -an "$SRC$LIB/tumbler-1" "$LIB/"
cp -an "$SRC$LIB"/libtumbler-1.so* "$LIB/"
if [ -d "$SRC/etc/xdg/tumbler" ]; then cp -an "$SRC/etc/xdg/tumbler" /etc/xdg/; fi
cp -an "$SRC/usr/share/dbus-1/services/"org.xfce.Tumbler.*.service /usr/share/dbus-1/services/
ldconfig
xfconf-query -c thunar -p /misc-thumbnail-mode -n -t string -s THUNAR_THUMBNAIL_MODE_ALWAYS
mkdir -p "$HOME/.cache/thumbnails"
rm -rf -- "$HOME/.cache/thumbnails/fail"
pkill -x tumblerd 2>/dev/null || true
nohup "$LIB/tumbler-1/tumblerd" >/tmp/pp4mnk-tumbler.log 2>&1 </dev/null &
sleep 2
if ! pgrep -x tumblerd >/dev/null; then cat /tmp/pp4mnk-tumbler.log; exit 1; fi
echo 'Tumbler running / Tumbler activo.'
echo 'Close and reopen Thunar / Cierra y vuelve a abrir Thunar.'
echo 'Save your Puppy session / Guarda la sesión de Puppy.'
