# 3ds-alpine

Alpine Linux (armhf) in **dual boot** on an **Old Nintendo 3DS (2011)** using Luma3DS and [firm_linux_loader](https://github.com/linux-3ds/firm_linux_loader), keeping the native FAT32 partition with games intact.

![Alpine Linux armhf pfetch on Old 3DS](assets/3ds-alpine.jpg)

## Project Status
- **Working:** boot to console/TUI on a dedicated ext4 partition (`alpine3ds`).
- **Experimental:** `dwm` / `gui` (the `linux-3ds` kernel is legacy and graphics/DRM support is limited).
- **Not supported:** native Wi-Fi (no working drivers).

## Hardware Requirements & Constraints
- **Console:** Old Nintendo 3DS (2011)
- **CPU / RAM:** ARMv6 268 MHz, 128 MB RAM
- **Bootloader:** Luma3DS + [firm_linux_loader](https://github.com/linux-3ds/firm_linux_loader) ([linux-3ds](https://github.com/linux-3ds))
- **SD card:**
  - `sdX1` (FAT32): 3DS / games partition
  - `sdX2` (ext4, label `alpine3ds`): Alpine Linux rootfs

## Repository Contents
- `mkrootfs.sh` - script to build the Alpine armhf rootfs
- `update.sh` - update script
- `keyboard3ds.c` - C utility for mapping 3DS buttons

## Usage
1. Prepare the partitions on the SD card (FAT32 for 3DS + ext4 for Linux).
2. Use the scripts in this repository to populate the ext4 partition.
3. Boot the console while holding **START** and launch `firm_linux_loader`.
4. **Important:** always shut down Alpine with `poweroff` before turning off the console or removing the SD card, to avoid ext4 journal corruption.

## Troubleshooting

### VFS: Unable to mount root fs on unknown-block(254,2)
This usually happens when the ext4 partition (`alpine3ds`) has a dirty journal (`needs_recovery`) after an improper shutdown, or when the SD card reader gets re-enumerated by your PC (e.g., from `/dev/sdX` to `/dev/sdY`).

1. Check how the SD card is currently detected:

    lsblk -f

2. Unmount the ext4 partition and run `e2fsck`:

    sudo umount /dev/sdX2 2>/dev/null || true
    sudo e2fsck -fy /dev/sdX2

3. (Optional) Disable `metadata_csum_seed` for better compatibility with older kernels:

    sudo tune2fs -O ^metadata_csum_seed /dev/sdX2 2>&1 || true
    sudo e2fsck -pf /dev/sdX2
    sync

4. Cleanly unmount and power off the SD card reader before removing it:

    sudo umount /dev/sdX1 /dev/sdX2 2>/dev/null || true
    sudo udisksctl power-off -b /dev/sdX

### Device stuck / error during umount or power-off
If you unplug the SD card or adapter without unmounting it first, the PC may keep a ghost device (`sdX`) and reassign the card to a new letter (`sdY`). Always work on the device shown by `lsblk -f`.

### dwm / gui does not start
The `linux-3ds` kernel used on the Old 3DS is legacy and graphics/DRM support is very limited. **Console/TUI** mode is the stable path.

## Credits
- [linux-3ds](https://github.com/linux-3ds)  kernel and bootloader tooling for Nintendo 3DS.
- [firm_linux_loader](https://github.com/linux-3ds/firm_linux_loader)  `.firm` payload used to boot Linux via Luma3DS.
- [Alpine Linux](https://alpinelinux.org/)  lightweight `armhf` rootfs.

## License
Released under the [MIT License](LICENSE).
