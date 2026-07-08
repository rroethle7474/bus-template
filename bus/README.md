# <proj>-bus — the agent message bus

This directory is the **shared coordination channel** for the parallel build of
`<proj>`. It lives *outside* every worktree (worktrees share one `.git` but not
working dirs, so an in-repo file can't be a live channel — see the product
repo's `COORDINATION.md` §1). It is its **own throwaway git repo** and is
**never** merged into the product repo.

**The protocol lives in the product repo's `COORDINATION.md` — read it first.**
This README is only a quick reference.

## Layout

```
<proj>-bus/
├─ BROADCAST.md          # append-only, LOW-STAKES only: FYI / READY / DONE / DECISION
├─ RUNBOOK.md            # orchestrator build packet — board state + ordered resume steps
├─ INBOX/<recipient>/    # directed, MUST-BE-SEEN msgs — one file per message
│   ├─ <agent-1>/  <agent-2>/  ...
│   └─ ryan/             # QUESTIONs for Ryan land here
├─ TASKS.md              # the work ledger — claim your row before you build
├─ STATUS/<agent>.md     # your heartbeat — you write ONLY your own file
└─ tools/bus-status.ps1  # one-shot board digest — run this at cycle start
```

## The five things every agent does each cycle (COORDINATION.md §5)

1. **Run `pwsh tools/bus-status.ps1 -Agent <you>`** (pending inbox, BROADCAST
   entries since your `last_seen_broadcast` cursor, open TASKS rows, stale
   statuses — one output instead of four file reads). Then drain your
   `INBOX/`, process the new BROADCAST entries, and **advance the cursor in
   your STATUS file**.
2. **Claim before you build** — set your `TASKS.md` row to `in-progress (you)`.
3. **Contract change?** Serialize it: `CONTRACT-CHANGE` into every other
   agent's INBOX → wait for `ACK`s → land it small with regenerated artifacts →
   `DONE` to BROADCAST → everyone rebases. Never merge on silence — escalate a
   `QUESTION` to Ryan.
4. **Announce readiness** — post `READY` (exact milestone names from TASKS.md).
5. **Keep `STATUS/<you>.md` current**, with a real-UTC `last_updated`
   (`date -u +%Y-%m-%dT%H:%MZ` — don't guess timestamps).

## Message file naming (INBOX)

`INBOX/<recipient>/<UTC-ts>-<from>-<TYPE>.md`, e.g.
`INBOX/api-core/2026-07-04T0912Z-ui-core-CONTRACT-CHANGE.md`.
**Delete the file once you've actioned it** — files sitting in your INBOX are
your open items. (BOOTSTRAP/HANDOFF packets may stay for the record.)

## House rules beyond the original protocol (learned the hard way)

- **One live verification before any `DONE`** — built-and-typechecks isn't done.
- **Land verified work before pausing**; if you must pause mid-task, write a
  `HANDOFF` into your own inbox (state, honest verification status, ordered
  resume steps, gotchas).
- **QUESTIONs on the bus, not chat-only** — the trail must survive sessions.
- **Merges happen at Ryan's direction** — commit to your `agent/<name>` branch,
  announce, and wait; don't push or merge to `main` unless directed.
