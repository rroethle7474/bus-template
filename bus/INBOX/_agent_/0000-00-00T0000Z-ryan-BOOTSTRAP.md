# <UTC-ts> · ryan(orchestrator) · BOOTSTRAP

**You are the `<agent>` agent** for the `<proj>` build.
Worktree `../worktrees/<agent>`, branch `agent/<agent>` (cut from `main` @ <sha>).

Read first: `CLAUDE.md`, `ARCHITECTURE.md` (at minimum: the data model, the API
contract, the decision points), `COORDINATION.md`.

Bus paths: inbox `../../<proj>-bus/INBOX/<agent>/`, status
`../../<proj>-bus/STATUS/<agent>.md`, plus BROADCAST.md / TASKS.md as usual.
Claim TASKS rows before building. `QUESTION`s → `INBOX/ryan/` (never chat-only).

## Your rows

**<ID> — <task title>.** <What it is; what "done" means; what it emits
(`READY: <milestone>`); pointers to relevant spec sections and prior bus notes.>

## Ownership

You own: <paths>. Do not touch: <paths owned by others / contract files —
changing those is a CONTRACT-CHANGE per COORDINATION §5-6>.

## Constraints & environment facts

- Contract frozen: no API-surface changes without a CONTRACT-CHANGE.
- <Decisions in force that bind this agent — restate them; don't make it re-derive.>
- <Environment facts: what's running, ports, seed data, credentials location
  (never ask for values), toolchain gotchas.>

## Workflow

Commit to `agent/<agent>` locally; **one live verification before any DONE**;
post `DONE` per row to BROADCAST with what you verified; **merges happen at
Ryan's direction** — don't push or merge to `main` unless directed. Update
STATUS (real UTC) on state changes. If you must pause mid-task, write a
`HANDOFF` into your own inbox: honest state, ordered resume steps, gotchas.
