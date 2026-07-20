# <proj> — agent bootstrap (all harnesses)

**This is the canonical session-start file for EVERY coding agent in this
repo** — Claude Code sessions (routed here by CLAUDE.md's first line),
dispatched `codex exec` runs (Codex reads this file natively), and anything
else that edits code here.

**Before you do anything, read — in this order, and no more than this:**

1. This file (the frozen-contract list below is mandatory knowledge).
2. Your `BOOTSTRAP` (or `HANDOFF`/`RESPAWN`) packet in the bus, if you were
   given one — its **Read scope** section names the exact `ARCHITECTURE.md`
   sections and pinned `DEV-NOTES.md` facts your rows need. (Dispatched
   `codex exec` runs have no packet and no bus access: the task packet in
   your prompt is your entire briefing beyond this file.)
3. [`COORDINATION.md`](./COORDINATION.md) §3–§6 — bus protocol, the rules,
   the contract-file list.
4. [`ARCHITECTURE.md`](./ARCHITECTURE.md) — **only the sections your Read
   scope (or task packet) names** (your owned paths, the contract of
   record, the data/API surfaces you touch, decisions and non-goals in
   force). If code and this doc disagree, update the doc in the same commit.

Read `ARCHITECTURE.md` **in full** only when: your task crosses ownership
boundaries, touches a contract file, you are doing a review, or you have no
Read scope. When genuinely unsure, read more — a wrong guess on the
contract costs far more than the tokens a skipped section saves.

## House invariants (bind every agent, every harness)

- **The frozen contract is read-only.** Changing a listed file is a
  `CONTRACT-CHANGE` (serialize per COORDINATION §5–6) — never a quiet edit.
  Do not reshape the contract: if something looks wrong, missing, or
  ambiguous, escalate a `QUESTION` to Ryan on the bus rather than guessing.
- **One live verification before any DONE.** Built-and-typechecks is not
  done; say honestly what was and wasn't verified.
- **Owned paths only.** Touch nothing outside your ownership without a
  ruling — two agents in one file is always a mistake.
- **Escalate, don't guess.** A blocked agent is cheap; a wrong guess on the
  contract is expensive.

## The frozen contract (coordinate before changing — COORDINATION.md §6)

- `<schema of record>`
- `<validation gate>`
- `<API surface dump>`
- `<generated client types — never hand-edit>`

Changing any of these is a `CONTRACT-CHANGE`: announce on the bus, land it as
its own small commit, everyone rebases (COORDINATION.md §5).

## Where things live

- `<backend dir>` — <framework>: <key subdirs>.
- `<frontend dir>` — <framework>: <key subdirs>.
- `<shared dir>` — the cross-language contract.

## Status

**<Keep this section current — it's the first thing every session reads.
Update it as phases complete; a stale Status section misleads every future
agent. End state should say: what shipped, where it's deployed, what's
historical, and where the post-v1 backlog lives.>**

## First-time setup (per worktree)

Each worktree is its own working dir; virtualenvs / node_modules are gitignored
and **not** shared — bootstrap once per worktree.

```bash
<backend setup commands>
<frontend setup commands>
```

Dev tips: <toolchain gotchas — e.g. on Windows run uvicorn with
`--timeout-graceful-shutdown 3`; in uv-pip-workflow repos avoid bare `uv run`
(use `--no-sync` or activate the venv)>. See `DEV-NOTES.md` if present.

## Regenerating the API contract

```bash
<dump command>   # -> <API surface dump>
<gen command>    # -> <generated client types>
```
