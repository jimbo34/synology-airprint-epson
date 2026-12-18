> Structured project document, written during the debugging sessions and kept verbatim.
> Later sections (persistence, backup/restore) were appended on the NAS; see
> `docs/recovery-and-backup.md` and `docs/troubleshooting.md` for those.

# Synology NAS AirPrint Server – Epson EcoTank ET-2710

## Project overview

This project documents how to use a Synology NAS as an AirPrint print server for an Epson EcoTank ET-2710 Wi-Fi printer.

The ET-2710 does not provide native AirPrint support in this setup. The Synology NAS runs CUPS (Common UNIX Printing System), receives print jobs from Apple devices and converts them into Epson ESC/P-R printer data.

**Final result: Working.**

- iPhone can discover the printer through AirPrint.
- iPhone photographs print successfully.
- The Synology NAS processes print jobs.
- The Epson ESC/P-R driver generates valid printer output.
- The NAS communicates with the printer over TCP port 9100.

## 1. Hardware and software

### Hardware

| Component | Details |
|---|---|
| Print server | Synology NAS |
| Printer | Epson EcoTank ET-2710 |
| Client | iPhone |
| NAS network connection | Ethernet |
| Printer network connection | Wi-Fi |
| Network | Local LAN |

### Software

| Component | Details |
|---|---|
| Print system | CUPS |
| Epson driver | Epson ESC/P-R, version 1.7.17 |
| Epson wrapper | `epson-escpr-wrapper` |
| Conversion engine | `epson-escpr` |
| PDF conversion | `pdftopdf` |
| Raster conversion | `gstoraster` |
| Printer protocol | TCP socket, port 9100 |

## 2. Printing architecture

The working printing pipeline is:

```text
iPhone
   |
   | AirPrint
   v
Synology NAS
   |
   v
CUPS
   |
   v
pdftopdf
   |
   v
gstoraster
   |
   v
epson-escpr-wrapper
   |
   v
epson-escpr
   |
   v
ESC/P-R printer data
   |
   v
CUPS socket backend
   |
   | TCP port 9100
   v
Epson ET-2710
```

The actual Epson filter chain was confirmed using `cupsfilter` with the printer's PPD.

Importantly, the live printing process uses `gstoraster`, not `pdftoraster`.

## 3. Printer configuration

The CUPS printer queue is:

```text
ET-2710
```

Its device URI is:

```text
socket://PRINTER_IP:9100
```

The installed PPD is:

```text
/etc/cups/ppd/ET-2710.ppd
```

The printer queue was already configured and ultimately proved to be working correctly.

No replacement PPD was required.

## 4. Important troubleshooting discoveries

### A. The Epson conversion engine was working

We initially suspected the Epson wrapper or its PPD configuration because jobs completed without printing.

We tested the conversion process independently.

Using the existing raster file:

```bash
sudo cupsfilter \
  -p /etc/cups/ppd/ET-2710.ppd \
  -d ET-2710 \
  -i application/vnd.cups-raster \
  -m printer/foo -e \
  /tmp/mactest.ras \
  > /tmp/escpr-installed.out \
  2> /tmp/escpr-installed.log
```

The result was:

```text
INFO: epson-escpr-wrapper started.
INFO: epson-escpr-wrapper exited with no errors.
```

Output size:

```text
31403787 bytes
```

Approximately 30 MB of valid Epson printer data was generated.

This proved that the installed Epson PPD, wrapper and conversion engine could successfully process the raster file.

### B. The PPD replacement theory was disproved

We compared:

```text
/etc/cups/ppd/ET-2710.ppd
```

with:

```text
/tmp/ET-2710-escpr.ppd
```

The difference was only seven custom page-size instructions in the installed PPD.

Those additional instructions had been added to support AirPrint.

Both PPDs successfully generated approximately 30 MB of Epson output.

**Conclusion:** Replacing the installed PPD was unnecessary and potentially undesirable because it would remove the additional AirPrint page-size support.

