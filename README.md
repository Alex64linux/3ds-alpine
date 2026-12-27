# 3ds-alpine

Alpine Linux (armhf) in **dual boot** on an **Old Nintendo 3DS (2011)** using Luma3DS and [firm_linux_loader](https://github.com/linux-3ds/firm_linux_loader), keeping the native FAT32 partition with games intact.

| Alpine (`pfetch`) | Luma3DS Chainloader |
| :---: | :---: |
| <img src="assets/3ds-alpine.jpg" alt="Alpine Linux armhf pfetch on Old 3DS" width="340"> | <img src="assets/3ds-boot-firmandgodmod9.jpg" alt="Luma3DS chainloader with GodMode9 and firm_linux_loader" width="340"> |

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

## Installation

> **Warning:** Double-check target block devices with `lsblk -f` before running `parted`, `mkfs.ext4`, or `sudo` commands. Partitioning or formatting the wrong disk can wipe your PC/SSD.

### Prerequisites
- Old Nintendo 3DS (2011) with Luma3DS (B9S) installed.
- `firm_linux_loader` payload (`linux.firm` / `firm_linux_loader.firm`) from [firm_linux_loader](https://github.com/linux-3ds/firm_linux_loader).
- An SD card with enough free space for your FAT32 3DS data plus a dedicated `ext4` partition (label `alpine3ds`).

### Linux (recommended)
1. Plug in the SD card and identify the device name (never guess):

    lsblk -f

2. Back up your FAT32 3DS files to a safe local folder before touching partitions.
3. Resize the FAT32 partition (`sdX1`) if needed and create the `ext4` partition (`sdX2`) labeled `alpine3ds` using `gparted` or `parted` + `mkfs.ext4 -L alpine3ds /dev/sdX2`.
4. Copy `firm_linux_loader` into Luma3DS payloads on `sdX1` (for example `/luma/payloads/`).
5. Run `mkrootfs.sh` from this repository to populate `sdX2` with the Alpine `armhf` rootfs.
6. Safely unmount and power off the SD card reader:

    sudo umount /dev/sdX1 /dev/sdX2 2>/dev/null || true
    sudo udisksctl power-off -b /dev/sdX

7. Insert the SD card into the 3DS, hold **START** on boot, and launch `firm_linux_loader`.

### Windows
1. Back up all files from the SD card to your PC.
2. Use a partition manager (such as MiniTool Partition Wizard or a Linux live USB/VM with USB passthrough) to keep the FAT32 3DS partition and create a second `ext4` partition labeled `alpine3ds` (native Windows tools cannot format `ext4` properly).
3. Copy `firm_linux_loader` to `/luma/payloads/` on the FAT32 partition.
4. Populate the `ext4` rootfs using a WSL2/Linux environment with the SD partition passed through (or via a Linux VM), then safely eject the SD card from the system tray.
5. Boot the 3DS holding **START** and launch `firm_linux_loader`.

### macOS
1. Back up your FAT32 3DS files to your Mac.
2. Place `firm_linux_loader` in `/luma/payloads/` on the FAT32 partition.
3. Because macOS does not format `ext4` natively, create/populate the `alpine3ds` `ext4` partition using a Linux VM (with USB/SD passthrough) or `e2fsprogs`/Linux tools, then unmount via Disk Utility or `diskutil eject /dev/diskN`.
4. Boot the 3DS holding **START** and launch `firm_linux_loader`.

### Early boot static / OpenRC logs
During the first few seconds after launching `firm_linux_loader`, both screens typically show static/noise before the kernel console and OpenRC logs appear.

| Early Boot Noise | OpenRC + On-Screen Keyboard |
| :---: | :---: |
| <img src="assets/firstsecondsboot3ds1.jpg" alt="Initial framebuffer noise during early boot" width="340"> | <img src="assets/openrcboot3ds.jpg" alt="OpenRC boot logs and on-screen keyboard on Old 3DS" width="340"> |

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

### Script Dependencies & Notes
- `mkrootfs.sh`: builds the Alpine `armhf` rootfs (verify exact `root` / `chroot` / `qemu-user` requirements in the script before running).
- `update.sh`: updates packages/rootfs state (verify expected environment variables or mount paths).
- `keyboard3ds.c`: C utility for mapping 3DS buttons (verify build flags and target headers/toolchain).

## Contributing

Contributions, bug reports, ideas, and pull requests are welcome.

## Credits
- [linux-3ds](https://github.com/linux-3ds)  kernel and bootloader tooling for Nintendo 3DS.
- [firm_linux_loader](https://github.com/linux-3ds/firm_linux_loader)  `.firm` payload used to boot Linux via Luma3DS.
- [Alpine Linux](https://alpinelinux.org/)  lightweight `armhf` rootfs.

## License
Released under the [MIT License](LICENSE).
