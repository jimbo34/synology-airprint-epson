# Debugging log

The two original LLM-assisted debugging sessions, exported verbatim from Unsloth
Studio (messages with timestamps; assistant reasoning blocks omitted; tool calls
compressed to one-line summaries).

**Public-release redactions:** personal names were replaced with `user`, the NAS
password was replaced with `[REDACTED]`, and job titles containing the owner's name
were genericised. Everything else is untouched.

Kept deliberately raw: they contain the false leads (PPD replacement theory,
`pdftoraster` suspicion, Wi-Fi/routing theory) and the evidence trail that
settled each one. The distilled conclusions are in `docs/`.

| File | Session |
|---|---|
| `01-synology-nas-cups-debugging.md` | 2026-11-02 — root cause found (missing SONAME symlink), boot guard, backup + restore script |
| `02-et2710-diagnosis-session.md` | 2026-10-30 → 11-01 — earlier diagnosis: driver installed manually, engine test, "printer off" red herring |
