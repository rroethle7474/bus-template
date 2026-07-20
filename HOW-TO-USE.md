# bus-template — parallel agent build kit

Extracted from the `my-buddy` build (2026-07-04: Phase-0 contract freeze →
deployed v1 in one day, 6 agent scopes + orchestrator, zero contract drift).
Copy-rename-fill; don't reinvent.

> **Start with [`WORKFLOW-TEMPLATE.md`](./WORKFLOW-TEMPLATE.md)** — the full
> project lifecycle (design mock → architecture → planning/ground-truth →
> parallel build → close-out + retro). This file covers the bus mechanics that
> lifecycle plugs into. The workflow doc is versioned by post-build retros.
> Session-zero kickoff prompts (Phase B/C, brownfield tier test, archaeology)
> are copy-paste cards in [`STARTER-PROMPTS.md`](./STARTER-PROMPTS.md).

## Layout of this template

```
bus-template/
├─ HOW-TO-USE.md      # this file
├─ STARTER-PROMPTS.md # session-zero kickoff cards (Phase B/C, brownfield starts)
├─ bus/               # → copy to  ../<project>-bus/   (sibling of the repo)
│  ├─ README.md       # protocol quick-reference (generic)
│  ├─ BROADCAST.md    # empty feed, header rules only
│  ├─ RUNBOOK.md      # orchestrator build-packet skeleton (filled at C6)
│  ├─ TASKS.md        # ledger skeleton
│  ├─ INBOX/ryan/     # QUESTIONs for you land here
│  ├─ INBOX/_agent_/  # duplicate + rename per agent; BOOTSTRAP + codex-wrapper + RESPAWN templates
│  ├─ STATUS/_agent_.md
│  └─ tools/          # bus-status.ps1 (board digest, every cycle) + bus-post.ps1 (atomic post+commit)
└─ repo/              # → files that go INSIDE the new product repo
   ├─ AGENTS.md       # canonical all-harness bootstrap (Claude routes here; Codex reads natively)
   ├─ COORDINATION.md # the full protocol (generic; fill the contract-file list)
   ├─ CLAUDE.md       # Claude-specific pointer to AGENTS.md
   └─ agents/         # upfront-phase subagent cards → copy to .claude/agents/
```

## Setup checklist for a new project `<proj>`

1. **Repo + Phase 0 first.** Create `source/<proj>/`, write ARCHITECTURE.md
   (data model, API contract, decision points), scaffold, and **freeze the
   cross-language contract on `main`** (schema of record + generated types +
   stubbed endpoints). Parallelism only works against a frozen contract.
2. **Drop in the repo files.** Copy `repo/AGENTS.md` + `repo/COORDINATION.md`
   + `repo/CLAUDE.md` into the repo root; replace every `<proj>`/`<...>`
   placeholder; fill the contract-file list in COORDINATION §6 and the
   frozen-contract list in AGENTS.md (the canonical all-harness bootstrap —
   CLAUDE.md is just its Claude-specific pointer). Also copy `repo/agents/`
   → the product repo's `.claude/agents/` (the upfront-phase subagent cards
   — cheap-model tiers pinned in frontmatter; see `repo/agents/README.md`).
   Commit to `main`.
3. **Copy the bus.** `bus/` → `source/<proj>-bus/`. Rename `INBOX/_agent_/`
   (one dir per agent) and `STATUS/_agent_.md` (one file per agent). Keep
   `INBOX/ryan/`. `git init` inside the bus (throwaway repo, never merged).
4. **Fill TASKS.md**: decisions-in-force, READY-milestone table, per-phase rows
   with owners and dependencies. Decide staffing by phase shape:
   contract-frozen parallel buildout → 3–4 agents; ship-it/hardening →
   2 agents + orchestrator; sequential-with-human work → 1.
5. **Write each agent's BOOTSTRAP packet** into its inbox (template provided):
   identity, worktree, owned paths, its TASKS rows, environment facts, workflow,
   and the **Read scope** (the exact ARCHITECTURE sections + pinned DEV-NOTES
   facts those rows need, plus the do-not-load list) — this is each worker's
   context budget; tailor it per agent. A track whose implementation you want
   billed to a Codex subscription uses the **`BOOTSTRAP-codex-wrapper`
   variant** (also provided): a cheap, pinned-model Claude wrapper owns the
   loop, the bus protocol, and verification, and dispatches `codex exec` for
   the labor (WORKFLOW-TEMPLATE §5 wrapper card).
