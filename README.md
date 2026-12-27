# Alpine Linux on the Nintendo 3DS (Old)

Alpine armhf on the SD card, dual booted through Luma3DS. The Nintendo system is left in place.
Kernel and loader come from https://github.com/linux-3ds

## Requirements
3DS with Luma3DS, a Linux PC, an SD card with `sda1` FAT32 (3DS) and `sda2` ext4 (16 GB).
Arch packages: `curl dtc qemu-user-static qemu-user-static-binfmt`

## Install
Check the SD card device name with `lsblk` first.

    sudo sh mkrootfs.sh /dev/sda1 /dev/sda2
    sudo sh update.sh

Boot: hold START at power on, then pick `firm_linux_loader`. Always shut down with `poweroff`.

## Packages
There is no networking on the 3DS under Linux, so install from the PC:

    sudo sh update.sh python3

## Button keyboard
| Button | Action |
|---|---|
| Up/Down | pick a character (top right corner) |
| Left/Right | jump by 5 |
| L/R | change character group |
| A | type |
| B | backspace |
| X | Tab |
| Y | space |
| START | Enter |
| SELECT + arrows | history and cursor |
| SELECT + B | Ctrl+C |
| SELECT + X | new terminal (dwm) |
| SELECT + L/R | switch window (dwm) |
| SELECT + START | close window (dwm) |
| SELECT + Y | quit dwm |

`gui` starts dwm (experimental). The selected character shows in the bar.
`nmtui` is installed, but there is no Wi-Fi driver, so it cannot connect.

## Status
Tested on a 3DS: boot and fastfetch. Not tested yet: button keyboard, dwm, pfetch, htop.

## Notes
- wlroots needs DRM, so dwl needs a newer kernel.
- If you shrink the FAT32 partition with `fatresize`, run `fsck.fat -n` afterwards and make sure the filesystem is not larger than the partition. It happened to us. Back up before touching partitions.
- The Alpine image is taken from `latest-stable`.
- If boot stops at `unable to mount root fs` after writing the card from a PC, run `e2fsck -f` on the Linux partition, then `tune2fs -O ^orphan_file`. This fixed it for us.
