#!/bin/sh
# Back up everything that makes the ET-2710 AirPrint fix work on a Synology NAS.
# Run as root: sudo sh backup-airprint-config.sh [output.tar.gz]
#
# NOTE: keep the resulting tarball OFF the NAS (volume wipe takes it too).
set -e
OUT="${1:-/var/services/homes/user/airprint-et2710-backup-$(date +%Y%m%d).tar.gz}"

MEMBERS="
  etc/cups/ppd/ET-2710.ppd
  usr/lib/printer-driver-escpr
  usr/lib/cups/filter/epson-escpr
  usr/lib/cups/filter/epson-escpr-wrapper
  usr/local/etc/rc.local
  etc/cups/cupsd.conf
"

# Optional: rescue any original Epson PPDs stranded on volatile /tmp, if present.
for f in /tmp/ET-2710-escpr.ppd /tmp/ET-2710-clean.ppd; do
  [ -f "$f" ] && MEMBERS="$MEMBERS tmp/$(basename $f)"
done

tar czf "$OUT" --owner=0 --group=0 --numeric-owner $MEMBERS
ls -lh "$OUT"
