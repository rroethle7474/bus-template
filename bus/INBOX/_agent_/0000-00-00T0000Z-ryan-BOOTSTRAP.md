# <UTC-ts> · ryan(orchestrator) · BOOTSTRAP

**You are the `<agent>` agent** for the `<proj>` build.
Worktree `../worktrees/<agent>`, branch `agent/<agent>` (cut from `main` @ <sha>).

Read first: `CLAUDE.md` (repo root), then the **Read scope** below — it is the
complete required reading for your rows. Don't load beyond it unless blocked,
reviewing, or crossing an ownership boundary.

Bus paths: inbox `../../<proj>-bus/INBOX/<agent>/`, status
`../../<proj>-bus/STATUS/<agent>.md`, plus BROADCAST.md / TASKS.md as usual.
Claim TASKS rows before building. `QUESTION`s → `INBOX/ryan/` (never chat-only).

## Your rows

**<ID> — <task title>.** <What it is; what "done" means; what it emits
(`READY: <milestone>`); pointers to relevant spec sections and prior bus notes.>

## Ownership

You own: <paths>. Do not touch: <paths owned by others / contract files —
changing those is a CONTRACT-CHANGE per COORDINATION §5-6>.

## Read scope (your context budget — tailored to your rows)

Required:
- `CLAUDE.md` (repo root) · `COORDINATION.md` §3–§6
- `ARCHITECTURE.md`: <ONLY the sections these rows touch — owned paths,
  contract of record, relevant data/API surfaces, decisions in force>
- `DEV-NOTES.md`: <the pinned facts cited in your rows>

Do not load (unless blocked, reviewing, or your task crosses into them):
- unrelated `ARCHITECTURE.md` sections
- other agents' inboxes · full BROADCAST history (cursor/tail only —
  COORDINATION §5 rule 1)
- retros, the workflow template, HANDOFF packets that aren't yours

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

Token hygiene: open every cycle with the delta check (COORDINATION §5 rule 1)
and **commit the bus after every write** — post via `tools/bus-post.ps1`,
which stamps real UTC, writes the right file, and commits in one command
(manual posting stays legal; the script is the paved road). File-heavy
surveys (many files → one answer) go to a subagent that returns the
conclusion — your loop context is re-sent every firing; keep it lean.
