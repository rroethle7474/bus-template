# <proj> — agent bootstrap (Claude Code)

**Before you do anything, read both source-of-truth docs in full:**

1. [`ARCHITECTURE.md`](./ARCHITECTURE.md) — what we're building, the tech
   stack, the data model, the **contract of record**, and the **API contract**.
   If code and this doc disagree, update the doc in the same commit.
2. [`COORDINATION.md`](./COORDINATION.md) — how the parallel build agents talk
   and stay out of each other's way (the message bus, worktree ownership, and
   the rules for changing contract files).

These are authoritative. Follow them exactly. **Do not reshape the contract** —
if something looks wrong, missing, or ambiguous, escalate a `QUESTION` to Ryan
on the bus (COORDINATION.md §4/§5) rather than guessing.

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
