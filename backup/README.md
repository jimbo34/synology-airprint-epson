# Backup tarball

`airprint-et2710-backup-20261102.tar.gz` (134,450 bytes) — the backup created during
the November 2026 debugging session. Contains everything that makes the AirPrint
fix work, captured as root with `--owner=0 --group=0 --numeric-owner`:

| Member | Size | Purpose |
|---|---|---|
| `etc/cups/ppd/ET-2710.ppd` | 128,414 B | Installed PPD (custom AirPrint page sizes) |
| `tmp/ET-2710-escpr.ppd` | 128,041 B | Original driver-bundled PPD (baseline) |
| `tmp/ET-2710-clean.ppd` | 103,179 B | Localized "clean" PPD variant |
| `usr/lib/printer-driver-escpr/libescpr.so.1` | 0 B | SONAME symlink |
| `usr/lib/printer-driver-escpr/libescpr.so.1.0.0` | 113,004 B | ESC/P-R engine library |
| `usr/lib/cups/filter/epson-escpr` | 28,488 B | Conversion engine |
| `usr/lib/cups/filter/epson-escpr-wrapper` | 9,804 B | Vendor wrapper |
| `usr/local/etc/rc.local` | 333 B | Boot guard (re-creates the symlink) |
| `etc/cups/cupsd.conf` | 328 B | CUPS config (ErrorLog directive) |

Secret scan: no passwords/tokens in the conf/rc files.

## Usage

Restore (idempotent, only fills gaps + always re-creates the symlink):

```sh
sudo sh ../scripts/restore-et2710-airprint.sh airprint-et2710-backup-20261102.tar.gz
```

Create a fresh backup: `sudo sh ../scripts/backup-airprint-config.sh`.

**Keep a copy off the NAS** — the original lives in the NAS home directory and a
volume wipe takes it too.