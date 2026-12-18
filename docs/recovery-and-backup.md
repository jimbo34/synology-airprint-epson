# Recovery and backup

The driver layer was installed manually (no `.spk` exists to reinstall), so recovery
depends on a backup of the working files.

## What the backup contains

`airprint-et2710-backup-*.tar.gz` (132 KB), created with:

```sh
sudo tar czf BACKUP.tar.gz --owner=0 --group=0 --numeric-owner \
  etc/cups/ppd/ET-2710.ppd \
  usr/lib/printer-driver-escpr \
  usr/lib/cups/filter/epson-escpr \
  usr/lib/cups/filter/epson-escpr-wrapper \
  usr/local/etc/rc.local \
  etc/cups/cupsd.conf
```

It contains everything that makes the fix work:

- the installed PPD (`/etc/cups/ppd/ET-2710.ppd`, with the seven custom AirPrint
  page sizes)
- the driver library (`libescpr.so.1.0.0`) and the `libescpr.so.1` symlink source
- the `epson-escpr` and `epson-escpr-wrapper` binaries
- the `rc.local` boot guard
- `cupsd.conf`

The original backup also rescued the two original Epson PPDs that were stranded on
volatile `/tmp` (`/tmp/ET-2710-escpr.ppd`, `/tmp/ET-2710-clean.ppd`) — they would
otherwise have been lost on the next reboot.

## Restore

```sh
sudo sh /var/services/homes/user/restore-et2710-airprint.sh [path/to/backup.tar.gz]
```

Idempotent — safe to run any number of times (verified with a clean no-op pass on
the live system). It:

1. restores driver files **only if missing**
2. re-creates the critical `libescpr.so.1` SONAME symlink (always)
3. restores the `rc.local` boot guard **only if missing**
4. restores the installed PPD **only if missing**
5. verifies: `epson-escpr` loads, queue `ET-2710` exists

## Limitations

- Covers recovery of the **driver layer** only.
- A full factory reset of the NAS additionally requires recreating the CUPS queue
  itself (device URI `socket://PRINTER_IP:9100` + PPD).
- For a from-scratch install, the original Epson driver tarball from Epson's site is
  the cleaner source; after installation, apply the symlink fix and back it up again.
- Keep a copy of the backup tarball **off the NAS** (the backup lives in the NAS home
  directory by default — a volume wipe takes it too).
