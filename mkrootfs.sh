set -eu
[ $# -eq 2 ] || { echo "usage: sudo sh mkrootfs.sh /dev/sdX1 /dev/sdX2"; exit 1; }
FAT=$1
EXT=$2
[ "$(blkid -o value -s TYPE "$FAT")" = vfat ] || { echo "$FAT is not FAT32"; exit 1; }
[ "$(blkid -o value -s TYPE "$EXT")" = ext4 ] || { echo "$EXT is not ext4"; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d /var/tmp/3ds.XXXXXX)
R=$W/rootfs
mkdir "$R" "$W/fat" "$W/ext" "$W/dl"

cleanup() {
	for m in "$R/dev" "$R/proc" "$W/fat" "$W/ext"; do
		if mountpoint -q "$m"; then umount -R "$m"; fi
	done
}
trap cleanup EXIT

A=https://dl-cdn.alpinelinux.org/alpine/latest-stable
F=$(curl -fsSL $A/releases/armhf/latest-releases.yaml | grep -o 'alpine-minirootfs-[0-9.]*-armhf.tar.gz' | head -n1)
curl -fL -o "$W/dl/root.tar.gz" "$A/releases/armhf/$F"
G=https://github.com/linux-3ds
for u in linux/releases/download/latest/zImage \
	linux/releases/download/latest/nintendo3ds_ctr.dtb \
	arm9linuxfw/releases/download/latest/arm9linuxfw.bin \
	firm_linux_loader/releases/download/latest/firm_linux_loader.firm; do
	curl -fL -o "$W/dl/${u##*/}" "$G/$u"
done

D=$W/dl/nintendo3ds_ctr.dtb
fdtput -t s "$D" /chosen bootargs "keep_bootcon fbcon=rotate:1 fbcon=font:VGA8x8 root=/dev/vda2 rootfstype=ext4 rootwait rw rdinit=/no"
fdtput -d "$D" /chosen linux,initrd-start
fdtput -d "$D" /chosen linux,initrd-end

tar -xzpf "$W/dl/root.tar.gz" -C "$R"
cp /etc/resolv.conf "$R/etc/resolv.conf"
printf '%s\n' $A/main $A/community > "$R/etc/apk/repositories"
mount --rbind /dev "$R/dev"
mount --make-rslave "$R/dev"
mount -t proc proc "$R/proc"

QEMU_CPU=arm11mpcore chroot "$R" /bin/sh -eu <<'CHROOT'
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
apk update
apk add --no-cache openrc eudev udev-init-scripts udev-init-scripts-openrc \
	fastfetch tmux xorg-server xinit xf86-video-fbdev xf86-input-libinput \
	dwm st font-dejavu
for s in devfs udev udev-trigger udev-settle; do rc-update add $s sysinit; done
for s in hostname bootmisc; do rc-update add $s boot; done
echo 3ds > /etc/hostname
CHROOT

mkdir -p "$R/etc/X11/xorg.conf.d"
cat > "$R/etc/X11/xorg.conf.d/10-fb.conf" <<'X'
Section "Device"
	Identifier "fb"
	Driver "fbdev"
	Option "fbdev" "/dev/fb0"
	Option "Rotate" "CW"
EndSection
X

cat > "$R/root/.xinitrc" <<'X'
st -e sh -c 'fastfetch --logo small; exec sh' &
exec dwm
X

cat > "$R/usr/local/bin/start3ds" <<'S'
export HOME=/root TERM=linux
cd /root
clear
fastfetch --logo small
sleep 15
sleep 2
if ! startx > /root/x.log 2>&1; then
	mv /etc/X11/xorg.conf.d/10-fb.conf /root/10-fb.rotate
	startx > /root/x-norotate.log 2>&1
	mv /root/10-fb.rotate /etc/X11/xorg.conf.d/10-fb.conf
fi
exec tmux new-session 'fastfetch --logo small; exec sh'
S

cat > "$R/etc/inittab" <<'I'
::sysinit:/sbin/openrc sysinit
::sysinit:/sbin/openrc boot
tty1::respawn:/bin/sh /usr/local/bin/start3ds
::shutdown:/sbin/openrc shutdown
I

cleanup
umount "$FAT" 2>/dev/null || true
umount "$EXT" 2>/dev/null || true
mount "$EXT" "$W/ext"
cp -a "$R/." "$W/ext/"
mount "$FAT" "$W/fat"
mkdir -p "$W/fat/linux" "$W/fat/luma/payloads"
cp "$W/dl/zImage" "$D" "$W/dl/arm9linuxfw.bin" "$W/fat/linux/"
cp "$W/dl/firm_linux_loader.firm" "$W/fat/luma/payloads/"
sync
echo "DONE: unmount and eject the SD card"
