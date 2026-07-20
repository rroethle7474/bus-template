# repo/agents/ — upfront-phase subagent cards

Copied to the product repo's `.claude/agents/` during setup (HOW-TO-USE
step 2), alongside COORDINATION.md and CLAUDE.md. Each card pins a cheaper
`model:` tier than the planning session — synthesis, reconciliation, and
contract drafting are where the strong model earns its cost;
probe/survey/capture work is mechanical.

**The dispatch test** (apply BEFORE reading anything sizable into a
planning session): *"Will I need to re-reason over the raw content later,
or only its conclusions?"*

- **Working set** (re-reasoned over repeatedly) → read it into the main
  session. An investment, not waste: cached after first read, and it's why
  the orchestrator can answer QUESTIONs decisively hours later. Includes:
  the brief, Architecture.md, the mock README, decisions-in-force,
  DEV-NOTES, TASKS, the workflow template.
- **Read-once bulk** (only conclusions needed) → dispatch a subagent; the
  main session receives the distilled result. Includes: raw API payloads
  from ground-truth probes, existing-codebase file contents, the mock's
  source code, dependency-install and server-boot logs, golden-master
  capture output.

The cards:

| Card | Phase | Model | Job |
|---|---|---|---|
| `ground-truth-probe` | C2 | sonnet | Run one external dependency; pin facts + fixture + smoke assertions |
| `archaeology-mapper` | §7 Phase B / C4 seams | sonnet | Map one subsystem: seams, ownership, contract surface, risks |
| `golden-master-capture` | §7 C2 | haiku (bump to sonnet if captures need judgment) | Record current behavior as replayable fixtures |
| `mock-readme-auditor` | A→B boundary | sonnet | Find what the mock source encodes that its README omits |
| `env-sanity-runner` | C4 | haiku | Boot everything from a clean state; PASS/FAIL + gotchas |

Dispatch notes:

- One probe/mapper per dependency/subsystem, **dispatched in parallel** —
  this also compresses Phase C wall-clock.
- Every card ends with an **output contract**; the parent session acts on
  that final message alone. A defect that traces back to a fact a subagent
  summarized away = tighten that card's contract (retro question 9).
- The one place NOT to delegate: **C1 mock-vs-architecture reconciliation**
  stays raw in the orchestrator's own context (WORKFLOW-TEMPLATE §C1) — a
  summarizing subagent is a third author, and summaries resolve small
  conflicts silently.
