set -eu
EXT=$(blkid -L alpine3ds) || { echo "no partition labelled alpine3ds found"; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
echo "using $EXT"
umount "$EXT" 2>/dev/null || true
e2fsck -p "$EXT" || [ $? -eq 1 ]
tune2fs -O ^orphan_file "$EXT" >/dev/null
R=$(mktemp -d /var/tmp/3ds-upd.XXXXXX)
mount "$EXT" "$R"
cleanup() {
	for m in "$R/dev" "$R/proc" "$R"; do
		if mountpoint -q "$m"; then umount -R "$m"; fi
	done
}
trap cleanup EXIT
[ -f "$R/etc/alpine-release" ] || { echo "no Alpine install found here"; exit 1; }
mount --rbind /dev "$R/dev"
mount --make-rslave "$R/dev"
mount -t proc proc "$R/proc"
cp /etc/resolv.conf "$R/etc/resolv.conf"
cp "$HERE/keyboard3ds.c" "$R/tmp/"
curl -fL -o "$R/usr/local/bin/pfetch" https://raw.githubusercontent.com/dylanaraps/pfetch/master/pfetch
chmod +x "$R/usr/local/bin/pfetch"

QEMU_CPU=arm11mpcore chroot "$R" /usr/bin/env PATH=/usr/sbin:/usr/bin:/sbin:/bin /bin/sh -eu -c '
apk update
apk add --no-cache "$@" tmux nano htop networkmanager networkmanager-tui xsetroot
apk add --no-cache --virtual .build gcc make musl-dev linux-headers libx11-dev libxft-dev libxinerama-dev
gcc -Os -s -o /usr/local/bin/keyboard3ds /tmp/keyboard3ds.c
cd /tmp
wget -q https://dl.suckless.org/dwm/dwm-6.8.tar.gz
tar -xzf dwm-6.8.tar.gz
cd dwm-6.8
sed -i "s/monospace:size=10/monospace:size=6/g" config.def.h
make
install -m755 dwm /usr/local/bin/dwm
cd /
rm -rf /tmp/dwm-6.8 /tmp/dwm-6.8.tar.gz /tmp/keyboard3ds.c
apk del .build
rc-update add networkmanager default
' sh "$@"

cat > "$R/root/.xinitrc" <<'X'
killall keyboard3ds 2>/dev/null
sleep 1
keyboard3ds >/tmp/keyboard.log 2>&1 &
st -f monospace:size=6 &
exec dwm
X

cat > "$R/etc/profile.d/3ds.sh" <<'P'
if [ "$(tty)" = /dev/tty1 ] && [ -z "$DISPLAY" ]; then
	pidof keyboard3ds >/dev/null || keyboard3ds >/tmp/keyboard.log 2>&1 &
	clear
	pfetch
fi
P

cat > "$R/usr/local/bin/gui" <<'G'
if ! startx >/root/x.log 2>&1; then
	mv /etc/X11/xorg.conf.d/10-fb.conf /root/10-fb.rotate
	startx >/root/x-norotate.log 2>&1
	mv /root/10-fb.rotate /etc/X11/xorg.conf.d/10-fb.conf
fi
killall keyboard3ds 2>/dev/null
sleep 1
keyboard3ds >/tmp/keyboard.log 2>&1 &
G
chmod +x "$R/usr/local/bin/gui"
grep -q '::sysinit:/sbin/openrc default' "$R/etc/inittab" || sed -i '/openrc boot/a ::sysinit:/sbin/openrc default' "$R/etc/inittab"
sed -i 's|^tty1::.*|tty1::respawn:-/bin/sh|' "$R/etc/inittab"
sync
echo "DONE"
