# 3ds-alpine

Alpine Linux (armhf) in **dual boot** su **Old Nintendo 3DS (2011)** tramite Luma3DS e `firm_linux_loader`, mantenendo intatta la partizione FAT32 con i giochi.

## Stato del progetto
- **Funzionante:** boot in console/TUI su partizione ext4 dedicata (`alpine3ds`).
- **Sperimentale:** `dwm` / `gui` (il kernel `linux-3ds` e legacy, il supporto grafico/DRM e limitato).
- **Non supportato:** Wi-Fi nativo (nessun driver funzionante).

## Requisiti hardware e vincoli
- **Console:** Old Nintendo 3DS (2011)
- **CPU / RAM:** ARMv6 268 MHz, 128 MB RAM
- **Bootloader:** Luma3DS + `firm_linux_loader` (`linux-3ds`)
- **SD card:**
  - `sdX1` (FAT32): partizione 3DS / giochi
  - `sdX2` (ext4, label `alpine3ds`): rootfs Alpine Linux

## Contenuto della repository
- `mkrootfs.sh` - script per preparare il rootfs Alpine armhf
- `update.sh` - script di aggiornamento
- `keyboard3ds.c` - utility in C per il mapping dei tasti della 3DS

## Utilizzo
1. Prepara le partizioni sulla SD (FAT32 per 3DS + ext4 per Linux).
2. Usa gli script presenti nel repository per popolare la partizione ext4.
3. Avvia la console tenendo premuto **START** e lancia `firm_linux_loader`.
4. **Importante:** chiudi sempre Alpine con `poweroff` prima di spegnere o estrarre la SD, per evitare corruzioni del journal ext4.

## Troubleshooting

### VFS: Unable to mount root fs on unknown-block(254,2)
Di solito succede quando la partizione ext4 (`alpine3ds`) ha il journal sporco (`needs_recovery`) dopo uno spegnimento brusco, oppure quando il lettore SD viene ri-enumerato dal PC (es. da `/dev/sdb` a `/dev/sdc`).

1. Controlla come e vista la scheda SD in questo momento:

    lsblk -f

2. Smonta la partizione ext4 ed esegui `e2fsck`:

    sudo umount /dev/sdX2 2>/dev/null || true
    sudo e2fsck -fy /dev/sdX2

3. (Opzionale) Rimuovi `metadata_csum_seed` per maggiore compatibilita con kernel vecchi:

    sudo tune2fs -O ^metadata_csum_seed /dev/sdX2 2>&1 || true
    sudo e2fsck -pf /dev/sdX2
    sync

4. Smonta e spegni in modo pulito il lettore SD prima di estrarla:

    sudo umount /dev/sdX1 /dev/sdX2 2>/dev/null || true
    sudo udisksctl power-off -b /dev/sdX

### sdb bloccato / errore durante umount o power-off
Se stacchi la SD o l'adattatore senza smontarla prima, il PC puo mantenere un device fantasma (`sdb`) e riassegnare la scheda come `sdc`. Lavora sempre sul device mostrato da `lsblk -f`.

### dwm / gui non parte
Il kernel `linux-3ds` usato sulla Old 3DS e legacy e il supporto grafico/DRM e molto limitato. La modalita **console/TUI** e il percorso stabile.

## Licenza
Rilasciato sotto licenza [MIT](LICENSE).
