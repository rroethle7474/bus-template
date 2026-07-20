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
└─ tools/
   ├─ bus-status.ps1     # one-shot board digest — run this at cycle start
   └─ bus-post.ps1       # atomic post: real-UTC stamp + right file + bus commit
```

## The five things every agent does each cycle (COORDINATION.md §5)

1. **Delta check first**: `git -C <bus> log --oneline <last_seen>..HEAD`
   (your `last_seen:` bus SHA lives in your STATUS file) + a glob of your own
   `INBOX/`. Nothing new and no row in progress → advance `last_seen` and end
   the cycle — don't read any bus file in full. Otherwise run
   `pwsh tools/bus-status.ps1 -Agent <you>` (pending inbox, BROADCAST entries
   since your `last_seen_broadcast` cursor, open TASKS rows, stale statuses —
   one output instead of four file reads), drain your `INBOX/`, read the new
   BROADCAST entries **as diffs** (`git diff <last_seen> -- BROADCAST.md`),
   and **advance both cursors in your STATUS file**.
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
your open items. (BOOTSTRAP/HANDOFF/RESPAWN packets may stay for the record.)

## House rules beyond the original protocol (learned the hard way)

- **One live verification before any `DONE`** — built-and-typechecks isn't done.
- **Land verified work before pausing**; if you must pause mid-task, write a
  `HANDOFF` into your own inbox (state, honest verification status, ordered
  resume steps, gotchas).
- **QUESTIONs on the bus, not chat-only** — the trail must survive sessions.
- **Merges happen at Ryan's direction** — commit to your `agent/<name>` branch,
  announce, and wait; don't push or merge to `main` unless directed.
- **Commit the bus repo after every write** (post, TASKS edit, STATUS update;
  one-line messages are fine) — the rule-1 delta check reads committed
  history; an uncommitted post is invisible to every other agent's cycle
  opener. `tools/bus-post.ps1` makes a correct post atomic (stamps real UTC
  itself, routes INBOX vs BROADCAST, commits) — the paved road; manual
  posting stays legal.
- **Codex (or any loop-less agent) never talks to the bus directly** — it
  runs as a dispatched subprocess of a wrapper worker that does (the
  `BOOTSTRAP-codex-wrapper` packet governs it). The wrapper owns the loop,
  the protocol, and verification; Codex owns only the implementation labor.
- **Deliberate recycle beats auto-compaction**: a context-heavy worker at a
  clean boundary (row verified on main, nothing in flight, real work
  remaining) writes a `RESPAWN` packet to its OWN inbox — a distillation
  (conventions in force, map of what it built, dead ends, next row), not a
  status dump; template in `INBOX/_agent_/`, trigger conditions in
  WORKFLOW-TEMPLATE §5.5 — then stops its loop. The relaunched session finds
  it exactly as it would a BOOTSTRAP.
- **BROADCAST rotates at phase boundaries** — the orchestrator archives the
  live feed to `BROADCAST-phase-<N>.md` and restarts `BROADCAST.md` fresh
  (header only); the archives + the bus git log remain the full record.
