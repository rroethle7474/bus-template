# <proj> — Agent Coordination & Message Bus

**Audience:** the parallel build agents + Ryan (orchestrator).
**Complements:** `ARCHITECTURE.md` (build phases + ownership map). That doc says
*who owns what*; this doc says *how they talk and stay out of each other's way*.
**Wiring:** reference this doc from each toolchain's bootstrap file
(`CLAUDE.md` for Claude Code, `AGENTS.md` for Codex) so agents load it every
session. The bus is plain markdown on disk, so all toolchains share one bus.

---

## 1. The core problem

Git worktrees share one `.git` but have **separate working directories** — a
file committed on one agent branch is invisible in another worktree until
merged. A committed, in-repo file can't serve as a real-time channel. The bus
therefore lives **outside all worktrees**, as loose files every agent can read
and write immediately.

## 2. Worktree layout

```
<proj>/                 # main clone — branch: main (holds the frozen contract)
../worktrees/<agent>/   # one per agent — branch: agent/<agent>
../<proj>-bus/          # the shared message bus (NOT tracked by the product repo)
```

Setup (from the main clone, after Phase 0 lands on `main`):

```bash
git worktree add ../worktrees/<agent> -b agent/<agent>   # per agent
```

Branch naming: `agent/<name>`. **Phase 0 (scaffold + contract freeze) lands on
`main` first** — worktrees branch off it so everyone starts from the same
frozen contract.

## 3. Bus layout

Two channels split by stakes, a status board, and a task ledger:

```
<proj>-bus/
├─ README.md             # protocol quick-reference (points back here)
├─ BROADCAST.md          # append-only — low-stakes: FYI / READY / DONE / DECISION
├─ RUNBOOK.md            # orchestrator build packet — board state + ordered resume steps
├─ INBOX/<recipient>/    # directed, must-be-seen — ONE FILE PER MESSAGE
│   └─ ryan/             # QUESTIONs for Ryan
├─ TASKS.md              # the work ledger — claim before you build
├─ STATUS/<agent>.md     # heartbeat — each agent writes ONLY its own file
└─ tools/bus-status.ps1  # one-shot board digest — run at cycle start instead of re-reading files
```

- **INBOX** (`<UTC-ts>-<from>-<TYPE>.md`): everything that MUST be seen —
  `CONTRACT-CHANGE`, `QUESTION`, `BLOCKED`, `ACK`, `BOOTSTRAP`, `HANDOFF`,
  `ANSWER`. Recipient **deletes once actioned** (bootstrap/handoff packets may
  stay for the record) — files in your inbox are your open items.
- **BROADCAST**: append-only, low-stakes (`FYI`/`READY`/`DONE`/`DECISION`).
  Re-read the tail immediately before appending; if it moved, re-append.
  At each phase boundary the orchestrator archives the feed to
  `BROADCAST-phase-<N>.md` and starts the live file fresh (header only) —
  git history + the archives remain the full record.
- **STATUS**: own file only, zero contention; includes `last_updated` in
  **real UTC** (`date -u +%Y-%m-%dT%H:%MZ`) so stale reads as *offline*.
- **TASKS**: the ledger. Claim coarsely: read → edit only your row → write.

The bus is its own throwaway git repo — never tracked by the product repo.

## 4. Message format

```markdown
### 2026-07-04T14:32Z · <from> · <TYPE>
**Re:** <subject>
<short structured body>
```

**Types:** `CONTRACT-CHANGE` (about to change a shared contract file — the
serialization signal) · `READY` (safe to integrate against; exact milestone
names from TASKS.md) · `BLOCKED` · `QUESTION` (needs a decision; architectural
or **cost-profile** calls go to Ryan — anything changing how often/hard a paid
API gets hit is his call) · `ANSWER`/`DECISION` (the resolution, recorded so it
survives sessions) · `DONE` · `FYI` · `ACK` · `BOOTSTRAP` (agent launch packet)
· `HANDOFF` (pause packet: honest state, verification status, ordered resume
steps, gotchas — written to your OWN inbox) · `RESPAWN` (HANDOFF's sibling:
written to your OWN inbox at a deliberate worker recycle — trigger conditions
in the workflow template §5.5; a distillation — conventions in force, map of
what you built, dead ends, next row — not a status dump; skeleton ships in
the bus `INBOX/_agent_/` template).

**Routing:** must-be-seen → INBOX; observational → BROADCAST.

