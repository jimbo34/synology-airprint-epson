#!/bin/sh
# Restore/verify the ET-2710 AirPrint driver configuration on this Synology NAS.
# Idempotent: safe to run any number of times.
# Usage: sudo sh restore-et2710-airprint.sh [backup.tar.gz]
set -e
BACKUP="${1:-/var/services/homes/user/airprint-et2710-backup-20261102.tar.gz}"

[ -f "$BACKUP" ] || { echo "ERROR: backup not found: $BACKUP" >&2; exit 1; }

# 1. Driver files (only if missing)
if [ ! -f /usr/lib/printer-driver-escpr/libescpr.so.1.0.0 ]; then
  echo "Driver files missing - restoring from backup..."
  tar xzf "$BACKUP" -C / usr/lib/printer-driver-escpr \
    usr/lib/cups/filter/epson-escpr usr/lib/cups/filter/epson-escpr-wrapper
  chmod 755 /usr/lib/cups/filter/epson-escpr /usr/lib/cups/filter/epson-escpr-wrapper
fi

# 2. The critical fix: SONAME symlink
ln -sf /usr/lib/printer-driver-escpr/libescpr.so.1.0.0 /usr/lib/printer-driver-escpr/libescpr.so.1

# 3. Boot guard
[ -f /usr/local/etc/rc.local ] || tar xzf "$BACKUP" -C / usr/local/etc/rc.local
chmod 755 /usr/local/etc/rc.local

# 4. Installed PPD (only if missing)
if [ ! -f /etc/cups/ppd/ET-2710.ppd ]; then
  echo "PPD missing - restoring..."
  tar xzf "$BACKUP" -C / etc/cups/ppd/ET-2710.ppd
fi

# 5. Verify
echo "--- verification ---"
/usr/lib/cups/filter/epson-escpr 2>&1 | head -1
lpstat -p ET-2710 2>&1 || echo "WARNING: queue ET-2710 not found - must be recreated"
echo "OK - driver configuration restored/verified"
