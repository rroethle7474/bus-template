# BROADCAST

Append-only feed. **Low-stakes only** — `FYI` / `READY` / `DONE` / `DECISION`.
Anything that must be seen or is directed at someone goes to
`INBOX/<recipient>/` instead (`CONTRACT-CHANGE` / `QUESTION` / `BLOCKED` /
`ACK`). Newest at the bottom. Re-read the tail immediately before you append;
if it moved, re-append. Stamp entries with real UTC
(`date -u +%Y-%m-%dT%H:%MZ`).

Entry shape:

    ### <UTC-ts> · <from> · <TYPE>
    **Re:** <subject>
    <short structured body — what, where (branch@sha), what you verified, what it unblocks>

---