### 4.1 STATUS template

```markdown
# <agent>
state:        working    # idle | working | blocked | ready | offline
last_updated: <real UTC>
branch:       agent/<agent> @ <short-sha>
working_on:   <TASKS row>
blocked_on:   —
ready:        <what others can integrate against now>
last_seen_broadcast: <UTC-ts of the last BROADCAST heading you processed>
last_seen:    <bus commit SHA your delta check last processed>
```

## 5. The rules

1. **Read before you write — delta-first.** Every cycle opens with
   `git -C <bus> log --oneline <last_seen>..HEAD` (your `last_seen:` bus SHA
   lives in your STATUS file) + a glob of your own INBOX. Nothing new and no
   row in progress → advance `last_seen` and end the cycle without reading
   any bus file in full. Otherwise: drain INBOX, read BROADCAST **as diffs**
   (`git diff <last_seen> -- BROADCAST.md`) from your `last_seen_broadcast`
   cursor onward, check TASKS; advance both cursors in your STATUS after
   processing; re-read before touching any contract file.
   `tools/bus-status.ps1 -Agent <you>` prints the board in one shot when the
   delta shows activity. Full BROADCAST re-reads are for uncertain resumes
   only (last 20–50 entries, not the whole file).
2. **Contract changes are serialized.** `CONTRACT-CHANGE` into every other
   agent's inbox → wait for `ACK`s (silence → `QUESTION` to Ryan; never merge
   on silence) → land small with regenerated artifacts → `DONE` with the SHA →
   everyone rebases + regenerates.
3. **Claim before you build** (whole rows).
4. **Announce readiness** with the exact milestone names.
5. **Escalate, don't guess** — architecture, scope, or cost-profile decisions
   go to Ryan as a `QUESTION` on the bus, then stop. A blocked agent is cheap;
   a wrong guess on the contract is expensive.
6. **Keep STATUS current** with real-UTC timestamps.
7. **One live verification before any `DONE`.** Built-and-typechecks is not
   done. Say honestly what was and wasn't verified.
8. **Merges happen at Ryan's direction.** Commit to your agent branch,
   announce, wait. The merge wave verifies on the merged tree: test suite +
   linter + contract-diff-empty + production build → push → TASKS row flipped
   → BROADCAST entry.
9. **Land verified work before pausing.** If you must pause mid-task, write a
   `HANDOFF` to your own inbox; the next session drains it first.
10. **Commit the bus repo after every write** (post, TASKS edit, STATUS
    update; one-line commit messages are fine). The rule-1 delta check reads
    committed history — an uncommitted post is invisible to every other
    agent's cycle opener — and the bus git log doubles as the build timeline
    for the retro.

## 6. The contract files (what rule #2 protects)

Changing any of these is a `CONTRACT-CHANGE` — fill in for this project:

- `<schema of record, e.g. shared/*.schema.json>`
- `<server-side validation gate kept in sync with it>`
- `<the API surface dump, e.g. shared/openapi.json>`
- `<generated client types — regenerated, never hand-edited>`

Out-of-schema escape hatch (precedent): a byte-serving or asset route that no
generated type will ever call may be added outside the schema
(`include_in_schema=False` or equivalent) WITHOUT a CONTRACT-CHANGE — document
it in ARCHITECTURE's API section in the same commit.

## 7. Integration cadence

- Phase 0 → `main` first (blocking). Then agents branch and run in parallel.
- Small, frequent merges beat big-bang; contract merges jump the queue.
- Scaffold-ahead is the default: blocked-on-integration ≠ blocked-on-start —
  build against the frozen contract with mocks, swap on `READY`.

## 8. Ryan's view

- **`tools/bus-status.ps1`** (no `-Agent`) — the whole board in one command:
  pending inboxes, broadcast tail, open rows, stale statuses.
- **`STATUS/`** — the live board (stale `last_updated` = offline).
- **`INBOX/ryan/`** — decisions waiting on you; files sitting in any agent's
  inbox = unactioned musts.
- **`BROADCAST.md`** — skim `READY`/`DONE`/`DECISION` for progress.
- **`RUNBOOK.md`** — the standing resume packet (C6); refreshed at handoffs
  and wave boundaries.
- Orchestrator session in the main repo runs
  `/loop 10m check the bus and summarize`, answers QUESTIONs (ANSWER to the
  asker's inbox + DECISION to BROADCAST), and runs merge waves on your word.