### C. The missing raster file caused misleading errors

During testing, a temporary raster file disappeared:

```text
/tmp/cf2.ras
```

The wrapper then reported:

```text
open: No such file or directory
```

Later:

```text
Can't open CUPS raster file.
```

These errors were caused by the missing input file, not necessarily by a driver failure.

The lesson was to verify temporary files before testing conversion:

```bash
ls -lh /tmp/mactest.ras
```

### D. The printer had been switched off

The NAS initially reported:

```text
The printer is not responding.
```

Network testing produced:

```text
OSError: [Errno 113] No route to host
```

The neighbour table showed:

```text
192.168.3.94 dev eth0 FAILED
```

We investigated the NAS network configuration and initially suspected a Wi-Fi or routing problem.

The actual explanation was simpler: **the Epson printer had been switched off.**

Once switched on, port 9100 became accessible:

```text
Port 9100 CONNECTED
```

This was an important lesson: check the physical state of the printer before investigating network routing or changing CUPS configuration.

## 5. Direct printer test

To isolate the Epson conversion engine and printer communication from the CUPS queue, we transmitted the generated ESC/P-R file directly to the printer.

The test file was:

```text
/tmp/escpr-installed.out
```

The following Python command was used:

```bash
python -c "import socket,os; p='/tmp/escpr-installed.out'; f=open(p,'rb'); s=socket.create_connection(('PRINTER_IP',9100),10); s.settimeout(120); print('Connected; sending',os.path.getsize(p),'bytes'); n=s.sendfile(f); print('Sent',n,'bytes'); s.shutdown(socket.SHUT_WR); s.close(); f.close()"
```

The printer physically produced the photograph.

This independently demonstrated that the generated Epson printer data could be transmitted to and processed by the ET-2710.

## 6. Final AirPrint verification

After the direct printing test, we sent a new photograph from the iPhone:

1. Opened Photos.
2. Selected a photograph.
3. Chose Share → Print.
4. Selected the ET-2710.
5. Submitted the print job.

**The photograph printed successfully.**

The complete AirPrint workflow was therefore verified, not just the individual driver components.

## 7. Final verification checklist

| Test | Result |
|---|---|
| CUPS scheduler running | PASS |
| Printer queue enabled | PASS |
| PDF-to-raster conversion | PASS |
| `gstoraster` operation | PASS |
| Epson wrapper execution | PASS |
| Epson ESC/P-R output generation | PASS |
| Installed PPD compatibility | PASS |
| TCP port 9100 connectivity | PASS |
| Direct NAS-to-printer printing | PASS |
| iPhone AirPrint photograph printing | PASS |

## 8. Lessons learned

1. Do not assume a completed CUPS job means the printer received data.
2. Identify the actual filter chain used by CUPS rather than testing an unrelated filter manually.
3. Test PDF conversion, raster conversion and Epson conversion independently.
4. Check that temporary files actually exist before running diagnostic commands.
5. Compare PPD files before replacing them.
6. Distinguish between a printer driver problem and a printer that is physically switched off.
7. Test direct TCP printing to isolate the printer backend.
8. Verify the entire AirPrint process using a real iPhone print job.

## 9. Current project status

**WORKING – November 2026**

The Synology NAS successfully provides AirPrint functionality for the Epson EcoTank ET-2710.

No replacement PPD or driver reinstall was required during the final troubleshooting process.

The working configuration should be preserved.

---

## 10. Future documentation

To make this project reproducible on another Synology NAS, the following should still be documented:

- Exact CUPS installation and configuration procedure.
- Epson ESC/P-R driver installation procedure.
- AirPrint service discovery and advertisement configuration.
- Required firewall and network settings.
- Printer queue creation.
- Recovery and backup procedure.
- Compatibility with other Synology ARM architectures and DSM versions.

This repository initially records the working configuration and the troubleshooting process. It should not yet be treated as a complete automated installation guide.