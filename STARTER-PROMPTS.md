# Starter prompts — session-zero kickoff cards

A fresh or empty repo has no CLAUDE.md and nothing pointing at this kit —
the opening prompt must carry the pointers. These cards are deliberately
**pointers, not prose**: identity, what to read, which phase to run. The
artifacts carry the context (that's the kit's design); your prompt only
names them.

This file covers the sessions BEFORE the parallel build. Phase D launch
cards (worker + orchestrator loops) live in `WORKFLOW-TEMPLATE.md` §5.

## Directory access (`--add-dir`)

The bus lives outside every repo and worktree **by design** — which puts it
outside every session's working directory. Grant access at launch: a
permission prompt mid-cycle is exactly the "waiting on input" the worker
guardrails forbid — an unattended worker stalls on the dialog until you
come back.

| Session | Add | Why |
|---|---|---|
| Orchestrator (in `<proj>/`) | `../<proj>-bus` always; `../bus-template` during Phase C and at retro time | constant bus reads/writes; copies the kit at C5; edits the template at §8 |
| Workers (in their worktree) | `../../<proj>-bus` only | inbox, BROADCAST, TASKS, STATUS every cycle |
| Phase B session (in `<proj>/`) | `../bus-template` + the mock folder | reads the §3 quality bar + the mock README |

Nobody adds `worktrees/`: each worker's cwd IS its own worktree, and the
orchestrator's heartbeat checks on workers (commit log, file mtimes) go
through git/PowerShell commands, not file tools. Adding other agents'
worktrees cuts against the ownership model.

---

## 1. Greenfield — Phase B architecture session

Fresh session (NOT the one that will orchestrate), after the mock lands and
`mock-readme-auditor` has run:

```
cd source\<proj>
claude --add-dir ..\bus-template --add-dir <mock-path>
```

> I'm building `<proj>` — read `PROJECT-BRIEF.md` in this repo, then the
> design mock's handoff README at `<mock-path>/README.md`. Write an
> `Architecture.md` optimized for a parallel multi-agent build, meeting the
> quality bar in §3 of `../bus-template/WORKFLOW-TEMPLATE.md` (read ONLY §3
> — not the whole template): goals AND explicit non-goals; design
> principles; stack table; the full data model + API contract (this becomes
> the frozen contract of record — pin exact shapes); module layout where
> EVERY FILE HAS ONE JOB; a build-order section with 2–4 parallel tracks
> and their dependencies; an extension roadmap where each future feature
> lands in an existing seam; an Open Decisions section for anything you
> couldn't decide.

## 2. Greenfield — Phase C orchestrator kickoff

The session that lives through the build. Open it in the product repo and
keep it alive:

```
cd source\<proj>
claude --add-dir ..\bus-template --add-dir <mock-path>
```

> You are the orchestrator for `<proj>` — this session runs Phase C now and
> the build later. Read in full: `PROJECT-BRIEF.md`, `Architecture.md`, the
> mock README at `<mock-path>/README.md`, and
> `../bus-template/WORKFLOW-TEMPLATE.md` +
> `../bus-template/HOW-TO-USE.md`. Then run Phase C end to end:
> C1 — reconcile the mock and architecture against each other yourself
> (raw; do not delegate; surface every conflict as a numbered decision for
> me to rule on). C2 — ground-truth probes via parallel
> `ground-truth-probe` subagents; pinned facts into `DEV-NOTES.md`.
> C3 — draft the contract from ground truth for my review; freeze on main
> verified with the build's own commands — pause for my ratification before
> the freeze. C4 — Phase 0 scaffold + `env-sanity-runner`; worktrees cut
> LAST. C5 — copy the bus kit to `../<proj>-bus/` and the repo files +
> `repo/agents/` → `.claude/agents/`; fill TASKS.md and the BOOTSTRAP
> packets (with Read scopes). C6 — write RUNBOOK.md.

Once the bus exists (C5): `/add-dir ../<proj>-bus` in this session. At
launch time, run the §5 orchestrator loop card here.

## 3. Existing project — kickoff / tier test

Terminal in the existing repo. This card either does the whole job (tier 0)
or tells you to escalate:

```
cd source\<existing-repo>
claude --add-dir ..\bus-template
```

> Read CLAUDE.md if present (if it's missing, stop and tell me — we start
> with archaeology instead). I want this change: `<describe the bug fix or
> feature>`. Apply the §7.5 escalation test from
> `../bus-template/WORKFLOW-TEMPLATE.md`: does the change touch a file on
> the frozen-contract list, or need two owners in the same file? If NO —
> proceed as a tier-0 change: state a ≤5-line plan first, then implement;
> run the drift gates; one live verification before done; update any doc
> the change contradicts in the same commit. If YES or uncertain — stop
> and tell me; we escalate per the tiers.

## 4. Existing project — tier 2 archaeology session

Only when card 3 escalates:

```
cd source\<existing-repo>
claude --add-dir ..\bus-template
```

> You are the archaeology session for `<change>` in this repo. First copy
> `../bus-template/repo/agents/` → `.claude/agents/` if not already
> present. Read `../bus-template/WORKFLOW-TEMPLATE.md` §7 (existing-project
> variant). Fan out parallel `archaeology-mapper` subagents — one per
> affected subsystem — and synthesize their seam maps into a refreshed
> CLAUDE.md plus a FEATURE-ARCH.md for the change: same sections as
> Architecture.md, with the EXISTING surface as the contract of record and
> your deltas the only sanctioned changes. Flag every file two tracks would
> both need to touch (seam conflicts). Then stop — the orchestrator session
> runs brownfield Phase C from your artifacts.

## Phase −1 and Phase A

No cards needed. Phase −1: you write `PROJECT-BRIEF.md` yourself (§1
skeleton), or talk it out in any quick chat. Phase A (Claude Design) needs
only: *"Build a hi-fi prototype from the brief below. Produce a handoff
README with design tokens (exact hex/px/font values), interactions &
behavior, business logic, and a state-management sketch."* Then run
`mock-readme-auditor` on the result BEFORE Phase B reads the README
(WORKFLOW-TEMPLATE §2).
