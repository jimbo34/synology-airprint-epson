# PPD

`ET-2710.ppd` here is the **live working PPD**, pulled from `/etc/cups/ppd/ET-2710.ppd`
on the NAS (128,414 bytes, 2,874 lines; byte-identical to the copy in the November
backup tarball).

## What was customized

Compared against the original driver-bundled PPD (kept in the backup tarball as
`tmp/ET-2710-escpr.ppd`), the installed PPD has exactly **one addition** — a
7-line custom-page-size block appended for AirPrint:

```
*% Custom page size support (added for AirPrint)
*ParamCustomPageSize Width: 1 points 200 1200
*ParamCustomPageSize Height: 2 points 200 1200
*ParamCustomPageSize WidthOffset: 3 points 0 0
*ParamCustomPageSize HeightOffset: 4 points 0 0
*ParamCustomPageSize Orientation: 5 int 0 0
*CustomPageSize True: "pop pop pop << /PageSize[5 -2 roll]/ImagingBBox null>>setpagedevice"
```

It lets CUPS accept the arbitrary page sizes iOS sends with AirPrint photo jobs
instead of rejecting or mis-scaling them.

Do not replace it with a stock PPD: replacement would silently remove the seven
AirPrint page-size instructions (verified: both PPDs produce valid ~30 MB ESC/P-R
output, but only the installed one declares the custom sizes).
