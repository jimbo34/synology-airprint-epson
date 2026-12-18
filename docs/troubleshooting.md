# Troubleshooting: "job completed, nothing printed"

This is the full account of the decisive debugging session (2026-11-02). Kept in
detail because every wrong turn here was a plausible one.

## Symptom

- Photos/PDFs sent from iPhone/iPad via AirPrint: CUPS job status reaches
  **"completed"**, but the printer produces nothing.
- Text jobs via `lpr` print fine; the MacBook's own print dialog prints fine.
- A 10 MB photo job was processed but stopped at the "processing-to-stop" point;
  the printer showed no errors.

## The real fault — a missing driver library

`epson-escpr` (the raster→ESC/P-R engine) links against the SONAME **`libescpr.so.1`**,
but the NAS only had the versioned file `libescpr.so.1.0.0`:

- no `libescpr.so.1` symlink
- no `ld.so.cache` entry
- no `ldconfig` on this ARM NAS to rebuild one

So the engine died on startup with `cannot open shared object file: libescpr.so.1`,
and **0 bytes** of printer data were ever produced.

**Fix (one command, run once):**

```sh
sudo ln -sf /usr/lib/printer-driver-escpr/libescpr.so.1.0.0 \
            /usr/lib/printer-driver-escpr/libescpr.so.1
```

Verified: `epson-escpr` now prints its usage text instead of the library error, and
the wrapper produces ~30 MB of valid ESC/P-R instead of 0 bytes.

## Why it looked like "completed, but nothing printed"

The vendor wrapper starts the engine with `popen()` and closes it with `pclose()`
**without checking the exit status**. A dead engine still returns exit 0 → CUPS
reports the job *completed* → the printer gets nothing.

Diagnostic rule adopted instead of patching vendor code: **measure the ESC/P-R output
size.** 0 bytes = engine failed silently; ~30 MB = OK.

## Why the logs showed nothing

`cupsd.conf` declared `ErrorLog /tmp/cups_error.log`, but the running `cupsd` had
stdout/stderr pointed at `/dev/null` and no log file existed anywhere. Every failure
was silent. Restarting the service makes cupsd reopen the log per config:

```sh
sudo systemctl restart cups   # or the Synology equivalent; queued jobs survive
```

## Red herring: "No route to host"

`OSError: [Errno 113] No route to host` and `192.168.3.94 dev eth0 FAILED` in the
neighbour table pointed at a Wi-Fi/routing problem. The actual explanation was
simpler: **the printer had been switched off.** Once switched on, port 9100 became
reachable again. Lesson: check the physical state of the printer before investigating
network routing or changing CUPS configuration.

## Persistence (why the fix survives reboots)

1. The symlink lives in `/usr/lib/printer-driver-escpr/`, on the ext4 root volume
   (`/dev/md0`) — persistent. The only volatile storage is `/tmp` (tmpfs), and an
   *earlier workaround copy* of the library in `/tmp` is exactly why the problem
   recurred after a reboot before the fix moved it.
2. The driver was installed manually — no Synology package, no `/var/lib/dsm` entry —
   so no package manager, update, or boot script touches that directory.

**Boot guard** (`/usr/local/etc/rc.local`, mode 755, idempotent — verified by running
it twice):

```sh
#!/bin/sh
ln -sf /usr/lib/printer-driver-escpr/libescpr.so.1.0.0 /usr/lib/printer-driver-escpr/libescpr.so.1
```

## Lessons learned

1. Do not assume a completed CUPS job means the printer received data.
2. Identify the actual filter chain used by CUPS (`gstoraster`, not `pdftoraster`)
   rather than testing an unrelated filter manually.
3. Test PDF conversion, raster conversion and Epson conversion independently.
4. Check that temporary files actually exist before running diagnostic commands.
5. Compare PPD files before replacing them — the installed PPD carried seven custom
   AirPrint page-size instructions that a stock PPD would have removed.
6. Distinguish a driver problem from a printer that is physically switched off.
7. Test direct TCP printing (send the ESC/P-R file to port 9100 with a socket) to
   isolate the printer backend.
8. Verify the entire AirPrint process with a real iPhone print job, not just components.