5b. **Write the runbook** (`RUNBOOK.md`, skeleton provided) as Phase C's last
   act — board state, pre-staged wave plan, ordered resume steps. It's the
   standing resume packet for handoffs AND the bootstrap for a fresh
   orchestrator session.
6. **Cut worktrees** from the frozen main:
   `git worktree add ../worktrees/<agent> -b agent/<agent>` (prefix
   `<proj>-<agent>` if two projects ever run at once).
7. **Launch.** One terminal per agent, in its worktree, started DIRECTLY with
   its `/loop` (copy the §5 launch cards in WORKFLOW-TEMPLATE.md; launch
   `claude` with `--add-dir ..\..\<proj>-bus` — the bus is outside the
   worktree, and a file-tool permission prompt mid-loop stalls an unattended
   worker). Worker
   cycles are **delta-first**: `git -C <bus> log --oneline <last_seen>..HEAD`
   + an inbox glob before anything else — nothing new and no row in progress
   means the cycle ends without reading any bus file in full. The first
   firing drains the inbox and follows the BOOTSTRAP. Orchestrator: the §5
   orchestrator card (`/loop 5m`).
8. **Merge cadence:** land verified work promptly, at your direction, one small
   wave at a time. Verify every wave: test suite + linter + contract-diff-empty
   + production build. Push after verify.
9. **Wrap:** flip TASKS rows as things land; final docs refresh so
   CLAUDE.md/ARCHITECTURE describe shipped reality; retire worktrees + branches.

## Hard-won rules (bake these in, they all cost real time once)

- **One live verification before any DONE.** "Built + typechecks" is not done.
- **Land verified work before pausing.** Pausing with unmerged work forces a
  HANDOFF; pausing with a clean main is free.
- **QUESTIONs go to `INBOX/ryan/`, never chat-only** — the trail must survive
  session handoffs. Decisions get recorded as BROADCAST `DECISION` entries.
- **Stamp real UTC** (`date -u +%Y-%m-%dT%H:%MZ`) — agents drift into
  future-stamping and the timeline gets confusing.
- **Cost-profile changes are the human's call** (anything that changes how
  often/hard you hit a paid API) — QUESTION, don't decide solo.
- **Auto-firing paid operations**: never on page load / retry loops without a
  bound; always an explicit user action or a consumed one-shot flag.
- **Timeouts on every upstream call** (SDK defaults are ~10 min × retries),
  and fail loud (5xx + retry affordance) instead of persisting empty results.
- Windows dev: `uvicorn --timeout-graceful-shutdown 3`; avoid bare `uv run`
  in uv-pip-workflow repos (strips dev extras, spawns unkillable orphans).
  Kill orphans by **CommandLine match (module + port), never ExecutablePath**
  — uv-venv `python.exe` is a trampoline, so `Win32_Process.ExecutablePath`
  reports the base interpreter, not the `.venv` path (MarketTracker R4).
- **Session limits are a when, not an if** — run the interruption protocol in
  WORKFLOW-TEMPLATE §5 (standing invariants + HANDOFF drill + RUNBOOK refresh);
  never rush a READY to beat the clock.
- **Context is a budget** (v1.6): packets carry a per-agent Read scope;
  BROADCAST is read from the STATUS `last_seen_broadcast` cursor;
  `tools/bus-status.ps1` opens every cycle. Full-doc reads are for reviews
  and contract work — not the default. A 65KB architecture doc read in full
  by every session start cost ~200–300k tokens across one real build.
- **Commit the bus after every post** (v1.12; BROADCAST append, TASKS edit,
  STATUS update — one-line messages are fine). Delta reads
  (`git log <last_seen>..HEAD`) only work against committed history, and the
  bus git log doubles as the retro timeline. `tools/bus-post.ps1` makes a
  correct post atomic (real-UTC stamp + right file + commit in one command).
- **Codex (or any loop-less agent) never talks to the bus directly** (v1.15)
  — it runs as a dispatched subprocess of a worker that does. The wrapper
  owns loop, protocol, and verification; Codex owns only the labor.
- **Planning sessions dispatch read-once bulk** (v1.13: probes, code
  surveys, captures, boot logs) to cheap-model subagents; they read
  conclusions, not payloads. Exception: C1 reconciliation is always raw.
- **Freeze the cache-invalidators before launch** (v1.12): no `/model`
  switches inside a running loop session (different-model subtask →
  subagent); MCP server set frozen and trimmed to what the build needs;
  CLAUDE.md / COORDINATION.md / ARCHITECTURE.md frozen during Phase D (doc
  refreshes are Phase E). Each of these invalidates the prompt-cache prefix
  for every subsequent firing.
