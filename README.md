# Synology NAS as an AirPrint server — Epson EcoTank ET-2710

This repository documents a working setup: a Synology NAS runs CUPS and serves an
Epson EcoTank **ET-2710** (a non-AirPrint printer) to Apple devices over AirPrint,
converting jobs to Epson **ESC/P-R** and sending them to the printer over TCP 9100.

**Status: WORKING** — verified end-to-end with a real iPhone AirPrint photo job
(November 2026). See `docs/` for the full troubleshooting story and recovery procedure.

## The problem this setup solves (the 60-second version)

- iPhone/iPad print jobs arrive at CUPS, show status **"completed"** — and nothing prints.
- Text jobs via `lpr` and jobs from a MacBook print fine.

**Root cause:** the Epson ESC/P-R driver was installed manually (no Synology `.spk`).
The install copied `libescpr.so.1.0.0` but never created the `libescpr.so.1` SONAME
symlink, and this ARM NAS has no `ldconfig`. The conversion engine died on startup
(`cannot open shared object file: libescpr.so.1`) and produced **0 bytes** — while the
vendor wrapper swallows the failure (it calls `pclose()` without checking the exit
status), so CUPS still reported the job as *completed*.

**Fix:** one symlink + a boot guard:

```sh
sudo ln -sf /usr/lib/printer-driver-escpr/libescpr.so.1.0.0 \
            /usr/lib/printer-driver-escpr/libescpr.so.1
```

Two red herrings documented here because they cost hours:
1. **"The printer is not responding" / "No route to host"** — the printer was simply
   switched off / asleep. Check the physical state before touching CUPS.
2. **No log output** — `cupsd.conf` had `ErrorLog /tmp/cups_error.log` but the running
   `cupsd` had stdout/stderr pointed at `/dev/null`. Restarting cupsd made logging real.

## Environment

| Component | Details |
|---|---|
| Print server | Synology NAS (ARM), CUPS 2.0.3, Ethernet |
| Printer | Epson EcoTank ET-2710, Wi-Fi, TCP 9100 |
| Driver | Epson ESC/P-R 1.7.17 (manually installed), `epson-escpr` + `epson-escpr-wrapper` |
| Clients | iPhone / iPad via AirPrint |

## Repository contents

| Path | What it is |
|---|---|
| `docs/project-document.md` | The structured project document: architecture, findings, verification checklist, lessons learned |
| `docs/troubleshooting.md` | The full root-cause story: why jobs "completed" but printed nothing |
| `docs/recovery-and-backup.md` | Backup + restore procedure (driver layer) |
| `scripts/restore-et2710-airprint.sh` | Idempotent restore/verify script (run as root on the NAS) |
| `scripts/backup-airprint-config.sh` | Creates the backup tarball of everything that makes the fix work |
| `scripts/rc.local` | Boot guard: re-creates the `libescpr.so.1` symlink at every boot |
| `cups/ET-2710.ppd` | The live working PPD (vendored) — see `cups/README.md` for its one AirPrint customization |
| `backup/` | The November backup tarball (134 KB) + README — restore source for the recovery script |
| `debugging-log/` | The two original LLM debugging sessions, exported verbatim (appendix) |

## Recovery / quickstart (on the NAS)

```sh
# after a reboot, volume wipe, or NAS migration — one command:
sudo sh /var/services/homes/user/restore-et2710-airprint.sh
```

It restores driver files, the PPD and the boot guard **only if missing**, re-creates
the SONAME symlink, and verifies that `epson-escpr` loads and the `ET-2710` queue exists.

## Honest limitations

This repository records the **working configuration and the troubleshooting process** —
it is not yet a complete automated installation guide. Still to be documented for a
from-scratch install on another NAS:

- Exact CUPS installation and configuration procedure
- Epson ESC/P-R driver installation procedure
- AirPrint service discovery / advertisement configuration
- Firewall and network settings
- Printer queue creation (device URI `socket://PRINTER_IP:9100` + PPD)
- Compatibility with other Synology ARM architectures and DSM versions

A full factory reset also requires recreating the CUPS queue itself; the backup +
restore script covers the *driver layer* only.

## Debugging provenance

The setup was diagnosed across two extended LLM-assisted sessions (Unsloth Studio).
The raw sessions are kept as appendices in `debugging-log/` — they contain the
false leads, the dead ends, and the evidence trail, which is deliberately preserved.
